import test from 'node:test';
import assert from 'node:assert/strict';

import {
  loginSchema,
  otpRequestSchema,
  otpVerifySchema,
  registerSchema,
  updateProfileNameSchema,
} from '../../../src/validators/auth.validator.js';

const validRegistration = {
  nama: 'Warga SapuLidi',
  noHp: '+6281234567890',
  email: 'WARGA@Example.COM',
  blokRumah: 'A',
  noRumah: '01',
  password: 'password123',
};

test('registrasi menerima email valid dan menormalisasi huruf kecil', () => {
  const result = registerSchema.safeParse(validRegistration);
  assert.equal(result.success, true);
  assert.equal(result.data.email, 'warga@example.com');
});

test('registrasi menolak email tidak valid', () => {
  const result = registerSchema.safeParse({
    ...validRegistration,
    email: 'bukan-email',
  });
  assert.equal(result.success, false);
});

test('login hanya memerlukan nomor HP dan password', () => {
  const result = loginSchema.safeParse({
    noHp: '+6281234567890',
    password: 'password123',
  });
  assert.equal(result.success, true);
});

test('permintaan OTP registrasi menerima nomor HP dan purpose REGISTRATION', () => {
  assert.equal(otpRequestSchema.safeParse({
    noHp: '+6281234567890',
    purpose: 'REGISTRATION',
  }).success, true);
});

test('permintaan OTP reset password tetap diterima', () => {
  assert.equal(otpRequestSchema.safeParse({
    noHp: '+6281234567890',
    purpose: 'RESET_PASSWORD',
  }).success, true);
});

test('permintaan OTP login dengan challengeId tidak lagi diterima', () => {
  assert.equal(otpRequestSchema.safeParse({
    challengeId: '4c686522-04a1-4063-9bbd-003f64ba6fc1',
  }).success, false);
});

test('verifikasi OTP registrasi menerima OTP enam digit', () => {
  assert.equal(otpVerifySchema.safeParse({
    noHp: '+6281234567890',
    purpose: 'REGISTRATION',
    otp: '123456',
  }).success, true);
});

test('verifikasi OTP reset password menerima OTP enam digit', () => {
  assert.equal(otpVerifySchema.safeParse({
    noHp: '+6281234567890',
    purpose: 'RESET_PASSWORD',
    otp: '123456',
  }).success, true);
});

test('verifikasi OTP login dengan challengeId tidak lagi diterima', () => {
  assert.equal(otpVerifySchema.safeParse({
    challengeId: '4c686522-04a1-4063-9bbd-003f64ba6fc1',
    otp: '123456',
  }).success, false);
});

test('updateProfileNameSchema memangkas dan memvalidasi nama', () => {
  const parsed = updateProfileNameSchema.safeParse({
    nama: '  Budi Santoso  ',
  });

  assert.equal(parsed.success, true);
  assert.equal(parsed.data.nama, 'Budi Santoso');
  assert.equal(
    updateProfileNameSchema.safeParse({ nama: 'Bu' }).success,
    false,
  );
  assert.equal(
    updateProfileNameSchema.safeParse({ nama: 'x'.repeat(101) }).success,
    false,
  );
});
