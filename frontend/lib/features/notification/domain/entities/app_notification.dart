/// Satu notifikasi milik pengguna dari `GET /notifications`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.judul,
    required this.pesan,
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String judul;
  final String pesan;
  final bool isRead;
  final DateTime? createdAt;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      judul: judul,
      pesan: pesan,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
