import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/news_remote_datasource.dart';
import '../../data/repositories/news_repository_impl.dart';
import '../../domain/entities/news_article.dart';
import '../../domain/repositories/news_repository.dart';
import '../../domain/usecases/delete_news.dart';
import '../../domain/usecases/get_news.dart';
import '../../domain/usecases/get_news_detail.dart';
import '../../domain/usecases/submit_news.dart';
import '../../domain/usecases/update_news.dart';
import '../../domain/usecases/update_news_status.dart';
import '../../../notification/presentation/pages/notification_list_page.dart';
import 'warta_terkini_page.dart';

class BeritaPage extends StatefulWidget {
  const BeritaPage({
    super.key,
    this.onOpenProfile,
    this.repository,
    this.user = const {},
    this.initialNewsId,
  });

  /// Dipanggil saat avatar header diketuk (mis. menuju tab Profil).
  final VoidCallback? onOpenProfile;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final NewsRepository? repository;

  final Map<String, dynamic> user;

  /// Bila diisi, detail berita ini dibuka setelah daftar termuat.
  final String? initialNewsId;

  @override
  State<BeritaPage> createState() => _BeritaPageState();
}

class _BeritaPageState extends State<BeritaPage> {
  static const Color green = Color(0xFF107C41);
  static const Color darkGreen = Color(0xFF084C27);
  static const Color mint = Color(0xFFE8FFF0);
  static const Color background = Color(0xFFF4FBF6);
  static const Color border = Color(0xFFBDEFD2);
  static const Color textDark = Color(0xFF17251C);
  static const Color muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);

  static const List<(String?, String)> _categories = [
    (null, 'Semua'),
    ('Pengumuman', 'Pengumuman RT'),
    ('Kerja Bakti', 'Kerja Bakti'),
    ('Keamanan', 'Keamanan'),
    ('Lingkungan', 'Lingkungan'),
  ];

  static const List<String> _formCategories = [
    'Kabar Duka',
    'Syukuran & Hajatan',
    'Barang Hilang / Ditemukan',
    'Kabar Umum',
    'Pengumuman',
    'Keamanan',
    'Lingkungan',
    'Kerja Bakti',
  ];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final TextEditingController _imageController = TextEditingController();

  Timer? _searchDebounce;

  late final NewsRepository _repository;
  late final GetNews _getNews;
  late final GetNewsDetail _getNewsDetail;
  late final SubmitNews _submitNews;
  late final UpdateNews _updateNews;
  late final UpdateNewsStatus _updateNewsStatus;
  late final DeleteNews _deleteNews;

  List<NewsArticle> _articles = const [];
  bool _loading = true;
  String? _error;
  bool _submittingForm = false;
  bool _initialOpened = false;

  String? _selectedCategory;
  String _selectedScope = 'internal';
  String? _selectedStatus;
  String _selectedFormCategory = 'Kabar Umum';

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  String get _userId => widget.user['id']?.toString() ?? '';

  bool get _isManager => _role == 'KETUA_RT' || _role == 'KOORDINATOR';

  bool get _isSearching => _searchController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        NewsRepositoryImpl(NewsRemoteDataSource(DioClient.create()));
    _getNews = GetNews(_repository);
    _getNewsDetail = GetNewsDetail(_repository);
    _submitNews = SubmitNews(_repository);
    _updateNews = UpdateNews(_repository);
    _updateNewsStatus = UpdateNewsStatus(_repository);
    _deleteNews = DeleteNews(_repository);

    _searchController.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final articles = await _getNews(
        kategori: _selectedCategory,
        cakupan: _selectedScope,
        q: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        status: _isManager ? _selectedStatus : null,
        limit: 50,
      );

      if (!mounted) return;

      setState(() {
        _articles = articles;
        _loading = false;
      });

      await _openInitialArticle();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  Future<void> _openInitialArticle() async {
    final initialId = widget.initialNewsId;
    if (initialId == null || _initialOpened || !mounted) return;
    _initialOpened = true;

    NewsArticle? target;
    for (final article in _articles) {
      if (article.id == initialId) {
        target = article;
        break;
      }
    }

    if (target == null) {
      try {
        target = await _getNewsDetail(initialId);
      } catch (_) {
        return;
      }
    }

    if (!mounted) return;
    _openDetail(target);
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

    return 'Berita belum dapat dimuat. Silakan coba lagi.';
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.inter(fontSize: 12),
          ),
          backgroundColor: darkGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
  }

  String _relativeDate(DateTime? date) {
    if (date == null) return '-';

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
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final diff = today.difference(day).inDays;

    if (diff <= 0) {
      final hours = now.difference(local).inHours;
      if (hours <= 0) return 'Baru saja';
      if (hours < 24) return '$hours jam lalu';
      return 'Hari ini';
    }
    if (diff == 1) return 'Kemarin';

    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  String _categoryLabel(String kategori) {
    if (kategori == 'Pengumuman') return 'PENGUMUMAN RT';
    return kategori.toUpperCase();
  }

  Widget _categoryBadge(String kategori) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _categoryLabel(kategori),
        style: GoogleFonts.inter(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: green,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Future<void> _shareArticle(NewsArticle article) async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: '${article.judul}\n\n${article.konten}'),
      );
    } catch (_) {
      if (!mounted) return;
      _showToast('Berbagi tidak tersedia pada perangkat ini.');
    }
  }

  bool _canEdit(NewsArticle article) {
    if (_isManager) return true;
    return article.authorId == _userId && article.isWaiting;
  }

  bool _canDelete(NewsArticle article) => _canEdit(article);

  Future<void> _changeStatus(NewsArticle article, String status) async {
    try {
      await _updateNewsStatus(article.id, status);

      if (!mounted) return;

      _showToast(
        status == 'TERBIT'
            ? 'Berita berhasil diterbitkan.'
            : 'Berita berhasil ditolak dan tidak ditampilkan ke warga.',
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showToast(_errorMessage(error));
    }
  }

  Future<void> _deleteArticle(NewsArticle article) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Hapus Berita',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Berita "${article.judul}" akan dihapus dan tidak lagi tampil '
          'di aplikasi. Tindakan ini dapat dibatalkan hanya oleh pengurus '
          'melalui data pendukung.',
          style: GoogleFonts.inter(fontSize: 12, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _deleteNews(article.id);

      if (!mounted) return;

      _showToast('Berita berhasil dihapus.');
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showToast(_errorMessage(error));
    }
  }

  void _openDetail(NewsArticle article) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(30),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _categoryBadge(article.kategori),
                              if (!article.isPublished)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF2DB),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    article.statusLabel.toUpperCase(),
                                    style: GoogleFonts.inter(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFFB7791F),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            article.judul,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${article.namaPenulis ?? article.authorId} • ${_relativeDate(article.createdAt)}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (article.gambarUrl != null &&
                    article.gambarUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      article.gambarUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5EBE7)),
                  ),
                  child: Text(
                    article.konten,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      height: 1.7,
                      color: const Color(0xFF47534B),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          article.isPublished
                              ? 'Telah terbit untuk warga RT 05 / RW 08'
                              : 'Menunggu verifikasi pengurus sebelum disiarkan',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: darkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isManager && article.isWaiting) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _changeStatus(article, 'TERBIT');
                          },
                          icon: const Icon(Icons.publish_rounded, size: 17),
                          label: const Text('Terbitkan'),
                          style: FilledButton.styleFrom(
                            backgroundColor: green,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _changeStatus(article, 'DITOLAK');
                          },
                          icon: const Icon(Icons.block_rounded, size: 17),
                          label: const Text('Tolak'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _red,
                            side: const BorderSide(color: _red),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_canEdit(article)) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _openSubmitForm(editing: article);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Ubah Berita'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: darkGreen,
                        side: const BorderSide(color: green),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
                if (_canDelete(article)) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await _deleteArticle(article);
                      },
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 17, color: _red),
                      label: const Text(
                        'Hapus Berita',
                        style: TextStyle(color: _red),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _shareArticle(article),
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Bagikan Berita'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSubmitForm({NewsArticle? editing}) {
    setState(() {
      _titleController.text = editing?.judul ?? '';
      _bodyController.text = editing?.konten ?? '';
      _imageController.text = editing?.gambarUrl ?? '';
      _selectedFormCategory = editing?.kategori ?? 'Kabar Umum';
      _submitError = null;
    });

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: mint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editing == null
                                      ? 'Kirim Kabar Warga'
                                      : 'Ubah Berita',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  editing != null
                                      ? 'Perubahan langsung tersimpan di server'
                                      : _isManager
                                          ? 'Langsung terbit untuk warga RT 05'
                                          : 'Akan ditinjau pengurus RT sebelum disiarkan',
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _formLabel('Kategori Warta'),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedFormCategory,
                        decoration: _inputDecoration(),
                        items: _formCategories
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setSheetState(() {
                              _selectedFormCategory = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 15),
                      _formLabel('Judul Kabar *'),
                      TextField(
                        controller: _titleController,
                        decoration: _inputDecoration(
                          hint: 'Contoh: Undangan Aqiqah Ananda Rizky...',
                        ),
                      ),
                      const SizedBox(height: 15),
                      _formLabel('Rincian Informasi & Lokasi *'),
                      TextField(
                        controller: _bodyController,
                        minLines: 4,
                        maxLines: 6,
                        decoration: _inputDecoration(
                          hint:
                              'Tuliskan hari, tanggal, waktu, alamat rumah, dan informasi penting lainnya...',
                        ),
                      ),
                      const SizedBox(height: 15),
                      _formLabel('URL Gambar (Opsional)'),
                      TextField(
                        controller: _imageController,
                        keyboardType: TextInputType.url,
                        decoration: _inputDecoration(
                          hint: 'https://... (kosongkan bila tanpa gambar)',
                        ),
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _submitError!,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _red,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _submittingForm
                              ? null
                              : () async {
                                  final judul = _titleController.text.trim();
                                  final konten = _bodyController.text.trim();

                                  if (judul.length < 5) {
                                    _showToast(
                                        'Judul kabar minimal 5 karakter.');
                                    return;
                                  }
                                  if (konten.length < 10) {
                                    _showToast(
                                        'Rincian kabar minimal 10 karakter.');
                                    return;
                                  }

                                  final sheetNavigator =
                                      Navigator.of(sheetContext);

                                  setState(() {
                                    _submittingForm = true;
                                    _submitError = null;
                                  });
                                  setSheetState(() {});

                                  try {
                                    final imageUrl =
                                        _imageController.text.trim();

                                    if (editing == null) {
                                      await _submitNews(
                                        judul: judul,
                                        konten: konten,
                                        kategori: _selectedFormCategory,
                                        gambarUrl:
                                            imageUrl.isEmpty ? null : imageUrl,
                                      );
                                    } else {
                                      await _updateNews(
                                        editing.id,
                                        judul: judul,
                                        konten: konten,
                                        kategori: _selectedFormCategory,
                                        gambarUrl:
                                            imageUrl.isEmpty ? null : imageUrl,
                                      );
                                    }

                                    if (!mounted) return;

                                    setState(() {
                                      _submittingForm = false;
                                    });

                                    sheetNavigator.pop();
                                    _showToast(
                                      editing != null
                                          ? 'Berita berhasil diperbarui.'
                                          : _isManager
                                              ? 'Berita berhasil diterbitkan.'
                                              : 'Kabar berhasil diajukan dan menunggu verifikasi pengurus.',
                                    );
                                    await _load();
                                  } catch (error) {
                                    if (!mounted) return;

                                    setState(() {
                                      _submittingForm = false;
                                    });
                                    setSheetState(() {
                                      _submitError = _errorMessage(error);
                                    });
                                  }
                                },
                          icon: _submittingForm
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(
                            _submittingForm
                                ? 'Mengirim...'
                                : editing != null
                                    ? 'Simpan Perubahan'
                                    : _isManager
                                        ? 'Terbitkan Berita'
                                        : 'Kirim untuk Verifikasi RT',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String? _submitError;

  Widget _formLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: muted,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        fontSize: 11,
        color: Colors.grey.shade400,
      ),
      filled: true,
      fillColor: const Color(0xFFF7F9F8),
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: green),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0x40BDEFD2)),
        ),
      ),
      child: Row(
        children: [
          if (Navigator.of(context).canPop()) ...[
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
          ],
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: mint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Center(
              child: Text(
                'SL',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: green,
                ),
              ),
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
                  'Berita & Pengumuman',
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
            tooltip: 'Notifikasi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationListPage(),
                ),
              );
            },
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          InkWell(
            onTap: () {
              if (widget.onOpenProfile != null) {
                widget.onOpenProfile!.call();
              } else {
                Navigator.pop(context);
              }
            },
            borderRadius: BorderRadius.circular(50),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: darkGreen,
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(fontSize: 11),
        decoration: InputDecoration(
          hintText: 'Cari warta warga, edaran RT, bansos...',
          hintStyle: GoogleFonts.inter(
            fontSize: 10,
            color: Colors.grey.shade400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Colors.grey,
            size: 20,
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildWartaTerkiniBanner() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const WartaTerkiniPage(),
            ),
          );
        },
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE8FFF0), Color(0xFFF8FFFA)],
            ),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: const Icon(
                  Icons.public_rounded,
                  size: 19,
                  color: green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WARTA TERKINI',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: green,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Berita harian dari Antara, CNN Indonesia, dan Tempo',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: green,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((item) {
          final selected = _selectedCategory == item.$1;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$2),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedCategory = item.$1);
                _load();
              },
              selectedColor: green,
              backgroundColor: Colors.white,
              labelStyle: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : muted,
              ),
              side: BorderSide(
                color: selected ? green : const Color(0xFFE0E6E2),
              ),
              shape: const StadiumBorder(),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatusFilters() {
    const statuses = <(String?, String)>[
      (null, 'Semua Status'),
      ('TERBIT', 'Terbit'),
      ('MENUNGGU', 'Menunggu'),
      ('DITOLAK', 'Ditolak'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statuses.map((item) {
          final selected = _selectedStatus == item.$1;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$2),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedStatus = item.$1);
                _load();
              },
              selectedColor: darkGreen,
              backgroundColor: Colors.white,
              labelStyle: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : muted,
              ),
              side: BorderSide(
                color: selected ? darkGreen : const Color(0xFFE0E6E2),
              ),
              shape: const StadiumBorder(),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _imageBadge(String label, {bool warning = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: warning ? darkGreen : green,
        borderRadius: BorderRadius.circular(8),
        border: warning ? Border.all(color: const Color(0xFF96F7AF)) : null,
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: warning ? const Color(0xFF96F7AF) : Colors.white,
        ),
      ),
    );
  }

  Widget _buildFeatured(NewsArticle article) {
    return GestureDetector(
      onTap: () => _openDetail(article),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 175,
                  width: double.infinity,
                  child: (article.gambarUrl != null &&
                          article.gambarUrl!.isNotEmpty)
                      ? Image.network(
                          article.gambarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: darkGreen,
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: Colors.white,
                              size: 55,
                            ),
                          ),
                        )
                      : Container(
                          color: darkGreen,
                          child: const Icon(
                            Icons.campaign_rounded,
                            color: Colors.white,
                            size: 55,
                          ),
                        ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _imageBadge(_categoryLabel(article.kategori)),
                      _imageBadge(
                        article.statusLabel.toUpperCase(),
                        warning: !article.isPublished,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.alarm_rounded,
                          color: Colors.red,
                          size: 16,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            article.konten.length > 80
                                ? '${article.konten.substring(0, 80)}…'
                                : article.konten,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.judul,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      height: 1.4,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    article.konten,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.6,
                      color: muted,
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 15,
                        color: green,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${article.namaPenulis ?? article.authorId} • ${_relativeDate(article.createdAt)}',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _shareArticle(article),
                        icon: const Icon(Icons.share_rounded, size: 17),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE1E6E3)),
      ),
      child: Row(
        children: [
          _tabButton('internal', 'Pengumuman Internal RT'),
          _tabButton('lingkungan', 'Warta Lingkungan'),
        ],
      ),
    );
  }

  Widget _tabButton(String value, String label) {
    final selected = _selectedScope == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedScope = value);
          _load();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected ? Border.all(color: border) : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: selected ? green : muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArticleCard(NewsArticle article) {
    return GestureDetector(
      onTap: () => _openDetail(article),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: _categoryBadge(article.kategori)),
                      if (!article.isPublished) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2DB),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            article.statusLabel.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFFB7791F),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 5),
                      Text(
                        _relativeDate(article.createdAt),
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    article.judul,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      height: 1.4,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.konten,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      height: 1.5,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 12,
                        color: green,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          article.namaPenulis ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (article.gambarUrl != null && article.gambarUrl!.isNotEmpty) ...[
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  article.gambarUrl!,
                  width: 76,
                  height: 82,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 76,
                    height: 82,
                    color: mint,
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      color: green,
                    ),
                  ),
                ),
              ),
            ],
          ],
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
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 38),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: muted,
              height: 1.5,
            ),
          ),
          if (showRetry) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
              style: FilledButton.styleFrom(backgroundColor: darkGreen),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmitBanner() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [darkGreen, green, Color(0xFF0D6B38)],
        ),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '◉ WARGA PEDULI',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFB9F5CA),
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Punya Kabar atau Hajat Warga?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Laporkan berita kehilangan, undangan syukuran, atau kabar duka untuk disiarkan ke satu RT.',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    height: 1.5,
                    color: const Color(0xFFE3F8E9),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _openSubmitForm(),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Kirim Kabar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: darkGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showFeatured = !_loading &&
        _error == null &&
        _articles.isNotEmpty &&
        !_isSearching &&
        _selectedCategory == null &&
        _selectedStatus == null;
    final featured = showFeatured ? _articles.first : null;
    final listArticles =
        featured != null ? _articles.skip(1).toList() : _articles;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(17, 16, 17, 25),
                children: [
                  _buildSearch(),
                  const SizedBox(height: 13),
                  _buildCategoryFilters(),
                  const SizedBox(height: 13),
                  _buildWartaTerkiniBanner(),
                  const SizedBox(height: 14),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: CircularProgressIndicator(color: darkGreen),
                      ),
                    )
                  else if (_error != null)
                    _messageCard(
                      icon: Icons.error_outline_rounded,
                      iconColor: _red,
                      title: 'Berita belum dapat dimuat',
                      message: _error!,
                      showRetry: true,
                    )
                  else ...[
                    if (featured != null) ...[
                      _buildFeatured(featured),
                      const SizedBox(height: 17),
                    ],
                    _buildTabs(),
                    if (_isManager) ...[
                      const SizedBox(height: 10),
                      _buildStatusFilters(),
                    ],
                    const SizedBox(height: 13),
                    if (listArticles.isEmpty && featured == null)
                      _messageCard(
                        icon: Icons.article_outlined,
                        iconColor: green,
                        title: 'Berita tidak ditemukan',
                        message:
                            'Coba ubah kata pencarian, kategori, atau cakupan berita.',
                      )
                    else
                      ...listArticles.map(
                        (article) => Padding(
                          padding: const EdgeInsets.only(bottom: 11),
                          child: _buildArticleCard(article),
                        ),
                      ),
                  ],
                  const SizedBox(height: 5),
                  _buildSubmitBanner(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
