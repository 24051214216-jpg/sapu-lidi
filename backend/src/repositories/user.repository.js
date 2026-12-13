import { pool } from '../config/database.js';
import { normalizePhoneNumber } from '../utils/phone.js';

const USER_COLUMNS = `
  id,
  nama,
  "noHp",
  email,
  "emailVerifiedAt",
  role,
  status,
  "blokRumah",
  "noRumah",
  "fotoProfil",
  rt,
  rw,
  "createdAt",
  "updatedAt"
`;

/** Mencari akun berdasarkan nomor HP dengan dukungan beberapa format Indonesia. */
export async function findUserByPhone(phone, client = pool) {
  const normalizedPhone = normalizePhoneNumber(phone);
  if (!normalizedPhone) return null;

  const digits = normalizedPhone.replace(/\D/g, '');
  const phoneVariants = [...new Set([
    digits,
    `0${digits.slice(2)}`,
    digits.slice(2),
    `00${digits}`,
  ])];

  const result = await client.query(
    `SELECT ${USER_COLUMNS}, password, "deletedAt"
     FROM public."User"
     WHERE regexp_replace("noHp", '\\D', '', 'g') = ANY($1::text[])
     ORDER BY array_position(
       $1::text[],
       regexp_replace("noHp", '\\D', '', 'g')
     )
     LIMIT 1`,
    [phoneVariants],
  );

  return result.rows[0] || null;
}

export async function findUserById(id, client = pool) {
  const result = await client.query(
    `SELECT ${USER_COLUMNS}, password, "deletedAt"
     FROM public."User"
     WHERE id = $1
     LIMIT 1`,
    [id],
  );
  return result.rows[0] || null;
}

export async function createUser(data, client = pool) {
  const result = await client.query(
    `INSERT INTO public."User" (
      id, nama, "noHp", email, password, role, status,
      "blokRumah", "noRumah", "createdAt", "updatedAt"
    )
    VALUES (
      gen_random_uuid(), $1, $2, $3, $4,
      'WARGA', 'AKTIF', $5, $6, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    )
    RETURNING ${USER_COLUMNS}`,
    [
      data.nama,
      data.noHp,
      data.email,
      data.password,
      data.blokRumah,
      data.noRumah,
    ],
  );
  return result.rows[0];
}

/**
 * Dipakai untuk mengirim ulang verifikasi pada akun lama yang belum terverifikasi.
 * Perubahan email selalu mengosongkan emailVerifiedAt sampai OTP baru tervalidasi.
 */
export async function updateUserEmail(id, email, client = pool) {
  const result = await client.query(
    `UPDATE public."User"
     SET email = $1,
         "emailVerifiedAt" = NULL,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $2
       AND "deletedAt" IS NULL
     RETURNING id`,
    [email, id],
  );
  return result.rowCount > 0;
}

/** Email yang benar-benar dibuktikan melalui OTP akan ditandai terverifikasi. */
export async function markUserEmailVerified(id, client = pool) {
  const result = await client.query(
    `UPDATE public."User"
     SET "emailVerifiedAt" = CURRENT_TIMESTAMP,
         status = 'AKTIF',
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $1
       AND "deletedAt" IS NULL
       AND email IS NOT NULL
       AND BTRIM(email) <> ''
     RETURNING id`,
    [id],
  );
  return result.rowCount > 0;
}

export async function updateUserPassword(id, password, client = pool) {
  const result = await client.query(
    `UPDATE public."User"
     SET password = $1,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $2
       AND "deletedAt" IS NULL
     RETURNING id`,
    [password, id],
  );
  return result.rowCount > 0;
}

/** Mengubah nama tampilan pengguna; bidang lain tidak ikut berubah. */
export async function updateUserName(id, nama, client = pool) {
  const result = await client.query(
    `UPDATE public."User"
     SET nama = $1,
         "updatedAt" = CURRENT_TIMESTAMP
     WHERE id = $2
       AND "deletedAt" IS NULL
     RETURNING ${USER_COLUMNS}`,
    [nama, id],
  );

  return result.rows[0] || null;
}
