import '../entities/news_article.dart';
import '../repositories/news_repository.dart';

class SubmitNews {
  const SubmitNews(this._repository);

  final NewsRepository _repository;

  Future<NewsArticle> call({
    required String judul,
    required String konten,
    required String kategori,
    String? gambarUrl,
  }) {
    return _repository.createNews(
      judul: judul,
      konten: konten,
      kategori: kategori,
      gambarUrl: gambarUrl,
    );
  }
}
