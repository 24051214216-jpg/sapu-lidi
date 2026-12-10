import { sendEmailOtp as deliverEmailOtp } from '../providers/email_otp.provider.js';

export async function sendEmailOtp(email, otp, purpose) {
  return deliverEmailOtp(email, otp, purpose);
}
