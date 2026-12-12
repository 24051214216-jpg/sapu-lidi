/// Satu berita dari `GET /news`.
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.authorId,
    required this.judul,
    required this.konten,
    required this.kategori,
    this.gambarUrl,
    required this.status,
    required this.statusLabel,
    this.isPublished = true,
    this.namaPenulis,
    this.blokRumah,
    this.noRumah,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String authorId;
  final String judul;
  final String konten;
  final String kategori;
  final String? gambarUrl;
  final String status;
  final String statusLabel;
  final bool isPublished;
  final String? namaPenulis;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isWaiting => status == 'MENUNGGU';

  bool get isRejected => status == 'DITOLAK';
}
