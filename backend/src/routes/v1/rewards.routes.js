import { Router } from 'express';

import {
  mySummary,
  pending,
  publicSummaries,
  storeContribution,
  verify,
} from '../../controllers/rewards.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Community Rewards MVP: semua endpoint membutuhkan login. Otorisasi role
// ditegakkan kembali di service, bukan hanya disembunyikan di UI.
router.get('/me', authenticateToken, mySummary);
router.get('/public', authenticateToken, publicSummaries);
router.get('/pending', authenticateToken, pending);
router.post('/contributions', authenticateToken, storeContribution);
router.patch('/contributions/:id/verify', authenticateToken, verify);

export default router;
