import 'package:sapu_lidi/features/news/domain/entities/news_article.dart';

/// Model JSON berita dari API.
class NewsArticleModel {
  static NewsArticle fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      judul: json['judul']?.toString() ?? '',
      konten: json['konten']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      gambarUrl: json['gambarUrl']?.toString(),
      status: json['status']?.toString() ?? 'TERBIT',
      statusLabel: json['statusLabel']?.toString() ?? '',
      isPublished: json['isPublished'] == true,
      namaPenulis: json['namaPenulis']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
