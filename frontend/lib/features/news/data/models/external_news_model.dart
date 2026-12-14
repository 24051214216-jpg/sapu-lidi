import '../../domain/entities/external_news_article.dart';

/// Parsing JSON warta terkini dari `GET /news/external`.
class ExternalNewsModel {
  static ExternalNewsFeed feedFromJson(Map<String, dynamic> json) {
    final news = json['news'];
    final sources = json['sumberTersedia'];
    final cache = json['cache'];

    if (news is! List) {
      throw const FormatException('Daftar warta terkini tidak ditemukan.');
    }

    return ExternalNewsFeed(
      articles: news
          .whereType<Map>()
          .map(
            (item) => articleFromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false),
      sources: sources is List
          ? sources
              .whereType<Map>()
              .map(
                (item) => sourceFromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
          : const [],
      diperbaruiPada: _toDateTime(
        cache is Map ? cache['diperbaruiPada'] : null,
      ),
      segar: cache is Map ? cache['segar'] != false : true,
    );
  }

  static ExternalNewsArticle articleFromJson(Map<String, dynamic> json) {
    return ExternalNewsArticle(
      id: json['id']?.toString() ?? '',
      sumber: json['sumber']?.toString() ?? '',
      sumberUrl: json['sumberUrl']?.toString() ?? '',
      judul: json['judul']?.toString() ?? '',
      tautan: json['tautan']?.toString() ?? '',
      ringkasan: _toText(json['ringkasan']),
      gambarUrl: _toText(json['gambarUrl']),
      kategori: _toText(json['kategori']),
      terbitPada: _toDateTime(json['terbitPada']),
    );
  }

  static ExternalNewsSource sourceFromJson(Map<String, dynamic> json) {
    return ExternalNewsSource(
      nama: json['nama']?.toString() ?? '',
      situs: json['situs']?.toString() ?? '',
    );
  }

  static String? _toText(Object? value) {
    final text = value?.toString().trim();

    return text == null || text.isEmpty ? null : text;
  }

  static DateTime? _toDateTime(Object? value) {
    if (value == null) return null;

    return DateTime.tryParse(value.toString());
  }
}
