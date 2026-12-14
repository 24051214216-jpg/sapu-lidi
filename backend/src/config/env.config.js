import 'dotenv/config';

const requiredVariables = [
  'DB_HOST',
  'DB_PORT',
  'DB_NAME',
  'DB_USER',
  'DB_PASSWORD',
  'JWT_SECRET',
  'OTP_RESET_SECRET',
  'OTP_HASH_SECRET',
];

for (const variable of requiredVariables) {
  if (!process.env[variable]?.trim()) {
    throw new Error(`Environment variable ${variable} belum diatur.`);
  }
}

for (const variable of [
  'JWT_SECRET',
  'OTP_RESET_SECRET',
  'OTP_HASH_SECRET',
]) {
  if (process.env[variable].length < 32) {
    throw new Error(`${variable} minimal harus 32 karakter.`);
  }
}

const port = Number(process.env.DB_PORT);

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('DB_PORT tidak valid.');
}

const nodeEnv = process.env.NODE_ENV?.trim() || 'development';
const configuredCashBankName = process.env.KAS_RT_BANK_NAME?.trim() || '';
const configuredCashAccountNumber =
  process.env.KAS_RT_ACCOUNT_NUMBER?.trim() || '';
const configuredCashAccountName = process.env.KAS_RT_ACCOUNT_NAME?.trim() || '';
const usesDemoCashAccount =
  nodeEnv !== 'production' &&
  (!configuredCashBankName ||
    !configuredCashAccountNumber ||
    !configuredCashAccountName);

export const env = Object.freeze({
  nodeEnv,
  port: Number(process.env.PORT) || 3000,
  host: process.env.HOST || '0.0.0.0',
  database: {
    host: process.env.DB_HOST,
    port,
    name: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    ssl: process.env.DB_SSL === 'true',
  },
  jwt: {
    secret: process.env.JWT_SECRET,
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
    resetSecret: process.env.OTP_RESET_SECRET,
  },
  email: {
    host: process.env.SMTP_HOST || 'smtp-relay.brevo.com',
    port: Number(process.env.SMTP_PORT) || 587,
    secure: process.env.SMTP_SECURE === 'true',
    user: process.env.SMTP_USER || '',
    password: process.env.SMTP_PASSWORD || '',
    from: process.env.EMAIL_FROM || '',
    fromName: process.env.EMAIL_FROM_NAME || 'SapuLidi',
  },
  otp: {
    hashSecret: process.env.OTP_HASH_SECRET,
    expiresMinutes: Number(process.env.OTP_EXPIRES_MINUTES) || 5,
    maxAttempts: Number(process.env.OTP_MAX_ATTEMPTS) || 5,
  },
  corsOrigins: (process.env.CORS_ORIGIN || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  cashAccount: {
    // Informasi rekening resmi Kas RT yang ditampilkan di halaman Keuangan.
    // Di luar production, nilai kosong memakai akun demo yang jelas berlabel
    // demo. Di production, ketiga variabel wajib diisi agar tidak tampil.
    bankName:
      configuredCashBankName ||
      (usesDemoCashAccount ? 'Bank Demo Nusantara' : ''),
    accountNumber:
      configuredCashAccountNumber || (usesDemoCashAccount ? '8000-0001' : ''),
    accountName:
      configuredCashAccountName ||
      (usesDemoCashAccount ? 'Kas RT 05 / RW 08 (Demo)' : ''),
    isDemo: usesDemoCashAccount,
  },
  attendance: {
    // Direktori privat foto selfie. Kosong berarti memakai default
    // <backend>/storage/attendance.
    uploadDir: process.env.ATTENDANCE_UPLOAD_DIR?.trim() || '',
  },
  externalNews: {
    // Penyegaran otomatis cache warta terkini dari kanal RSS media.
    // Dapat dimatikan saat pengujian atau saat server tanpa internet.
    autoRefresh: process.env.EXTERNAL_NEWS_AUTO_REFRESH !== 'false',
    refreshMinutes: Math.max(
      5,
      Number(process.env.EXTERNAL_NEWS_REFRESH_MINUTES) || 60,
    ),
  },
});