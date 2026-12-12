/** Peran yang dapat melihat seluruh absensi dan foto selfie. */
const VIEW_ALL_ROLES = Object.freeze([
  'KETUA_RT',
  'KOORDINATOR',
  'PETUGAS_KEAMANAN',
]);

/** Hanya warga yang boleh mencatat absensi untuk dirinya sendiri. */
export function canCreateAttendance(role) {
  return role === 'WARGA';
}

export function canViewAllAttendances(role) {
  return VIEW_ALL_ROLES.includes(role);
}

/** Foto hanya dapat dibuka pemilik absensi atau peran yang memantau semua. */
export function canViewAttendancePhoto({ userId, role, attendanceUserId }) {
  return userId === attendanceUserId || canViewAllAttendances(role);
}
