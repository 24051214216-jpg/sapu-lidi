import { Router } from 'express';

import {
  index,
  readAll,
  readOne,
  unreadCount,
} from '../../controllers/notifications.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Notifikasi: semua endpoint membutuhkan login dan hanya
// mengakses data milik pengguna yang bersangkutan.
router.get('/', authenticateToken, index);
router.get('/unread-count', authenticateToken, unreadCount);
router.patch('/read-all', authenticateToken, readAll);
router.patch('/:id/read', authenticateToken, readOne);

export default router;
