import '../datasources/external_news_remote_datasource.dart';
import '../../domain/entities/external_news_article.dart';
import '../../domain/repositories/external_news_repository.dart';

class ExternalNewsRepositoryImpl implements ExternalNewsRepository {
  ExternalNewsRepositoryImpl(this._remoteDataSource);

  final ExternalNewsRemoteDataSource _remoteDataSource;

  @override
  Future<ExternalNewsFeed> getExternalNews({
    String? sumber,
    String? q,
    int? limit,
  }) {
    return _remoteDataSource.getExternalNews(
      sumber: sumber,
      q: q,
      limit: limit,
    );
  }
}
