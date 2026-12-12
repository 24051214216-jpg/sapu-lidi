import {
  NEWS_SCOPES,
  NEWS_STATUS,
  NEWS_STATUS_LABEL,
} from '../constants/news.js';
import {
  canManageNews,
  canViewUnpublishedNews,
} from '../policies/news.policy.js';
import * as newsRepository from '../repositories/news.repository.js';
import { AppError } from '../utils/app_error.js';

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  if (Number.isNaN(date.getTime())) return null;

  return date.toISOString();
}

export function formatNews(row) {
  const status = row.status ?? NEWS_STATUS.TERBIT;

  return {
    id: row.id,
    authorId: row.authorId,
    judul: row.judul,
    konten: row.konten,
    kategori: row.kategori,
    gambarUrl: row.gambarUrl ?? null,
    status,
    statusLabel: NEWS_STATUS_LABEL[status] ?? status,
    isPublished: status === NEWS_STATUS.TERBIT,
    namaPenulis: row.namaPenulis ?? null,
    blokRumah: row.blokRumah ?? null,
    noRumah: row.noRumah ?? null,
    createdAt: isoOrNull(row.createdAt),
    updatedAt: isoOrNull(row.updatedAt),
  };
}

/**
 * Daftar berita. Warga hanya melihat yang TERBIT; pengurus dapat
 * melihat semua status atau memfilter status tertentu.
 */
export async function listNews(
  {
    userId,
    role,
    kategori = null,
    cakupan = null,
    q = null,
    status = null,
    limit = 50,
  },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const manager = canViewUnpublishedNews(role);

  const statuses = manager
    ? status
      ? [status]
      : null
    : [NEWS_STATUS.TERBIT];

  const rows = await repository.findNews({
    kategori,
    scopeCategories: cakupan ? NEWS_SCOPES[cakupan] ?? null : null,
    q,
    statuses,
    limit,
  });

  const news = rows.map(formatNews);

  return { news, total: news.length };
}

/** Detail berita; yang belum terbit hanya untuk pengurus (lainnya 404). */
export async function getNews(
  { userId, role, newsId },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const news = await repository.findNewsById(newsId);

  if (!news) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  if (
    (news.status ?? NEWS_STATUS.TERBIT) !== NEWS_STATUS.TERBIT &&
    !canViewUnpublishedNews(role)
  ) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  return formatNews(news);
}

/**
 * Membuat berita. Pengurus langsung menerbitkan (TERBIT);
 * kabar warga berstatus MENUNGGU sampai diverifikasi pengurus.
 */
export async function createNews(
  { userId, role, input },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const status = canManageNews(role)
    ? NEWS_STATUS.TERBIT
    : NEWS_STATUS.MENUNGGU;

  const news = await repository.createNews({
    authorId: userId,
    judul: input.judul,
    konten: input.konten,
    kategori: input.kategori,
    gambarUrl: input.gambarUrl ?? null,
    status,
  });

  return formatNews(news);
}

function assertCanModify({ userId, role, news }) {
  if (canManageNews(role)) return;

  const isOwnPending =
    news.authorId === userId &&
    (news.status ?? NEWS_STATUS.TERBIT) === NEWS_STATUS.MENUNGGU;

  if (!isOwnPending) {
    throw new AppError(
      'Kamu tidak berhak mengubah berita ini.',
      403,
    );
  }
}

/** Pengurus dapat mengubah semua berita; penulis pada kabar yang masih menunggu. */
export async function updateNews(
  { userId, role, newsId, input },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const news = await repository.findNewsById(newsId);

  if (!news) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  assertCanModify({ userId, role, news });

  const updated = await repository.updateNews(newsId, input);

  if (!updated) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  return formatNews(updated);
}

/** Penghapusan lunak oleh pengurus, atau penulis atas kabarnya yang menunggu. */
export async function deleteNews(
  { userId, role, newsId },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const news = await repository.findNewsById(newsId);

  if (!news) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  assertCanModify({ userId, role, news });

  await repository.softDeleteNews(newsId);

  return formatNews(news);
}

const STATUS_TRANSITIONS = Object.freeze({
  MENUNGGU: Object.freeze([NEWS_STATUS.TERBIT, NEWS_STATUS.DITOLAK]),
  TERBIT: Object.freeze([NEWS_STATUS.DITOLAK]),
  DITOLAK: Object.freeze([]),
});

/** Perubahan status publikasi hanya oleh pengurus sesuai alur yang sah. */
export async function updateNewsStatus(
  { userId, role, newsId, status },
  repository = newsRepository,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  if (!canManageNews(role)) {
    throw new AppError(
      'Hanya pengurus yang berwenang mengelola berita.',
      403,
    );
  }

  const news = await repository.findNewsById(newsId);

  if (!news) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  const currentStatus = news.status ?? NEWS_STATUS.TERBIT;

  if (currentStatus === status) {
    throw new AppError(
      `Status berita sudah ${NEWS_STATUS_LABEL[status] ?? status}.`,
      409,
    );
  }

  if (!(STATUS_TRANSITIONS[currentStatus] ?? []).includes(status)) {
    throw new AppError(
      'Perubahan status tidak diizinkan dari status saat ini.',
      409,
    );
  }

  const updated = await repository.updateNewsStatus(newsId, status);

  if (!updated) {
    throw new AppError('Berita tidak ditemukan.', 404);
  }

  return formatNews(updated);
}
