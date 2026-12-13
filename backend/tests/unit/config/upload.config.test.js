import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';

import {
  paymentStorageDir,
  resolvePaymentProofPath,
} from '../../../src/config/upload.config.js';

test('path bukti transfer sederhana berada di direktori payments', () => {
  const resolved = resolvePaymentProofPath('bukti-transfer-november.jpg');

  assert.equal(
    resolved,
    path.join(paymentStorageDir, 'bukti-transfer-november.jpg'),
  );
});

test('path bukti transfer boleh memakai subfolder demo', () => {
  const resolved = resolvePaymentProofPath('demo/bukti-transfer-november.jpg');

  assert.equal(
    resolved,
    path.join(paymentStorageDir, 'demo', 'bukti-transfer-november.jpg'),
  );
});

test('pemisah backslash dinormalisasi', () => {
  const resolved = resolvePaymentProofPath('demo\\bukti-transfer-november.jpg');

  assert.equal(
    resolved,
    path.join(paymentStorageDir, 'demo', 'bukti-transfer-november.jpg'),
  );
});

test('path traversal dan path absolut ditolak', () => {
  assert.equal(resolvePaymentProofPath(''), null);
  assert.equal(resolvePaymentProofPath('   '), null);
  assert.equal(resolvePaymentProofPath('../rahasia.jpg'), null);
  assert.equal(resolvePaymentProofPath('demo/../../rahasia.jpg'), null);
  assert.equal(resolvePaymentProofPath('..\\rahasia.jpg'), null);
  assert.equal(resolvePaymentProofPath('/etc/passwd'), null);
  assert.equal(resolvePaymentProofPath('C:\\Windows\\win.ini'), null);
  assert.equal(resolvePaymentProofPath('demo/\0.jpg'), null);
});
