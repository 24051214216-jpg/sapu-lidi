import '../entities/external_news_article.dart';

/// Kontrak akses warta terkini dari kanal RSS media.
abstract class ExternalNewsRepository {
  Future<ExternalNewsFeed> getExternalNews({
    String? sumber,
    String? q,
    int? limit,
  });
}
