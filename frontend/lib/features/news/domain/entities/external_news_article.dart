/// Satu warta dari kanal RSS media eksternal.
class ExternalNewsArticle {
  const ExternalNewsArticle({
    required this.id,
    required this.sumber,
    required this.sumberUrl,
    required this.judul,
    required this.tautan,
    this.ringkasan,
    this.gambarUrl,
    this.kategori,
    this.terbitPada,
  });

  final String id;
  final String sumber;
  final String sumberUrl;
  final String judul;
  final String tautan;
  final String? ringkasan;
  final String? gambarUrl;
  final String? kategori;
  final DateTime? terbitPada;
}

/// Kanal RSS yang tersedia beserta situs penerbitnya.
class ExternalNewsSource {
  const ExternalNewsSource({
    required this.nama,
    required this.situs,
  });

  final String nama;
  final String situs;
}

/// Hasil satu permintaan warta terkini beserta status cache server.
class ExternalNewsFeed {
  const ExternalNewsFeed({
    required this.articles,
    required this.sources,
    this.diperbaruiPada,
    this.segar = true,
  });

  final List<ExternalNewsArticle> articles;
  final List<ExternalNewsSource> sources;
  final DateTime? diperbaruiPada;
  final bool segar;
}
