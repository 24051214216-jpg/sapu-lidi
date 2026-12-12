import { Router } from 'express';

import {
  index,
  remove,
  show,
  store,
  update,
  updateStatus,
} from '../../controllers/news.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Berita: semua endpoint membutuhkan login. Pengelolaan
// (ubah/hapus/status) ditegakkan per peran di service.
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);
router.get('/:id', authenticateToken, show);
router.put('/:id', authenticateToken, update);
router.patch('/:id/status', authenticateToken, updateStatus);
router.delete('/:id', authenticateToken, remove);

export default router;
