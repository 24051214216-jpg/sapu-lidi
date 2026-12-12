import '../entities/news_article.dart';
import '../repositories/news_repository.dart';

class DeleteNews {
  const DeleteNews(this._repository);

  final NewsRepository _repository;

  Future<NewsArticle> call(String id) {
    return _repository.deleteNews(id);
  }
}
