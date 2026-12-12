import { Router } from 'express';

import {
  index,
  store,
  updateStatus,
} from '../../controllers/loans.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Peminjaman inventaris: semua endpoint membutuhkan login.
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);
router.patch('/:id/status', authenticateToken, updateStatus);

export default router;
