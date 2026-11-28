import { Router } from 'express';
import {
  createOrder,
  getOrder,
  listOrders,
  updateOrderStatus,
} from '../controllers/order.controller.js';
import { authenticate } from '../middlewares/auth.js';
import { authorize } from '../middlewares/authorize.js';
import { validate } from '../middlewares/validate.js';
import { idParamSchema } from '../validators/common.validator.js';
import {
  createOrderBodySchema,
  orderQuerySchema,
  updateOrderStatusBodySchema,
} from '../validators/order.validator.js';

const router = Router();

router.use(authenticate);

router.get('/', validate({ query: orderQuerySchema }), listOrders);
router.get('/:id', validate({ params: idParamSchema }), getOrder);

router.post(
  '/',
  authorize('customer'),
  validate({ body: createOrderBodySchema }),
  createOrder
);

router.put(
  '/:id/status',
  authorize('admin'),
  validate({ params: idParamSchema, body: updateOrderStatusBodySchema }),
  updateOrderStatus
);

export default router;
