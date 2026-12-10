import nodemailer from 'nodemailer';
import { env } from '../config/env.config.js';

let transporter;

function getTransporter() {
  if (!env.email.user || !env.email.password || !env.email.from) {
    throw new Error(
      'Konfigurasi SMTP Brevo belum lengkap. Periksa SMTP_USER, SMTP_PASSWORD, dan EMAIL_FROM.',
    );
  }

  if (!transporter) {
    transporter = nodemailer.createTransport({
      host: env.email.host,
      port: env.email.port,
      secure: env.email.secure,
      auth: {
        user: env.email.user,
        pass: env.email.password,
      },
      requireTLS: !env.email.secure,
      connectionTimeout: 15000,
      greetingTimeout: 15000,
      socketTimeout: 20000,
    });
  }

  return transporter;
}

export async function sendEmailOtp(email, otp, purpose) {
  const purposeText = {
    REGISTRATION: 'verifikasi pendaftaran akun',
    LOGIN: 'verifikasi login',
    RESET_PASSWORD: 'pengaturan ulang kata sandi',
  }[purpose] || 'verifikasi akun';

  const subject = `Kode OTP SapuLidi - ${purposeText}`;
  const html = `<!doctype html>
<html lang="id">
  <body style="font-family:Arial,sans-serif;color:#17211b">
    <div style="max-width:520px;margin:auto;padding:24px;border:1px solid #e5e7eb;border-radius:14px">
      <h2 style="color:#006130">Verifikasi SapuLidi</h2>
      <p>Gunakan kode OTP berikut untuk ${purposeText} akun Anda:</p>
      <div style="font-size:32px;font-weight:700;letter-spacing:8px;color:#006130;padding:16px 0">${otp}</div>
      <p>Kode berlaku selama ${env.otp.expiresMinutes} menit. Jangan bagikan kode ini kepada siapa pun.</p>
      <p style="color:#667085;font-size:12px">Jika Anda tidak meminta kode ini, abaikan email ini.</p>
    </div>
  </body>
</html>`;

  return getTransporter().sendMail({
    from: {
      name: env.email.fromName,
      address: env.email.from,
    },
    to: email,
    subject,
    html,
    text: `Kode OTP SapuLidi: ${otp}. Berlaku ${env.otp.expiresMinutes} menit. Jangan bagikan kode ini.`,
  });
}
