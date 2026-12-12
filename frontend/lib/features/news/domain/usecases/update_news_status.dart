import '../entities/news_article.dart';
import '../repositories/news_repository.dart';

class UpdateNewsStatus {
  const UpdateNewsStatus(this._repository);

  final NewsRepository _repository;

  Future<NewsArticle> call(String id, String status) {
    return _repository.updateNewsStatus(id, status);
  }
}
