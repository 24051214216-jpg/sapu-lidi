import { Router } from 'express';

import { index, show } from '../../controllers/agendas.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';

const router = Router();

// Agenda kegiatan: read-only pada tahap ini, semua endpoint butuh login.
router.get('/', authenticateToken, index);
router.get('/:id', authenticateToken, show);

export default router;
