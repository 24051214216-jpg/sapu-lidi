import '../entities/news_article.dart';
import '../repositories/news_repository.dart';

class UpdateNews {
  const UpdateNews(this._repository);

  final NewsRepository _repository;

  Future<NewsArticle> call(
    String id, {
    String? judul,
    String? konten,
    String? kategori,
    String? gambarUrl,
  }) {
    return _repository.updateNews(
      id,
      judul: judul,
      konten: konten,
      kategori: kategori,
      gambarUrl: gambarUrl,
    );
  }
}
