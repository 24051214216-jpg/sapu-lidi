/** Hanya Ketua RT yang berwenang mengubah status aspirasi. */
export function canManageAspirationStatus(role) {
  return role === 'KETUA_RT';
}

/** Pengirim hanya dapat mengubah/menghapus usulannya pada status DIAJUKAN. */
export function canModifyOwnAspiration({ userId, role, aspiration }) {
  if (role === 'KETUA_RT') return true;
  return (
    aspiration.userId === userId && aspiration.status === 'DIAJUKAN'
  );
}
