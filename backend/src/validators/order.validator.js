import { z } from 'zod';
import { paginationQuerySchema } from './common.validator.js';

export const orderStatuses = ['pending', 'diproses', 'selesai', 'dibatalkan'];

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
});

export const orderQuerySchema = paginationQuerySchema.extend({
  status: z.enum(orderStatuses).optional(),
});

export const updateOrderStatusBodySchema = z.object({
  status: z.enum(orderStatuses),
});
