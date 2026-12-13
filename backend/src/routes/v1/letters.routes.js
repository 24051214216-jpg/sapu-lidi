import { Router } from 'express';

import {
  index,
  officialPdf,
  receiptPdf,
  show,
  store,
  types,
  updateStatus,
  verifyByToken,
} from '../../controllers/letters.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// E-Surat: semua endpoint membutuhkan login.
router.get('/types', authenticateToken, types);
router.get('/', authenticateToken, index);
router.post('/', authenticateToken, store);

// Verifikasi QR Code surat resmi (harus sebelum rute :id).
router.get('/verify/:token', authenticateToken, verifyByToken);

router.get('/:id', authenticateToken, show);
router.get('/:id/pdf', authenticateToken, officialPdf);
router.get('/:id/receipt.pdf', authenticateToken, receiptPdf);
router.patch('/:id/status', authenticateToken, updateStatus);

export default router;
