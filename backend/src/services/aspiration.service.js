import {
  ASPIRATION_STATUS,
  ASPIRATION_STATUS_LABEL,
  ASPIRATION_TRANSITIONS,
} from '../constants/aspiration.js';
import {
  canManageAspirationStatus,
  canModifyOwnAspiration,
} from '../policies/aspiration.policy.js';
import * as aspirationRepository from '../repositories/aspiration.repository.js';
import * as userRepository from '../repositories/user.repository.js';
import { AppError } from '../utils/app_error.js';
import { withTransaction } from '../utils/transaction.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

export function formatAspiration(row) {
  const status = row.status ?? ASPIRATION_STATUS.DIAJUKAN;

  return {
    id: row.id,
    userId: row.userId,
    judul: row.judul,
    isi: row.isi,
    kategori: row.kategori,
    status,
    statusLabel: ASPIRATION_STATUS_LABEL[status] ?? status,
    gambarUrl: row.gambarUrl ?? null,
    gambarCaption: row.gambarCaption ?? null,
    tanggapan: row.tanggapan ?? null,
    tanggapanOleh: row.tanggapanOleh ?? null,
    namaPengaju: row.namaPengaju ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    supportCount: Number(row.supportCount ?? 0),
    commentCount: Number(row.commentCount ?? 0),
    viewerSupported: row.viewerSupported === true,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

export function formatComment(row) {
  return {
    id: row.id,
    aspirationId: row.aspirationId,
    userId: row.userId,
    isi: row.isi,
    namaKomentator: row.namaKomentator ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
  };
}

export function formatStatusHistory(row) {
  return {
    id: row.id,
    aspirationId: row.aspirationId,
    fromStatus: row.fromStatus ?? null,
    toStatus: row.toStatus,
    changedBy: row.changedBy,
    namaPetugas: row.namaPetugas ?? null,
    alasan: row.alasan ?? null,
    createdAt: isoOrNull(row.createdAt),
  };
}

/** Daftar aspirasi untuk semua pengguna terautentikasi. */
export async function listAspirations(
  {
    userId,
    kategori = null,
    status = null,
    q = null,
    mineOnly = false,
    limit = 50,
    offset = 0,
  },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const [rows, counts] = await Promise.all([
    repository.findAspirations({
      viewerUserId: userId,
      kategori,
      status,
      q,
      mineOnly,
      limit,
      offset,
    }),
    repository.countAspirations(),
  ]);

  const aspirations = rows.map(formatAspiration);

  return {
    aspirations,
    total: Number(counts?.total ?? aspirations.length),
    counts: {
      diusulkan: Number(counts?.total ?? aspirations.length),
      diproses: Number(counts?.diproses ?? 0),
      selesai: Number(counts?.selesai ?? 0),
    },
  };
}

/** Detail aspirasi beserta komentarnya. */
export async function getAspirationDetail(
  { userId, aspirationId },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  const comments = await repository.findCommentsByAspiration(aspirationId);

  return {
    aspiration: formatAspiration(aspiration),
    comments: comments.map(formatComment),
  };
}

/** Warga mengajukan aspirasi baru berstatus DIAJUKAN. */
export async function createAspiration(
  { userId, role, input },
  dependencies = {},
) {
  const repository =
    dependencies.aspirationRepository ?? aspirationRepository;
  const runTransaction =
    dependencies.transactionRunner ?? withTransaction;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (role !== 'WARGA') {
    throw new AppError(
      'Hanya warga yang dapat mengajukan aspirasi.',
      403,
    );
  }

  return runTransaction(async (client) => {
    const created = await repository.createAspiration(
      {
        userId,
        judul: input.judul,
        isi: input.isi,
        kategori: input.kategori,
        gambarUrl: input.gambarUrl ?? null,
        gambarCaption: input.gambarCaption ?? null,
      },
      client,
    );

    await repository.insertStatusHistory(
      {
        aspirationId: created.id,
        fromStatus: null,
        toStatus: ASPIRATION_STATUS.DIAJUKAN,
        changedBy: userId,
        alasan: null,
      },
      client,
    );

    return formatAspiration(created);
  });
}

/**
 * Mengubah aspirasi: pengurus (Ketua RT) untuk semua, penulis hanya
 * miliknya yang masih DIAJUKAN.
 */
export async function updateAspiration(
  { userId, role, aspirationId, input },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  if (!canModifyOwnAspiration({ userId, role, aspiration })) {
    throw new AppError(
      'Kamu tidak berhak mengubah aspirasi ini.',
      403,
    );
  }

  const updated = await repository.updateAspiration(
    aspirationId,
    input,
    userId,
  );

  if (!updated) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  return formatAspiration(updated);
}

/** Mengarsipkan aspirasi secara lunak sesuai kewenangan yang sama. */
export async function deleteAspiration(
  { userId, role, aspirationId },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  if (!canModifyOwnAspiration({ userId, role, aspiration })) {
    throw new AppError(
      'Kamu tidak berhak menghapus aspirasi ini.',
      403,
    );
  }

  await repository.softDeleteAspiration(aspirationId);

  return formatAspiration(aspiration);
}

/** Mendukung aspirasi; dukungan ganda dari pengguna yang sama ditolak. */
export async function supportAspiration(
  { userId, aspirationId },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  const existing = await repository.findSupport(aspirationId, userId);

  if (existing) {
    throw new AppError('Kamu sudah mendukung aspirasi ini.', 409);
  }

  try {
    await repository.addSupport(aspirationId, userId);
  } catch (error) {
    if (error?.code === '23505') {
      throw new AppError('Kamu sudah mendukung aspirasi ini.', 409);
    }
    throw error;
  }

  const updated = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  return formatAspiration(updated);
}

/** Membatalkan dukungan sendiri (idempoten). */
export async function unsupportAspiration(
  { userId, aspirationId },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  await repository.removeSupport(aspirationId, userId);

  const updated = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  return formatAspiration(updated);
}

/** Menambah komentar; aspirasi yang ditolak tidak dapat dikomentari. */
export async function addAspirationComment(
  { userId, aspirationId, input },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  if ((aspiration.status ?? ASPIRATION_STATUS.DIAJUKAN) === ASPIRATION_STATUS.DITOLAK) {
    throw new AppError(
      'Aspirasi yang ditolak tidak dapat dikomentari.',
      409,
    );
  }

  const comment = await repository.createComment({
    aspirationId,
    userId,
    isi: input.isi,
  });

  return formatComment(comment);
}

/** Riwayat perubahan status aspirasi. */
export async function getAspirationStatusHistory(
  { userId, aspirationId },
  repository = aspirationRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const aspiration = await repository.findAspirationById(
    aspirationId,
    userId,
  );

  if (!aspiration) {
    throw new AppError('Aspirasi tidak ditemukan.', 404);
  }

  const history = await repository.findStatusHistory(aspirationId);

  return { history: history.map(formatStatusHistory) };
}

/**
 * Perubahan status oleh Ketua RT dalam satu transaksi bersama
 * pencatatan jejak statusnya.
 */
export async function updateAspirationStatus(
  { userId, role, aspirationId, status, alasan = null, tanggapan = null },
  dependencies = {},
) {
  const repository =
    dependencies.aspirationRepository ?? aspirationRepository;
  const runTransaction =
    dependencies.transactionRunner ?? withTransaction;
  const users = dependencies.userRepository ?? userRepository;

  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canManageAspirationStatus(role)) {
    throw new AppError(
      'Hanya Ketua RT yang berwenang mengubah status aspirasi.',
      403,
    );
  }

  return runTransaction(async (client) => {
    const aspiration = await repository.findAspirationForUpdate(
      aspirationId,
      client,
    );

    if (!aspiration) {
      throw new AppError('Aspirasi tidak ditemukan.', 404);
    }

    const currentStatus =
      aspiration.status ?? ASPIRATION_STATUS.DIAJUKAN;

    if (currentStatus === status) {
      throw new AppError(
        `Status aspirasi sudah ${ASPIRATION_STATUS_LABEL[status] ?? status}.`,
        409,
      );
    }

    if (!(ASPIRATION_TRANSITIONS[currentStatus] ?? []).includes(status)) {
      throw new AppError(
        'Perubahan status tidak diizinkan dari status saat ini.',
        409,
      );
    }

    let tanggapanOleh = null;
    if (tanggapan) {
      const changer = await users.findUserById(userId, client);
      tanggapanOleh = changer?.nama ?? null;
    }

    const updated = await repository.updateAspirationStatus(
      aspirationId,
      status,
      { tanggapan, tanggapanOleh },
      client,
    );

    if (!updated) {
      throw new AppError('Aspirasi tidak ditemukan.', 404);
    }

    await repository.insertStatusHistory(
      {
        aspirationId,
        fromStatus: currentStatus,
        toStatus: status,
        changedBy: userId,
        alasan: alasan ?? null,
      },
      client,
    );

    return formatAspiration(updated);
  });
}
