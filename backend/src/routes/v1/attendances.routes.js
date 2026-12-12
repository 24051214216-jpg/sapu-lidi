import { Router } from 'express';

import {
  index,
  photo,
  store,
} from '../../controllers/attendances.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';
import {
  uploadAttendancePhoto,
  verifyAttendancePhoto,
} from '../../middlewares/upload_file.middleware.js';

const router = Router();

// Absensi: semua endpoint membutuhkan login. Foto tidak pernah
// disajikan sebagai berkas statis publik.
router.get('/', authenticateToken, index);
router.post(
  '/',
  authenticateToken,
  uploadAttendancePhoto,
  verifyAttendancePhoto,
  store,
);
router.get('/:id/photo', authenticateToken, photo);

export default router;
