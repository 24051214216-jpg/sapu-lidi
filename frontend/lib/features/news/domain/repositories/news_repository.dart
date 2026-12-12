import '../entities/news_article.dart';

/// Kontrak akses data berita.
abstract class NewsRepository {
  Future<List<NewsArticle>> getNews({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  });

  Future<NewsArticle> getNewsById(String id);

  Future<NewsArticle> createNews({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  });

  Future<NewsArticle> updateNews(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  });

  Future<NewsArticle> updateNewsStatus(String id, String status);

  Future<NewsArticle> deleteNews(String id);
}
