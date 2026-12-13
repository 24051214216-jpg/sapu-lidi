import { pool } from '../config/database.js';
import { env } from '../config/env.config.js';
import { OTP_PURPOSE, USER_STATUS } from '../config/constants.config.js';

import {
  createUser,
  findUserById,
  findUserByPhone,
  markUserEmailVerified,
  updateUserEmail,
  updateUserName,
  updateUserPassword,
} from '../repositories/user.repository.js';

import {
  consumeOtp,
  consumePreviousOtps,
  createOtp,
  findLatestActiveOtp,
  incrementOtpAttempts,
} from '../repositories/otp.repository.js';

import {
  comparePassword,
  hashPassword,
  hashOtp,
  safeCompareHash,
  createPasswordFingerprint,
} from '../utils/hash.js';

import {
  createAccessToken,
  createResetToken,
  verifyResetToken,
} from '../utils/jwt.js';

import { AppError } from '../utils/app_error.js';
import {
  createOtpForPhone,
  isOtpExpired,
  hasOtpExceededAttempts,
} from './otp.service.js';
import { sendEmailOtp } from './email.service.js';

function isActiveUser(user) {
  return Boolean(
    user
      && !user.deletedAt
      && user.status === USER_STATUS.AKTIF,
  );
}

function isNotRejectedUser(user) {
  return Boolean(
    user
      && !user.deletedAt
      && user.status !== USER_STATUS.DITOLAK,
  );
}

function isEmailVerified(user) {
  return Boolean(user?.emailVerifiedAt);
}

function publicUser(user) {
  return {
    id: user.id,
    nama: user.nama,
    noHp: user.noHp,
    email: user.email,
    emailVerified: isEmailVerified(user),
    role: user.role,
    status: user.status,
    blokRumah: user.blokRumah,
    noRumah: user.noRumah,
    fotoProfil: user.fotoProfil,
    rt: user.rt,
    rw: user.rw,
  };
}

function createAuthResult(user) {
  return {
    user: publicUser(user),
    accessToken: createAccessToken(user),
    tokenType: 'Bearer',
    expiresIn: env.jwt.expiresIn,
  };
}

function maskEmail(email) {
  const [local, domain] = String(email || '').split('@');
  if (!local || !domain) return '';
  return `${local.slice(0, 1)}${'*'.repeat(Math.max(3, local.length - 1))}@${domain}`;
}


function assertResendCooldown(latestOtp) {
  if (!latestOtp) return;

  const elapsedSeconds =
    (Date.now() - new Date(latestOtp.createdAt).getTime()) / 1000;

  if (elapsedSeconds < 60) {
    throw new AppError(
      'Mohon tunggu 60 detik sebelum meminta OTP kembali.',
      429,
    );
  }
}

async function sendOtpOrConsume({
  phone,
  email,
  purpose,
  otpData,
}) {
  try {
    await sendEmailOtp(email, otpData.otp, purpose);
  } catch (error) {
    // Catat penyebab SMTP secara internal, tanpa pernah mencatat SMTP password.
    console.error('[BREVO SMTP] Pengiriman OTP gagal:', {
      purpose,
      code: error?.code,
      command: error?.command,
      responseCode: error?.responseCode,
      message: error?.message,
    });

    await pool.query(
      `UPDATE public."AuthOtp"
       SET "consumedAt" = CURRENT_TIMESTAMP
       WHERE "noHp" = $1
         AND purpose = $2
         AND "challengeId" IS NULL
         AND "consumedAt" IS NULL`,
      [phone, purpose],
    );

    throw new AppError(
      'OTP gagal dikirim. Periksa konfigurasi SMTP Brevo atau coba kembali beberapa saat lagi.',
      502,
    );
  }
}

/**
 * Registrasi membuat akun aktif tanpa persetujuan RT, tetapi akses akun baru
 * diberikan setelah email dibuktikan melalui OTP REGISTRATION.
 *
 * Jika request sebelumnya berhasil membuat akun tetapi pengiriman email gagal,
 * pemilik akun dapat mengirim ulang melalui form yang sama menggunakan nomor
 * HP dan password yang sama. Email belum dianggap terverifikasi sampai OTP sah.
 */
export async function registerUser(data) {
  const client = await pool.connect();

  let user;
  let otpData;
  const email = data.email.trim().toLowerCase();

  try {
    await client.query('BEGIN');

    const existingUser = await findUserByPhone(data.noHp, client);

    if (existingUser?.deletedAt) {
      throw new AppError(
        'Nomor HP pernah digunakan pada akun yang dihapus. Hubungi administrator.',
        409,
      );
    }

    if (existingUser && isEmailVerified(existingUser)) {
      throw new AppError(
        'Nomor HP sudah terdaftar dan email telah diverifikasi. Silakan masuk.',
        409,
      );
    }

    if (existingUser) {
      if (!isNotRejectedUser(existingUser)) {
        throw new AppError(
          'Akun tidak dapat didaftarkan kembali. Hubungi administrator.',
          403,
        );
      }

      const passwordMatches = await comparePassword(
        data.password,
        existingUser.password,
      );

      if (!passwordMatches) {
        throw new AppError(
          'Nomor HP sudah memiliki pendaftaran yang belum diverifikasi. Periksa kembali password.',
          409,
        );
      }

      // Mendukung pemulihan akun yang terlanjur tersimpan oleh alur registrasi lama.
      const emailUpdated = await updateUserEmail(
        existingUser.id,
        email,
        client,
      );

      if (!emailUpdated) {
        throw new AppError('Data akun gagal diperbarui.', 500);
      }

      user = await findUserByPhone(data.noHp, client);
    } else {
      const passwordHash = await hashPassword(data.password);
      user = await createUser({
        ...data,
        email,
        password: passwordHash,
      }, client);
    }

    if (!user?.email) {
      throw new AppError('Alamat email wajib tersedia untuk verifikasi.', 400);
    }

    const latestOtp = await findLatestActiveOtp(
      data.noHp,
      OTP_PURPOSE.REGISTRATION,
      client,
      null,
    );
    assertResendCooldown(latestOtp);

    await consumePreviousOtps(
      data.noHp,
      OTP_PURPOSE.REGISTRATION,
      client,
      null,
    );

    otpData = createOtpForPhone(data.noHp, OTP_PURPOSE.REGISTRATION);
    await createOtp({
      phone: data.noHp,
      purpose: OTP_PURPOSE.REGISTRATION,
      otpHash: otpData.otpHash,
      expiresAt: otpData.expiresAt,
      challengeId: null,
    }, client);

    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});

    if (error.code === '23505') {
      throw new AppError('Nomor HP atau email sudah digunakan akun lain.', 409);
    }

    throw error;
  } finally {
    client.release();
  }

  await sendOtpOrConsume({
    phone: data.noHp,
    email,
    purpose: OTP_PURPOSE.REGISTRATION,
    otpData,
  });

  return {
    noHp: data.noHp,
    emailMasked: maskEmail(email),
    purpose: OTP_PURPOSE.REGISTRATION,
    expiresIn: env.otp.expiresMinutes * 60,
  };
}

/**
 * Login rutin hanya memerlukan nomor HP dan password.
 * OTP tidak dikirim pada login; OTP hanya dipakai untuk registrasi dan reset password.
 */
export async function loginUser(data) {
  const user = await findUserByPhone(data.noHp);

  if (!user || user.deletedAt) {
    throw new AppError('Nomor HP atau password salah.', 401);
  }

  const passwordMatches = await comparePassword(data.password, user.password);
  if (!passwordMatches) {
    throw new AppError('Nomor HP atau password salah.', 401);
  }

  if (!isActiveUser(user)) {
    throw new AppError('Akun belum aktif atau tidak dapat digunakan.', 403);
  }

  if (!user.email) {
    throw new AppError(
      'Email akun belum terdaftar. Silakan hubungi administrator untuk memperbarui email.',
      409,
    );
  }

  if (!isEmailVerified(user)) {
    throw new AppError(
      'Email akun belum diverifikasi. Selesaikan verifikasi pendaftaran satu kali terlebih dahulu.',
      403,
    );
  }

  // Token dibuat di backend dan disimpan otomatis oleh Flutter.
  return createAuthResult(user);
}

/**
 * OTP hanya tersedia untuk verifikasi registrasi dan reset password.
 */
export async function requestOtp(data) {
  const { noHp: phone, purpose } = data;
  const client = await pool.connect();

  let email;
  let otpData;

  try {
    await client.query('BEGIN');

    const user = await findUserByPhone(phone, client);
    if (!isNotRejectedUser(user)) {
      throw new AppError('Akun tidak ditemukan atau tidak dapat digunakan.', 404);
    }

    if (purpose === OTP_PURPOSE.REGISTRATION) {
      if (isEmailVerified(user)) {
        throw new AppError('Email akun sudah diverifikasi. Silakan masuk.', 409);
      }
    } else if (purpose === OTP_PURPOSE.RESET_PASSWORD) {
      if (!isActiveUser(user)) {
        throw new AppError('Akun tidak ditemukan atau belum aktif.', 404);
      }
      if (!isEmailVerified(user)) {
        throw new AppError('Verifikasi email akun terlebih dahulu.', 409);
      }
    } else {
      throw new AppError('Tujuan OTP tidak valid.', 400);
    }

    email = user.email;
    if (!email) {
      throw new AppError(
        'Email akun belum terdaftar. Perbarui email sebelum meminta OTP.',
        409,
      );
    }

    const latestOtp = await findLatestActiveOtp(phone, purpose, client, null);
    assertResendCooldown(latestOtp);

    await consumePreviousOtps(phone, purpose, client, null);
    otpData = createOtpForPhone(phone, purpose);

    await createOtp({
      phone,
      purpose,
      otpHash: otpData.otpHash,
      expiresAt: otpData.expiresAt,
      challengeId: null,
    }, client);

    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    throw error;
  } finally {
    client.release();
  }

  await sendOtpOrConsume({
    phone,
    email,
    purpose,
    otpData,
  });

  return {
    message: 'OTP berhasil dikirim ke email terdaftar.',
    emailMasked: maskEmail(email),
    expiresIn: env.otp.expiresMinutes * 60,
  };
}

/** Verifikasi email registrasi atau OTP reset password; tidak ada OTP login. */
export async function verifyOtp(data) {
  const { noHp: phone, purpose, otp } = data;
  const isRegistration = purpose === OTP_PURPOSE.REGISTRATION;
  const client = await pool.connect();

  let outcome;

  try {
    await client.query('BEGIN');

    const otpResult = await client.query(
      `SELECT *
       FROM public."AuthOtp"
       WHERE "noHp" = $1
         AND purpose = $2
         AND "challengeId" IS NULL
         AND "consumedAt" IS NULL
       ORDER BY "createdAt" DESC
       LIMIT 1
       FOR UPDATE`,
      [phone, purpose],
    );

    const otpRecord = otpResult.rows[0];
    if (!otpRecord) {
      throw new AppError(
        'OTP tidak ditemukan atau sudah digunakan. Silakan minta OTP baru.',
        400,
      );
    }

    if (isOtpExpired(otpRecord)) {
      await consumeOtp(otpRecord.id, client);
      outcome = { error: new AppError('OTP sudah kedaluwarsa.', 400) };
    } else if (hasOtpExceededAttempts(otpRecord)) {
      await consumeOtp(otpRecord.id, client);
      outcome = {
        error: new AppError(
          'Batas percobaan OTP telah tercapai. Minta OTP baru.',
          429,
        ),
      };
    } else {
      const submittedHash = hashOtp(phone, purpose, otp);

      if (!safeCompareHash(otpRecord.otpHash, submittedHash)) {
        await incrementOtpAttempts(otpRecord.id, client);
        outcome = { error: new AppError('Kode OTP salah.', 400) };
      } else {
        await consumeOtp(otpRecord.id, client);
        const user = await findUserByPhone(phone, client);

        if (!isNotRejectedUser(user)) {
          outcome = {
            error: new AppError('Akun tidak ditemukan atau tidak dapat digunakan.', 403),
          };
        } else if (isRegistration && isEmailVerified(user)) {
          outcome = {
            error: new AppError('Email akun sudah diverifikasi. Silakan masuk.', 409),
          };
        } else if (isRegistration) {
          const marked = await markUserEmailVerified(user.id, client);
          if (!marked) {
            outcome = {
              error: new AppError('Email gagal ditandai terverifikasi. Coba kembali.', 500),
            };
          } else {
            const verifiedUser = await findUserById(user.id, client);
            outcome = { user: verifiedUser };
          }
        } else if (!isActiveUser(user)) {
          outcome = {
            error: new AppError('Akun tidak ditemukan atau belum aktif.', 403),
          };
        } else if (!isEmailVerified(user)) {
          outcome = {
            error: new AppError('Email akun belum diverifikasi.', 403),
          };
        } else {
          outcome = { user };
        }
      }
    }

    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    throw error;
  } finally {
    client.release();
  }

  if (outcome?.error) throw outcome.error;

  if (isRegistration) {
    return createAuthResult(outcome.user);
  }

  return {
    resetToken: createResetToken(outcome.user),
    tokenType: 'Bearer',
    expiresIn: '10m',
  };
}

export async function resetPassword(data) {
  let payload;

  try {
    payload = verifyResetToken(data.resetToken);
  } catch {
    throw new AppError(
      'Reset token tidak valid atau sudah kedaluwarsa.',
      401,
    );
  }

  if (
    payload.type !== 'password_reset'
    || !payload.sub
    || !payload.passwordFingerprint
  ) {
    throw new AppError('Reset token tidak valid.', 401);
  }

  const user = await findUserById(payload.sub);
  if (!isActiveUser(user) || !isEmailVerified(user)) {
    throw new AppError('Akun tidak ditemukan, belum aktif, atau email belum diverifikasi.', 404);
  }

  const currentFingerprint = createPasswordFingerprint(user.password);
  if (currentFingerprint !== payload.passwordFingerprint) {
    throw new AppError(
      'Reset token sudah digunakan atau tidak berlaku.',
      401,
    );
  }

  const newHashedPassword = await hashPassword(data.newPassword);
  const updated = await updateUserPassword(user.id, newHashedPassword);

  if (!updated) {
    throw new AppError('Gagal memperbarui password.', 500);
  }

  return { message: 'Password berhasil diperbarui.' };
}

export async function getCurrentUser(userId) {
  const user = await findUserById(userId);
  if (!isActiveUser(user)) {
    throw new AppError(
      'Pengguna tidak ditemukan atau akun tidak aktif.',
      404,
    );
  }
  return publicUser(user);
}

/**
 * Mengubah nama tampilan pengguna yang sedang login.
 * Hanya nama yang berubah; nomor HP, blok/nomor rumah, peran, dan
 * status akun tidak dapat diubah melalui endpoint ini.
 */
export async function updateCurrentUserName(userId, nama) {
  const current = await findUserById(userId);

  if (!isActiveUser(current)) {
    throw new AppError(
      'Pengguna tidak ditemukan atau akun tidak aktif.',
      404,
    );
  }

  const updated = await updateUserName(userId, nama);

  if (!updated) {
    throw new AppError('Pengguna tidak ditemukan.', 404);
  }

  return publicUser(updated);
}
