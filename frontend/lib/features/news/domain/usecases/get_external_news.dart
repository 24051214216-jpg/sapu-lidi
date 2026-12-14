import '../entities/external_news_article.dart';
import '../repositories/external_news_repository.dart';

class GetExternalNews {
  const GetExternalNews(this._repository);

  final ExternalNewsRepository _repository;

  Future<ExternalNewsFeed> call({
    String? sumber,
    String? q,
    int? limit,
  }) {
    return _repository.getExternalNews(
      sumber: sumber,
      q: q,
      limit: limit,
    );
  }
}
