import { Router } from 'express';

import { summary } from '../../controllers/finance.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Ringkasan keuangan warga: kas lingkungan, tagihan, dan pembayaran.
router.get('/summary', authenticateToken, summary);

export default router;
