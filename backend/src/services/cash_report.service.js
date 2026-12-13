import PDFDocument from 'pdfkit';

import { ROLE_LABEL } from '../constants/finance.js';
import * as financeRepository from '../repositories/finance.repository.js';
import { formatPeriode } from './finance.service.js';

function formatRupiah(value) {
  return new Intl.NumberFormat('id-ID', {
    style: 'currency',
    currency: 'IDR',
    maximumFractionDigits: 0,
  }).format(Number(value ?? 0));
}

function formatTanggal(value) {
  if (!value) return '-';

  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return '-';

  return date.toLocaleDateString('id-ID', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  });
}

/**
 * Kontak pengurus keuangan (Ketua RT / Koordinator) dari data pengguna,
 * untuk kartu bantuan halaman Keuangan.
 */
export async function getFinanceContacts(repository = financeRepository) {
  const rows = await repository.findContactsByRoles([
    'KETUA_RT',
    'KOORDINATOR',
  ]);

  return {
    contacts: rows.map((row) => ({
      id: row.id,
      nama: row.nama,
      noHp: row.noHp,
      role: row.role,
      roleLabel: ROLE_LABEL[row.role] ?? row.role,
      blokRumah: row.blokRumah ?? null,
      noRumah: row.noRumah ?? null,
    })),
  };
}

/**
 * Membuat PDF laporan kas dari data server (buku kas + ringkasan).
 * Mengembalikan Buffer yang siap dikirim sebagai application/pdf.
 */
export async function generateCashReportPdf(
  repository = financeRepository,
  now = new Date(),
) {
  const [cash, entries] = await Promise.all([
    repository.getCashSummary(),
    repository.findCashEntries(200),
  ]);

  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ margin: 48 });
    const chunks = [];

    doc.on('data', (chunk) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    doc
      .font('Helvetica-Bold')
      .fontSize(16)
      .text('Laporan Kas RT/RW SapuLidi', { align: 'center' });
    doc
      .font('Helvetica')
      .fontSize(10)
      .text(`Dibuat pada ${formatTanggal(now)}`, { align: 'center' });
    doc.moveDown(1.2);

    doc.font('Helvetica-Bold').fontSize(12).text('Ringkasan Kas');
    doc.font('Helvetica').fontSize(11);
    doc.text(`Total pemasukan : ${formatRupiah(cash.totalMasuk)}`);
    doc.text(`Total pengeluaran : ${formatRupiah(cash.totalKeluar)}`);
    doc.text(`Saldo akhir : ${formatRupiah(cash.saldo)}`);
    doc.moveDown(1.2);

    doc.font('Helvetica-Bold').fontSize(12).text('Mutasi Buku Kas');
    doc.moveDown(0.4);
    doc
      .font('Helvetica-Bold')
      .fontSize(10)
      .text('Tanggal | Keterangan | Tipe | Jumlah');
    doc.font('Helvetica').fontSize(10);

    if (entries.length === 0) {
      doc.text('Belum ada mutasi kas yang tercatat.');
    } else {
      for (const entry of entries) {
        const tipe =
          entry.tipe === 'KELUAR' ? 'Keluar' : 'Masuk';
        doc.text(
          `${formatTanggal(entry.tanggal)} | ${entry.keterangan} | ${tipe} | ${formatRupiah(entry.jumlah)}`,
        );
      }
    }

    doc.moveDown(1.2);
    doc
      .fontSize(9)
      .fillColor('#666666')
      .text(
        `Dokumen dibuat otomatis oleh aplikasi SapuLidi pada ${now.toISOString()}. ` +
          `Periode kas dihitung dari seluruh mutasi yang belum dihapus.`,
      );

    doc.end();
  });
}

export { formatPeriode };
