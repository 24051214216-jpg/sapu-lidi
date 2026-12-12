import '../entities/news_article.dart';
import '../repositories/news_repository.dart';

class GetNews {
  const GetNews(this._repository);

  final NewsRepository _repository;

  Future<List<NewsArticle>> call({
    String? kategori,
    String? cakupan,
    String? q,
    String? status,
    int? limit,
  }) {
    return _repository.getNews(
      kategori: kategori,
      cakupan: cakupan,
      q: q,
      status: status,
      limit: limit,
    );
  }
}
