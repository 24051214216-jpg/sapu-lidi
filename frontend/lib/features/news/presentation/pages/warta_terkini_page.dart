import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/external_news_remote_datasource.dart';
import '../../data/repositories/external_news_repository_impl.dart';
import '../../domain/entities/external_news_article.dart';
import '../../domain/repositories/external_news_repository.dart';
import '../../domain/usecases/get_external_news.dart';

/// Warta harian dari kanal RSS resmi media, terpisah dari berita RT.
class WartaTerkiniPage extends StatefulWidget {
  const WartaTerkiniPage({super.key, this.repository});

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final ExternalNewsRepository? repository;

  @override
  State<WartaTerkiniPage> createState() => _WartaTerkiniPageState();
}

class _WartaTerkiniPageState extends State<WartaTerkiniPage> {
  static const Color green = Color(0xFF107C41);
  static const Color darkGreen = Color(0xFF084C27);
  static const Color mint = Color(0xFFE8FFF0);
  static const Color background = Color(0xFFF4FBF6);
  static const Color border = Color(0xFFBDEFD2);
  static const Color textDark = Color(0xFF17251C);
  static const Color muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);

  /// Layar warga hanya memuat lima warta teratas agar ringan. Berita
  /// lainnya dibaca langsung di situs resmi masing-masing media.
  static const int _topCount = 5;

  late final GetExternalNews _getExternalNews;

  ExternalNewsFeed? _feed;
  List<ExternalNewsSource> _sources = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    final repository = widget.repository ??
        ExternalNewsRepositoryImpl(
          ExternalNewsRemoteDataSource(DioClient.create()),
        );
    _getExternalNews = GetExternalNews(repository);

    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (!mounted) return;

    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final feed = await _getExternalNews(limit: _topCount);

      if (!mounted) return;

      setState(() {
        _feed = feed;
        _sources = feed.sources;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final data = error.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;

      if (statusCode == 401) {
        return 'Sesi kamu sudah berakhir. Silakan login kembali.';
      }

      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Tidak dapat terhubung ke server SapuLidi. '
            'Periksa jaringan lalu coba lagi.';
      }
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();

    if (message.isNotEmpty && message != 'Exception') {
      return message;
    }

    return 'Warta terkini belum dapat dimuat. Silakan coba lagi.';
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
          backgroundColor: darkGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
  }

  Future<void> _openArticle(ExternalNewsArticle article) {
    return _openExternalUrl(article.tautan);
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);

    if (uri == null || !uri.hasScheme) {
      _showToast('Tautan berita tidak valid.');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showToast('Tautan berita tidak dapat dibuka.');
      }
    } catch (_) {
      if (mounted) {
        _showToast('Tautan berita tidak dapat dibuka.');
      }
    }
  }

  String _relativeDate(DateTime? date) {
    if (date == null) return 'Waktu terbit tidak tersedia';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    final now = DateTime.now();
    final local = date.toLocal();
    final diff = now.difference(local);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';

    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  String _cacheLabel() {
    final feed = _feed;
    if (feed == null || feed.diperbaruiPada == null) {
      return 'Diperbarui otomatis dari kanal RSS media';
    }

    return 'Diperbarui ${_relativeDate(feed.diperbaruiPada)}';
  }

  @override
  Widget build(BuildContext context) {
    final articles = _feed?.articles ?? const <ExternalNewsArticle>[];

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                color: darkGreen,
                onRefresh: () => _load(showSpinner: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(17, 16, 17, 26),
                  children: [
                    _buildTopHeading(),
                    const SizedBox(height: 12),
                    _buildCacheNote(),
                    const SizedBox(height: 13),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 60),
                        child: Center(
                          child: CircularProgressIndicator(color: darkGreen),
                        ),
                      )
                    else if (_error != null)
                      _messageCard(
                        icon: Icons.cloud_off_rounded,
                        iconColor: _red,
                        title: 'Warta terkini belum dapat dimuat',
                        message: _error!,
                        showRetry: true,
                      )
                    else if (articles.isEmpty)
                      _messageCard(
                        icon: Icons.public_off_rounded,
                        iconColor: green,
                        title: 'Belum ada warta',
                        message:
                            'Server belum memiliki berita dari kanal RSS media. '
                            'Coba tarik ke bawah untuk memuat ulang.',
                      )
                    else
                      ...articles.map(
                        (article) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildArticleCard(article),
                        ),
                      ),
                    const SizedBox(height: 2),
                    _buildMoreNews(),
                    const SizedBox(height: 12),
                    _buildAttribution(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0x40BDEFD2))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: mint,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: border),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: textDark,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: mint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: const Icon(
              Icons.public_rounded,
              size: 20,
              color: green,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SAPULIDI RT 05',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: green,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Warta Terkini',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: textDark,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : () => _load(showSpinner: false),
            icon: const Icon(Icons.refresh_rounded),
            color: darkGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeading() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_topCount Warta Teratas',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Berita terbaru dari kanal RSS media resmi.',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Pintu keluar ke situs resmi tiap media untuk berita di luar lima
  /// teratas, dibuka di browser/peramban eksternal perangkat.
  Widget _buildMoreNews() {
    final sources = _sources;

    if (sources.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
            child: Row(
              children: [
                const Icon(Icons.public_rounded, size: 17, color: green),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Berita lainnya di situs media',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Baca lebih banyak berita langsung di situs resmi '
                        'masing-masing media.',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          height: 1.4,
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < sources.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: Color(0xFFE5F5EB)),
            InkWell(
              onTap: () => _openExternalUrl(sources[i].situs),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: mint,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: border),
                      ),
                      child: const Icon(
                        Icons.language_rounded,
                        size: 17,
                        color: green,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sources[i].nama,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: textDark,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            Uri.tryParse(sources[i].situs)?.host ??
                                sources[i].situs,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 15,
                      color: green,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCacheNote() {
    final feed = _feed;
    final stale = feed != null && !feed.segar;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: stale ? const Color(0xFFFFF6E5) : Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: stale ? const Color(0xFFF3D9A4) : border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            stale ? Icons.cloud_off_rounded : Icons.sync_rounded,
            size: 15,
            color: stale ? const Color(0xFF9A6B00) : green,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              stale
                  ? 'Sebagian sumber belum dapat dihubungi. '
                      'Menampilkan berita tersimpan.'
                  : _cacheLabel(),
              style: GoogleFonts.inter(
                fontSize: 9.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: stale ? const Color(0xFF7A5500) : muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleImage(ExternalNewsArticle article) {
    final url = article.gambarUrl?.trim();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: (url == null || url.isEmpty)
          ? _buildImagePlaceholder(article)
          : Image.network(
              url,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : _buildImagePlaceholder(article),
              errorBuilder: (_, __, ___) => _buildImagePlaceholder(article),
            ),
    );
  }

  Widget _buildImagePlaceholder(ExternalNewsArticle article) {
    return Container(
      height: 150,
      width: double.infinity,
      color: mint,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.public_rounded, size: 30, color: green),
            const SizedBox(height: 6),
            Text(
              article.sumber.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: green,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleCard(ExternalNewsArticle article) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: () => _openArticle(article),
        borderRadius: BorderRadius.circular(17),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildArticleImage(article),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: mint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            article.sumber.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: green,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _relativeDate(article.terbitPada),
                            textAlign: TextAlign.right,
                            style: GoogleFonts.inter(
                              fontSize: 8.5,
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      article.judul,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                        color: textDark,
                      ),
                    ),
                    if (article.ringkasan != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        article.ringkasan!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          height: 1.5,
                          color: muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          'Baca di ${article.sumber}',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: green,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 13,
                          color: green,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _messageCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    bool showRetry = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: iconColor),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              height: 1.5,
              color: muted,
            ),
          ),
          if (showRetry) ...[
            const SizedBox(height: 13),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba lagi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: green,
                side: const BorderSide(color: green),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttribution() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 16, color: muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Warta ini dikumpulkan otomatis dari kanal RSS resmi Antara News, '
              'CNN Indonesia, dan Tempo. Hak cipta berita milik masing-masing '
              'penerbit. Ketuk kartu untuk membaca artikel lengkap di situs asli.',
              style: GoogleFonts.inter(
                fontSize: 9,
                height: 1.55,
                color: muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
