import '../datasources/news_remote_datasource.dart';
import '../../domain/entities/news_article.dart';
import '../../domain/repositories/news_repository.dart';

class NewsRepositoryImpl implements NewsRepository {
  NewsRepositoryImpl(this._remoteDataSource);

  final NewsRemoteDataSource _remoteDataSource;

  @override
  Future<List<NewsArticle>> getNews({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  }) {
    return _remoteDataSource.getNews(
      kategori: kategori,
      cakupan: cakupan,
      q: q,
      status: status,
      limit: limit,
    );
  }

  @override
  Future<NewsArticle> getNewsById(String id) {
    return _remoteDataSource.getNewsById(id);
  }

  @override
  Future<NewsArticle> createNews({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  }) {
    return _remoteDataSource.createNews(
      judul: judul,
      konten: konten,
      kategori: kategori,
      gambarUrl: gambarUrl,
    );
  }

  @override
  Future<NewsArticle> updateNews(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  }) {
    return _remoteDataSource.updateNews(
      id,
      judul: judul,
      konten: konten,
      kategori: kategori,
      gambarUrl: gambarUrl,
    );
  }

  @override
  Future<NewsArticle> updateNewsStatus(String id, String status) {
    return _remoteDataSource.updateNewsStatus(id, status);
  }

  @override
  Future<NewsArticle> deleteNews(String id) {
    return _remoteDataSource.deleteNews(id);
  }
}
