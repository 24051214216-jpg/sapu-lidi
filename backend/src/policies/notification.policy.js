/** Notifikasi hanya dapat diakses pemiliknya. */
export function canAccessNotification({ userId, notificationUserId }) {
  return Boolean(userId) && userId === notificationUserId;
}
