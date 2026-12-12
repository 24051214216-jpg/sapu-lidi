import { Router } from 'express';

import { assetDetail, assets } from '../../controllers/inventory.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Katalog inventaris dapat dibaca semua pengguna yang sudah login.
router.get('/assets', authenticateToken, assets);
router.get('/assets/:id', authenticateToken, assetDetail);

export default router;
