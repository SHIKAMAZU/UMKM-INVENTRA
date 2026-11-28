import { Router } from 'express';
import {
  cancelOrder,
  createOrder,
  getOrder,
  getPaymentInfo,
  listOrders,
  updateOrderStatus,
  uploadOrderPayment,
  verifyOrderPayment,
} from '../controllers/order.controller.js';
import { authenticate } from '../middlewares/auth.js';
import { authorize } from '../middlewares/authorize.js';
import { uploadPaymentProof } from '../middlewares/upload.js';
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
router.get('/payment-info', getPaymentInfo);
router.get('/:id', validate({ params: idParamSchema }), getOrder);

router.post(
  '/',
  authorize('customer'),
  validate({ body: createOrderBodySchema }),
  createOrder
);

router.put(
  '/:id/cancel',
  authorize('customer'),
  validate({ params: idParamSchema }),
  cancelOrder
);

router.post(
  '/:id/payment',
  authorize('customer'),
  validate({ params: idParamSchema }),
  uploadPaymentProof,
  uploadOrderPayment
);

router.put(
  '/:id/payment/verify',
  authorize('admin'),
  validate({ params: idParamSchema }),
  verifyOrderPayment
);

router.put(
  '/:id/status',
  authorize('admin'),
  validate({ params: idParamSchema, body: updateOrderStatusBodySchema }),
  updateOrderStatus
);

export default router;
