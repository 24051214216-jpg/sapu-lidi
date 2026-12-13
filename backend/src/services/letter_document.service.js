import PDFDocument from 'pdfkit';
import QRCode from 'qrcode';

import { LETTER_STATUS_LABEL } from '../constants/letter.js';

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

function alamatDari(row) {
  const parts = [];
  if (row.blokRumah) parts.push(`Blok ${row.blokRumah}`);
  if (row.noRumah) parts.push(`No. ${row.noRumah}`);
  return parts.length > 0 ? parts.join(' ') : '-';
}

function collectPdf(doc) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    doc.on('data', (chunk) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);
  });
}

/**
 * PDF surat resmi yang diterbitkan setelah Ketua RT menyetujui
 * pengajuan. Berisi QR Code berisi token verifikasi surat.
 */
export async function buildOfficialLetterPdf({ letter, namaKetuaRt }) {
  const qrPng = await QRCode.toBuffer(String(letter.qrToken), {
    type: 'png',
    margin: 1,
    width: 320,
  });

  const doc = new PDFDocument({ margin: 56 });
  const done = collectPdf(doc);

  doc
    .font('Helvetica-Bold')
    .fontSize(13)
    .text('RUKUN TETANGGA / RUKUN WARGA', { align: 'center' });
  doc
    .font('Helvetica-Bold')
    .fontSize(16)
    .text(String(letter.jenisSurat).toUpperCase(), { align: 'center' });
  doc
    .font('Helvetica')
    .fontSize(10)
    .text(`Kode pengajuan: ${letter.kodePengajuan ?? '-'}`, {
      align: 'center',
    });
  doc.moveDown(0.6);
  doc
    .strokeColor('#107C41')
    .lineWidth(2)
    .moveTo(56, doc.y)
    .lineTo(539, doc.y)
    .stroke();
  doc.moveDown(1.2);

  doc.font('Helvetica').fontSize(11);
  doc.text(
    `Yang bertanda tangan di bawah ini menerangkan bahwa warga berikut:\n\n` +
      `Nama pemohon : ${letter.namaPemohon ?? '-'}\n` +
      `Alamat : ${alamatDari(letter)}\n` +
      `Nomor HP : ${letter.noHpPemohon ?? '-'}\n\n` +
      `benar merupakan warga lingkungan RT/RW SapuLidi. Surat ini diterbitkan ` +
      `sehubungan dengan keperluan: ${letter.keperluan ?? '-'}.\n\n` +
      `Demikian surat keterangan ini dibuat untuk dapat dipergunakan sebagaimana mestinya.`,
    { align: 'justify', lineGap: 4 },
  );
  doc.moveDown(1.6);

  doc.text(
    `Diterbitkan pada ${formatTanggal(letter.updatedAt ?? letter.createdAt)}.`,
  );
  doc.moveDown(2.2);

  doc.text('Ketua RT,', { align: 'right' });
  doc.moveDown(3);
  doc
    .font('Helvetica-Bold')
    .text(namaKetuaRt ?? 'Ketua RT', { align: 'right' });

  doc.moveDown(1.4);
  doc.image(qrPng, doc.page.width - 56 - 110, doc.y, { width: 110 });
  doc
    .font('Helvetica')
    .fontSize(8)
    .fillColor('#666666')
    .text('Pindai QR untuk verifikasi surat.', {
      width: 110,
      align: 'center',
    });

  doc.end();
  return done;
}

/**
 * PDF bukti pengajuan yang dapat diunduh warga untuk status apa pun.
 */
export async function buildReceiptPdf({ letter }) {
  const doc = new PDFDocument({ margin: 56 });
  const done = collectPdf(doc);

  doc
    .font('Helvetica-Bold')
    .fontSize(16)
    .text('Bukti Pengajuan E-Surat', { align: 'center' });
  doc
    .font('Helvetica')
    .fontSize(10)
    .text('Aplikasi SapuLidi SuperApp RT/RW', { align: 'center' });
  doc.moveDown(0.6);
  doc
    .strokeColor('#107C41')
    .lineWidth(2)
    .moveTo(56, doc.y)
    .lineTo(539, doc.y)
    .stroke();
  doc.moveDown(1.2);

  doc.font('Helvetica').fontSize(11);
  doc.text(`Kode pengajuan : ${letter.kodePengajuan ?? '-'}`);
  doc.text(`Jenis surat : ${letter.jenisSurat ?? '-'}`);
  doc.text(`Nama pemohon : ${letter.namaPemohon ?? '-'}`);
  doc.text(`Alamat : ${alamatDari(letter)}`);
  doc.text(`Nomor HP : ${letter.noHpPemohon ?? '-'}`);
  doc.text(`Keperluan : ${letter.keperluan ?? '-'}`);
  doc.text(
    `Status : ${LETTER_STATUS_LABEL[letter.status] ?? letter.status ?? '-'}`,
  );
  doc.text(`Tanggal pengajuan : ${formatTanggal(letter.createdAt)}`);
  doc.text(`Terakhir diperbarui : ${formatTanggal(letter.updatedAt)}`);
  doc.moveDown(1.2);
  doc
    .fontSize(10)
    .fillColor('#666666')
    .text(
      'Bukti pengajuan ini bukan surat resmi. Surat resmi diterbitkan ' +
        'dalam bentuk PDF setelah pengajuan disetujui Ketua RT.',
    );

  doc.end();
  return done;
}
