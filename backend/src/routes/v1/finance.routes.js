import { Router } from 'express';

import {
  cashReport,
  contacts,
  paymentProof,
  pendingPayments,
  submitPayment,
  summary,
  verifyPayment,
} from '../../controllers/finance.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';
import {
  uploadPaymentProof,
  verifyPaymentProofFile,
} from '../../middlewares/upload_payment.middleware.js';

const router = Router();

// Ringkasan keuangan warga: kas lingkungan, tagihan, dan pembayaran.
router.get('/summary', authenticateToken, summary);

// Pengajuan pembayaran iuran dengan bukti transfer (multipart).
router.post(
  '/payments',
  authenticateToken,
  uploadPaymentProof,
  verifyPaymentProofFile,
  submitPayment,
);

// Antrean verifikasi pengurus.
router.get('/payments/pending', authenticateToken, pendingPayments);

// Berkas bukti transfer untuk pemilik/pengurus.
router.get('/payments/:id/proof', authenticateToken, paymentProof);

// Keputusan pengurus atas satu pembayaran.
router.patch('/payments/:id/verify', authenticateToken, verifyPayment);

// PDF laporan kas dari data server.
router.get('/cash-report.pdf', authenticateToken, cashReport);

// Kontak pengurus keuangan dari data pengguna.
router.get('/contacts', authenticateToken, contacts);

export default router;
