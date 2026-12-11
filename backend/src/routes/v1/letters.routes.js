import { Router } from 'express';

import {
  index,
  show,
  store,
  types,
  updateStatus,
} from '../../controllers/letters.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// E-Surat: semua endpoint membutuhkan login.
router.get('/types', authenticateToken, types);
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);
router.get('/:id', authenticateToken, show);
router.patch('/:id/status', authenticateToken, updateStatus);

export default router;
