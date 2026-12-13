import { Router } from 'express';

import {
  createComment,
  history,
  index,
  remove,
  show,
  store,
  support,
  unsupport,
  update,
  updateStatus,
} from '../../controllers/aspirations.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Aspirasi: semua endpoint membutuhkan login. Kepemilikan,
// dukungan, dan perubahan status ditegakkan di service.
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);
router.get('/:id', authenticateToken, show);
router.put('/:id', authenticateToken, update);
router.delete('/:id', authenticateToken, remove);
router.post('/:id/support', authenticateToken, support);
router.delete('/:id/support', authenticateToken, unsupport);
router.post('/:id/comments', authenticateToken, createComment);
router.get('/:id/history', authenticateToken, history);
router.patch('/:id/status', authenticateToken, updateStatus);

export default router;
