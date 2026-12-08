import fs from 'node:fs/promises';
import path from 'node:path';
import {
  cloudinary,
  cloudinaryEnabled,
  publicIdFromUrl,
  uploadImageBuffer,
} from '../config/cloudinary.js';
import { env } from '../config/env.js';
import { query, withTransaction } from '../db/pool.js';
import { uploadRootDir } from '../middlewares/upload.js';
import { AppError } from '../utils/AppError.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { sendSuccess } from '../utils/response.js';

const isStaff = (user) => user.role === 'admin' || user.role === 'staff';

const ORDER_SELECT = `
  SELECT o.id, o.user_id, u.name AS user_name, u.email AS user_email,
         o.total, o.status, o.note,
         o.payment_method, o.payment_proof_url, o.payment_status, o.paid_at,
         o.shipping_address, o.phone, o.shipping_cost,
         o.created_at, o.updated_at
  FROM orders o
  JOIN users u ON u.id = o.user_id
`;

async function findOrderItems(orderId, client = null) {
  const runner = client ?? { query };
  const { rows } = await runner.query(
    `SELECT id, product_id, product_name, price, quantity, subtotal
     FROM order_items WHERE order_id = $1 ORDER BY id`,
    [orderId]
  );
  return rows;
}

async function findOrderDetail(orderId, client = null) {
  const runner = client ?? { query };
  const { rows } = await runner.query(`${ORDER_SELECT} WHERE o.id = $1`, [orderId]);
  return rows[0] ?? null;
}

async function removeUploadedFile(filename) {
  try {
    await fs.unlink(path.join(uploadRootDir, path.basename(filename)));
  } catch {
    // file mungkin sudah tidak ada, abaikan
  }
}

async function removeProofFile(proofUrl) {
  if (!proofUrl) return;

  if (proofUrl.includes('res.cloudinary.com')) {
    const publicId = publicIdFromUrl(proofUrl);
    if (!publicId) return;
    try {
      await cloudinary.uploader.destroy(publicId);
    } catch {
      // abaikan kegagalan hapus di Cloudinary
    }
    return;
  }

  if (proofUrl.startsWith('/uploads/')) {
    await removeUploadedFile(proofUrl);
  }
}

async function restoreOrderStock(client, orderId, userId, prefix) {
  const items = await findOrderItems(orderId, client);

  for (const item of items) {
    await client.query(
      'UPDATE products SET stock = stock + $1 WHERE id = $2',
      [item.quantity, item.product_id]
    );
    await client.query(
      `INSERT INTO stock_movements (product_id, user_id, type, quantity, note)
       VALUES ($1, $2, 'in', $3, $4)`,
      [item.product_id, userId, item.quantity, `${prefix} #${orderId}`]
    );
  }
}

export const getPaymentInfo = asyncHandler(async (req, res) => {
  sendSuccess(res, {
    data: {
      bank: {
        name: env.payment.bank.name,
        account_number: env.payment.bank.accountNumber,
        account_name: env.payment.bank.accountName,
      },
      ewallet: {
        provider: env.payment.ewallet.provider,
        number: env.payment.ewallet.number,
        account_name: env.payment.ewallet.accountName,
      },
    },
  });
});

export const createOrder = asyncHandler(async (req, res) => {
  const {
    items,
    note,
    payment_method,
    shipping_address,
    phone,
    shipping_cost,
  } = req.validated.body;
  const ordered = [...items].sort((a, b) => a.product_id - b.product_id);

  const order = await withTransaction(async (client) => {
    let subtotalTotal = 0;
    const prepared = [];

    for (const item of ordered) {
      const { rows } = await client.query(
        'SELECT id, name, price, stock FROM products WHERE id = $1 FOR UPDATE',
        [item.product_id]
      );
      const product = rows[0];

      if (!product) {
        throw new AppError(404, `Produk ${item.product_id} tidak ditemukan`);
      }
      if (product.stock < item.quantity) {
        throw new AppError(
          400,
          `Stok ${product.name} tidak cukup. Tersisa ${product.stock}`
        );
      }

      const subtotal = Number(product.price) * item.quantity;
      subtotalTotal += subtotal;
      prepared.push({ ...product, quantity: item.quantity, subtotal });
    }

    const total = subtotalTotal + Number(shipping_cost);

    const orderResult = await client.query(
      `INSERT INTO orders
         (user_id, total, status, note, payment_method, shipping_address, phone, shipping_cost)
       VALUES ($1, $2, 'pending', $3, $4, $5, $6, $7)
       RETURNING id`,
      [
        req.user.id,
        total,
        note ?? null,
        payment_method,
        shipping_address,
        phone,
        shipping_cost,
      ]
    );
    const newOrder = orderResult.rows[0];

    for (const item of prepared) {
      await client.query(
        `INSERT INTO order_items
           (order_id, product_id, product_name, price, quantity, subtotal)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [
          newOrder.id,
          item.id,
          item.name,
          item.price,
          item.quantity,
          item.subtotal,
        ]
      );

      await client.query(
        'UPDATE products SET stock = stock - $1 WHERE id = $2',
        [item.quantity, item.id]
      );

      await client.query(
        `INSERT INTO stock_movements (product_id, user_id, type, quantity, note)
         VALUES ($1, $2, 'out', $3, $4)`,
        [item.id, req.user.id, item.quantity, `Pesanan #${newOrder.id}`]
      );
    }

    const detail = await findOrderDetail(newOrder.id, client);
    const orderItems = await findOrderItems(newOrder.id, client);

    return { ...detail, items: orderItems };
  });

  sendSuccess(res, {
    status: 201,
    message: 'Pesanan berhasil dibuat',
    data: order,
  });
});

export const listOrders = asyncHandler(async (req, res) => {
  const { page, limit, status, payment_status, search } = req.validated.query;

  const conditions = [];
  const values = [];

  if (!isStaff(req.user)) {
    values.push(req.user.id);
    conditions.push(`o.user_id = $${values.length}`);
  }
  if (status) {
    values.push(status);
    conditions.push(`o.status = $${values.length}`);
  }
  if (payment_status) {
    values.push(payment_status);
    conditions.push(`o.payment_status = $${values.length}`);
  }
  if (search) {
    const keyword = `%${search}%`;
    values.push(keyword, keyword, keyword);
    conditions.push(
      `(u.name ILIKE $${values.length - 2}
        OR u.email ILIKE $${values.length - 1}
        OR o.id::text = $${values.length})`
    );
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  const countResult = await query(
    `SELECT COUNT(*)::int AS total
       FROM orders o
       JOIN users u ON u.id = o.user_id
       ${where}`,
    values
  );
  const total = countResult.rows[0].total;

  values.push(limit, (page - 1) * limit);
  const { rows } = await query(
    `SELECT o.id, o.user_id, u.name AS user_name, u.email AS user_email,
            o.total, o.status, o.note,
            o.payment_method, o.payment_proof_url, o.payment_status, o.paid_at,
            o.shipping_address, o.phone, o.shipping_cost,
            o.created_at, o.updated_at,
            (SELECT p.image_url
               FROM order_items oi2
               JOIN products p ON p.id = oi2.product_id
              WHERE oi2.order_id = o.id
              ORDER BY oi2.id
              LIMIT 1) AS image_url,
            (SELECT oi2.product_name
               FROM order_items oi2
              WHERE oi2.order_id = o.id
              ORDER BY oi2.id
              LIMIT 1) AS product_name,
            COUNT(oi.id)::int AS item_count,
            COALESCE(SUM(oi.quantity), 0)::int AS total_quantity
     FROM orders o
     JOIN users u ON u.id = o.user_id
     LEFT JOIN order_items oi ON oi.order_id = o.id
     ${where}
     GROUP BY o.id, u.name, u.email
     ORDER BY o.created_at DESC, o.id DESC
     LIMIT $${values.length - 1} OFFSET $${values.length}`,
    values
  );

  sendSuccess(res, {
    data: rows,
    meta: { page, limit, total, total_pages: Math.ceil(total / limit) },
  });
});

export const getOrder = asyncHandler(async (req, res) => {
  const { id } = req.validated.params;
  const order = await findOrderDetail(id);

  if (!order || (!isStaff(req.user) && order.user_id !== req.user.id)) {
    throw new AppError(404, 'Pesanan tidak ditemukan');
  }

  order.items = await findOrderItems(order.id);

  sendSuccess(res, { data: order });
});

export const updateOrderStatus = asyncHandler(async (req, res) => {
  const { id } = req.validated.params;
  const { status } = req.validated.body;

  const order = await withTransaction(async (client) => {
    const orderResult = await client.query(
      'SELECT id, status FROM orders WHERE id = $1 FOR UPDATE',
      [id]
    );
    const current = orderResult.rows[0];

    if (!current) {
      throw new AppError(404, 'Pesanan tidak ditemukan');
    }

    const detail = await findOrderDetail(id, client);

    if (current.status === status) {
      const items = await findOrderItems(id, client);
      return { ...detail, items };
    }
    if (current.status === 'dibatalkan') {
      throw new AppError(400, 'Pesanan yang dibatalkan tidak dapat diubah');
    }
    if (status === 'dibatalkan' && current.status === 'selesai') {
      throw new AppError(400, 'Pesanan yang sudah selesai tidak dapat dibatalkan');
    }

    if (status === 'dibatalkan') {
      await restoreOrderStock(client, id, req.user.id, 'Pembatalan pesanan');
    }

    if (
      status === 'selesai' &&
      detail.payment_method === 'cod' &&
      detail.payment_status !== 'lunas'
    ) {
      await client.query(
        "UPDATE orders SET payment_status = 'lunas', paid_at = now() WHERE id = $1",
        [id]
      );
    }

    await client.query('UPDATE orders SET status = $1 WHERE id = $2', [status, id]);

    const updated = await findOrderDetail(id, client);
    const items = await findOrderItems(id, client);
    return { ...updated, items };
  });

  sendSuccess(res, {
    message: 'Status pesanan berhasil diperbarui',
    data: order,
  });
});

export const cancelOrder = asyncHandler(async (req, res) => {
  const { id } = req.validated.params;

  const order = await withTransaction(async (client) => {
    const { rows } = await client.query(
      'SELECT id, user_id, status FROM orders WHERE id = $1 FOR UPDATE',
      [id]
    );
    const current = rows[0];

    if (!current || current.user_id !== req.user.id) {
      throw new AppError(404, 'Pesanan tidak ditemukan');
    }
    if (current.status === 'dibatalkan') {
      throw new AppError(400, 'Pesanan sudah dibatalkan');
    }
    if (current.status !== 'pending') {
      throw new AppError(400, 'Pesanan hanya bisa dibatalkan sebelum diproses');
    }

    await restoreOrderStock(client, id, req.user.id, 'Pembatalan pesanan');
    await client.query("UPDATE orders SET status = 'dibatalkan' WHERE id = $1", [id]);

    const detail = await findOrderDetail(id, client);
    const items = await findOrderItems(id, client);
    return { ...detail, items };
  });

  sendSuccess(res, {
    message: 'Pesanan berhasil dibatalkan',
    data: order,
  });
});

export const uploadOrderPayment = asyncHandler(async (req, res) => {
  const { id } = req.validated.params;

  if (!req.file) {
    throw new AppError(400, 'File bukti pembayaran wajib dikirim dengan field "image"');
  }

  const { rows } = await query(
    `SELECT id, user_id, status, payment_status, payment_proof_url
     FROM orders WHERE id = $1`,
    [id]
  );
  const order = rows[0];

  if (!order || order.user_id !== req.user.id) {
    if (req.file.filename) await removeUploadedFile(req.file.filename);
    throw new AppError(404, 'Pesanan tidak ditemukan');
  }
  if (order.status === 'dibatalkan') {
    if (req.file.filename) await removeUploadedFile(req.file.filename);
    throw new AppError(400, 'Pesanan sudah dibatalkan');
  }
  if (order.payment_status === 'lunas') {
    if (req.file.filename) await removeUploadedFile(req.file.filename);
    throw new AppError(400, 'Pembayaran pesanan sudah lunas');
  }

  let proofUrl;
  if (cloudinaryEnabled) {
    const result = await uploadImageBuffer(req.file.buffer, 'stok-toko/orders');
    proofUrl = result.secure_url;
  } else {
    proofUrl = `/uploads/${req.file.filename}`;
  }

  await query(
    `UPDATE orders
        SET payment_proof_url = $1, payment_status = 'menunggu_verifikasi'
      WHERE id = $2`,
    [proofUrl, id]
  );
  await removeProofFile(order.payment_proof_url);

  const detail = await findOrderDetail(id);
  detail.items = await findOrderItems(id);

  sendSuccess(res, {
    message: 'Bukti pembayaran berhasil diunggah',
    data: detail,
  });
});

export const verifyOrderPayment = asyncHandler(async (req, res) => {
  const { id } = req.validated.params;

  const { rows } = await query(
    `SELECT id, status, payment_method, payment_status, payment_proof_url
     FROM orders WHERE id = $1`,
    [id]
  );
  const order = rows[0];

  if (!order) {
    throw new AppError(404, 'Pesanan tidak ditemukan');
  }
  if (order.status === 'dibatalkan') {
    throw new AppError(400, 'Pesanan sudah dibatalkan');
  }
  if (!order.payment_proof_url && order.payment_method !== 'cod') {
    throw new AppError(400, 'Belum ada bukti pembayaran untuk diverifikasi');
  }

  if (order.payment_status !== 'lunas') {
    await query(
      `UPDATE orders
          SET payment_status = 'lunas', paid_at = now()
        WHERE id = $1`,
      [id]
    );
  }

  const detail = await findOrderDetail(id);
  detail.items = await findOrderItems(id);

  sendSuccess(res, {
    message: 'Pembayaran pesanan berhasil diverifikasi',
    data: detail,
  });
});
