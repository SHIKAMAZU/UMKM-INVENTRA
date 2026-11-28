import { query, withTransaction } from '../db/pool.js';
import { AppError } from '../utils/AppError.js';
import { asyncHandler } from '../utils/asyncHandler.js';
import { sendSuccess } from '../utils/response.js';

const isStaff = (user) => user.role === 'admin' || user.role === 'staff';

async function findOrderItems(orderId, client = null) {
  const runner = client ?? { query };
  const { rows } = await runner.query(
    `SELECT id, product_id, product_name, price, quantity, subtotal
     FROM order_items WHERE order_id = $1 ORDER BY id`,
    [orderId]
  );
  return rows;
}

export const createOrder = asyncHandler(async (req, res) => {
  const { items } = req.validated.body;
  const ordered = [...items].sort((a, b) => a.product_id - b.product_id);

  const order = await withTransaction(async (client) => {
    let total = 0;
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
      total += subtotal;
      prepared.push({ ...product, quantity: item.quantity, subtotal });
    }

    const orderResult = await client.query(
      `INSERT INTO orders (user_id, total, status)
       VALUES ($1, $2, 'pending')
       RETURNING id, user_id, total, status, note, created_at, updated_at`,
      [req.user.id, total]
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

    const orderItems = await findOrderItems(newOrder.id, client);

    return { ...newOrder, items: orderItems };
  });

  sendSuccess(res, {
    status: 201,
    message: 'Pesanan berhasil dibuat',
    data: order,
  });
});

export const listOrders = asyncHandler(async (req, res) => {
  const { page, limit, status } = req.validated.query;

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

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  const countResult = await query(
    `SELECT COUNT(*)::int AS total FROM orders o ${where}`,
    values
  );
  const total = countResult.rows[0].total;

  values.push(limit, (page - 1) * limit);
  const { rows } = await query(
    `SELECT o.id, o.user_id, u.name AS user_name, u.email AS user_email,
            o.total, o.status, o.note, o.created_at, o.updated_at,
            (SELECT p.image_url
               FROM order_items oi2
               JOIN products p ON p.id = oi2.product_id
              WHERE oi2.order_id = o.id
              ORDER BY oi2.id
              LIMIT 1) AS image_url,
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

  const { rows } = await query(
    `SELECT o.id, o.user_id, u.name AS user_name, u.email AS user_email,
            o.total, o.status, o.note, o.created_at, o.updated_at
     FROM orders o
     JOIN users u ON u.id = o.user_id
     WHERE o.id = $1`,
    [id]
  );
  const order = rows[0];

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
    if (current.status === status) {
      const items = await findOrderItems(id, client);
      const detail = await client.query(
        `SELECT o.id, o.user_id, u.name AS user_name, u.email AS user_email,
                o.total, o.status, o.note, o.created_at, o.updated_at
         FROM orders o JOIN users u ON u.id = o.user_id WHERE o.id = $1`,
        [id]
      );
      return { ...detail.rows[0], items };
    }
    if (current.status === 'dibatalkan') {
      throw new AppError(400, 'Pesanan yang dibatalkan tidak dapat diubah');
    }
    if (status === 'dibatalkan' && current.status === 'selesai') {
      throw new AppError(400, 'Pesanan yang sudah selesai tidak dapat dibatalkan');
    }

    if (status === 'dibatalkan') {
      const items = await findOrderItems(id, client);
      for (const item of items) {
        await client.query(
          'UPDATE products SET stock = stock + $1 WHERE id = $2',
          [item.quantity, item.product_id]
        );
        await client.query(
          `INSERT INTO stock_movements (product_id, user_id, type, quantity, note)
           VALUES ($1, $2, 'in', $3, $4)`,
          [
            item.product_id,
            req.user.id,
            item.quantity,
            `Pembatalan pesanan #${id}`,
          ]
        );
      }
    }

    const updated = await client.query(
      `UPDATE orders SET status = $1 WHERE id = $2
       RETURNING id, user_id, total, status, note, created_at, updated_at`,
      [status, id]
    );

    const items = await findOrderItems(id, client);
    return { ...updated.rows[0], items };
  });

  sendSuccess(res, {
    message: 'Status pesanan berhasil diperbarui',
    data: order,
  });
});
