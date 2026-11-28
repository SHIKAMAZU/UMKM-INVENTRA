import { z } from 'zod';
import { paginationQuerySchema } from './common.validator.js';

export const orderStatuses = ['pending', 'diproses', 'selesai', 'dibatalkan'];
export const paymentMethods = ['transfer', 'cod', 'ewallet'];
export const paymentStatuses = ['belum_bayar', 'menunggu_verifikasi', 'lunas'];

export const createOrderBodySchema = z.object({
  items: z
    .array(
      z.object({
        product_id: z.coerce
          .number()
          .int('Produk tidak valid')
          .positive('Produk tidak valid'),
        quantity: z.coerce
          .number()
          .int('Jumlah harus bilangan bulat')
          .positive('Jumlah harus lebih dari 0'),
      })
    )
    .min(1, 'Minimal satu barang')
    .max(50, 'Maksimal 50 barang')
    .refine(
      (items) =>
        new Set(items.map((item) => item.product_id)).size === items.length,
      { message: 'Produk tidak boleh duplikat' }
    ),
  note: z.string().trim().max(500, 'Catatan maksimal 500 karakter').optional(),
  payment_method: z.enum(paymentMethods, {
    errorMap: () => ({ message: 'Metode pembayaran tidak valid' }),
  }),
  shipping_address: z
    .string()
    .trim()
    .min(5, 'Alamat pengiriman minimal 5 karakter')
    .max(500, 'Alamat pengiriman maksimal 500 karakter'),
  phone: z
    .string()
    .trim()
    .min(8, 'Nomor HP minimal 8 karakter')
    .max(30, 'Nomor HP maksimal 30 karakter'),
  shipping_cost: z.coerce
    .number()
    .min(0, 'Biaya kirim tidak boleh negatif')
    .max(100000000, 'Biaya kirim terlalu besar')
    .default(0),
});

export const orderQuerySchema = paginationQuerySchema.extend({
  status: z.enum(orderStatuses).optional(),
  payment_status: z.enum(paymentStatuses).optional(),
  search: z.string().trim().max(100).optional(),
});

export const updateOrderStatusBodySchema = z.object({
  status: z.enum(orderStatuses),
});
