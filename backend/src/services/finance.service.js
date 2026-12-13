import { env } from '../config/env.config.js';
import { AppError } from '../utils/app_error.js';
import * as financeRepository from '../repositories/finance.repository.js';

const MONTH_NAMES = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

export const INVOICE_STATUS = Object.freeze({
  BELUM_BAYAR: 'BELUM_BAYAR',
  MENUNGGU_VERIFIKASI: 'MENUNGGU_VERIFIKASI',
  LUNAS: 'LUNAS',
});

const INVOICE_STATUS_LABEL = Object.freeze({
  BELUM_BAYAR: 'Belum dibayar',
  MENUNGGU_VERIFIKASI: 'Menunggu verifikasi',
  LUNAS: 'Lunas',
});

const PAYMENT_STATUS_LABEL = Object.freeze({
  PENDING: 'Menunggu verifikasi',
  DITERIMA: 'Diterima',
  DITOLAK: 'Ditolak',
});

/** Mengubah pasangan bulan/tahun menjadi label periode yang mudah dibaca. */
export function formatPeriode(bulan, tahun) {
  const month = Number(bulan);
  const year = Number(tahun);

  if (!Number.isInteger(month) || month < 1 || month > 12) {
    return String(tahun ?? '');
  }

  return `${MONTH_NAMES[month - 1]} ${year}`;
}

function formatInvoice(row) {
  return {
    id: row.id,
    bulan: Number(row.bulan),
    tahun: Number(row.tahun),
    periode: formatPeriode(row.bulan, row.tahun),
    totalTagihan: Number(row.totalTagihan ?? 0),
    status: row.status,
    statusLabel: INVOICE_STATUS_LABEL[row.status] ?? row.status,
  };
}

function formatPayment(row) {
  return {
    id: row.id,
    invoiceId: row.invoiceId,
    periode: formatPeriode(row.bulan, row.tahun),
    jumlah: Number(row.jumlah ?? 0),
    status: row.status,
    statusLabel: PAYMENT_STATUS_LABEL[row.status] ?? row.status,
    createdAt: row.createdAt,
  };
}

/** Menormalisasi konfigurasi rekening Kas RT untuk respons API. */
export function formatCashAccount(config = env.cashAccount) {
  const bankName = String(config?.bankName ?? '').trim();
  const accountNumber = String(config?.accountNumber ?? '').trim();
  const accountName = String(config?.accountName ?? '').trim();
  const available = Boolean(bankName && accountNumber && accountName);

  return {
    bankName: available ? bankName : null,
    accountNumber: available ? accountNumber : null,
    accountName: available ? accountName : null,
    isDemo:
      available &&
      (config?.isDemo === true || accountName.includes('(Demo)')),
    available,
  };
}

/**
 * Ringkasan keuangan untuk satu warga.
 *
 * repository dapat diganti saat pengujian unit tanpa database.
 */
export async function getFinanceSummary(
  userId,
  repository = financeRepository,
  accountConfig = env.cashAccount,
) {
  if (!userId) {
    throw new AppError('Pengguna tidak valid.', 401);
  }

  const [cash, invoiceRows, paymentRows] = await Promise.all([
    repository.getCashSummary(),
    repository.findInvoicesByUser(userId),
    repository.findPaymentsByUser(userId),
  ]);

  const tagihan = invoiceRows.map(formatInvoice);
  const pembayaran = paymentRows.map(formatPayment);

  const tagihanAktif = tagihan.find(
    (item) => item.status !== INVOICE_STATUS.LUNAS,
  ) ?? null;

  return {
    kas: {
      saldo: cash.saldo,
      totalMasuk: cash.totalMasuk,
      totalKeluar: cash.totalKeluar,
    },
    tagihanAktif,
    tagihan,
    pembayaran,
    rekeningKas: formatCashAccount(accountConfig),
  };
}
