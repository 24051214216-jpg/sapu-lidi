// Batas foto selfie absensi.
export const MAX_PHOTO_BYTES = 5 * 1024 * 1024;

export const ALLOWED_PHOTO_MIME_TYPES = Object.freeze([
  'image/jpeg',
  'image/webp',
]);

export const PHOTO_EXTENSIONS = Object.freeze({
  'image/jpeg': 'jpg',
  'image/webp': 'webp',
});

// Radius geofence absensi dalam meter.
export const ATTENDANCE_RADIUS_METERS = 100;
