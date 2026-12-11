import { Router } from 'express';

import {
  checkout,
  index,
  store,
} from '../../controllers/guests.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Buku tamu: semua endpoint membutuhkan login.
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);
router.patch('/:id/checkout', authenticateToken, checkout);

export default router;
