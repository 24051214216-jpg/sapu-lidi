import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/aspiration_remote_datasource.dart';
import '../../data/repositories/aspiration_repository_impl.dart';
import '../../domain/entities/aspiration.dart';
import '../../domain/repositories/aspiration_repository.dart';
import '../../domain/usecases/add_aspiration_comment.dart';
import '../../domain/usecases/delete_aspiration.dart';
import '../../domain/usecases/get_aspiration_detail.dart';
import '../../domain/usecases/get_aspirations.dart';
import '../../domain/usecases/submit_aspiration.dart';
import '../../domain/usecases/support_aspiration.dart';
import '../../domain/usecases/update_aspiration.dart';
import '../../domain/usecases/update_aspiration_status.dart';

class AspirasiPage extends StatefulWidget {
  const AspirasiPage({
    super.key,
    this.repository,
    this.user = const {},
    this.onOpenProfile,
  });

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final AspirationRepository? repository;

  final Map<String, dynamic> user;

  /// Dipanggil saat avatar header diketuk (mis. menuju tab Profil).
  final VoidCallback? onOpenProfile;

  @override
  State<AspirasiPage> createState() => _AspirasiPageState();
}

class _AspirasiPageState extends State<AspirasiPage> {
  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _mint = Color(0xFFE8FFF0);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _border = Color(0xFFBDEFD2);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);

  static const List<(String?, String)> _categories = [
    (null, 'Semua'),
    ('Fasilitas Umum', 'Fasilitas Umum'),
    ('Kebersihan', 'Kebersihan'),
    ('Keamanan', 'Keamanan'),
    ('Sosial', 'Sosial'),
  ];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _formTitleController = TextEditingController();
  final TextEditingController _formBodyController = TextEditingController();
  final TextEditingController _formImageController = TextEditingController();
  final TextEditingController _formCaptionController = TextEditingController();
  Timer? _searchDebounce;

  late final AspirationRepository _repository;
  late final GetAspirations _getAspirations;
  late final SubmitAspiration _submitAspiration;
  late final UpdateAspiration _updateAspiration;
  late final SupportAspiration _support;
  late final UnsupportAspiration _unsupport;

  List<Aspiration> _aspirations = const [];
  AspirationListResult? _result;
  bool _loading = true;
  String? _error;

  String? _selectedCategory;
  String _selectedTab = 'publik';

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  String get _userId => widget.user['id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        AspirationRepositoryImpl(
          AspirationRemoteDataSource(DioClient.create()),
        );
    _getAspirations = GetAspirations(_repository);
    _submitAspiration = SubmitAspiration(_repository);
    _updateAspiration = UpdateAspiration(_repository);
    _support = SupportAspiration(_repository);
    _unsupport = UnsupportAspiration(_repository);

    _searchController.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _formTitleController.dispose();
    _formBodyController.dispose();
    _formImageController.dispose();
    _formCaptionController.dispose();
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
      final result = await _getAspirations(
        kategori: _selectedCategory,
        q: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        mineOnly: _selectedTab == 'aspirasiku',
        limit: 50,
      );

      if (!mounted) return;

      setState(() {
        _result = result;
        _aspirations = result.items;
        _loading = false;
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

    return 'Aspirasi belum dapat dimuat. Silakan coba lagi.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.inter(fontSize: 12),
          ),
          backgroundColor: _greenDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
    if (diff < 30) return '$diff hari lalu';

    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  String _initials(String? name) {
    final value = (name ?? '').trim();
    if (value.isEmpty) return 'W';

    final parts = value.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'W';

    final first = parts.first[0].toUpperCase();
    if (parts.length == 1) return first;
    return '$first${parts.elementAt(1)[0].toUpperCase()}';
  }

  String _addressLabel(Aspiration item) {
    final parts = <String>[];
    if (item.blokRumah != null && item.blokRumah!.isNotEmpty) {
      parts.add('Blok ${item.blokRumah}');
    }
    if (item.noRumah != null && item.noRumah!.isNotEmpty) {
      parts.add(item.noRumah!);
    }
    return parts.isEmpty ? 'Warga RT 05' : parts.join(' / ');
  }

  void _replaceAspiration(Aspiration updated) {
    setState(() {
      _aspirations = [
        for (final item in _aspirations) item.id == updated.id ? updated : item,
      ];
    });
  }

  Future<void> _toggleSupport(Aspiration item) async {
    try {
      final updated = item.viewerSupported
          ? await _unsupport(item.id)
          : await _support(item.id);

      if (!mounted) return;
      _replaceAspiration(updated);
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorMessage(error));
      await _load();
    }
  }

  Future<void> _shareAspirasi(String title) async {
    await Clipboard.setData(
      ClipboardData(text: 'Aspirasi Warga RT 05: $title'),
    );

    if (!mounted) return;
    _showMessage('Informasi aspirasi berhasil disalin.');
  }

  void _openInfoDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.gavel_rounded,
                        color: _green,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tata Tertib Musyawarah',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ruleItem(
                  'Setiap usulan yang mencapai 100 dukungan suara warga otomatis masuk ke agenda rapat pleno bulanan RT 05.',
                ),
                _ruleItem(
                  'Gunakan bahasa santun, beradab, dan hindari tuduhan tanpa bukti.',
                ),
                _ruleItem(
                  'Pengurus RT berkewajiban merespons status usulan paling lambat 3x24 jam kerja.',
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: Text(
                      'Saya Mengerti',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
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

  Widget _ruleItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(
              Icons.circle,
              size: 6,
              color: _green,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 11,
                height: 1.6,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetail(Aspiration item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AspirationDetailSheet(
        initial: item,
        repository: _repository,
        userId: _userId,
        role: _role,
        onChanged: (updated) {
          if (updated != null) {
            _replaceAspiration(updated);
          } else {
            _load();
          }
        },
        onEdit: (aspiration) {
          Navigator.pop(context);
          _openForm(editing: aspiration);
        },
      ),
    );
  }

  void _openForm({Aspiration? editing}) {
    _formTitleController.text = editing?.judul ?? '';
    _formBodyController.text = editing?.isi ?? '';
    _formImageController.text = editing?.gambarUrl ?? '';
    _formCaptionController.text = editing?.gambarCaption ?? '';
    var kategori = editing?.kategori ?? 'Fasilitas Umum';
    var submitting = false;
    String? formError;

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
                              color: _mint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.rate_review_rounded,
                              color: _green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editing == null
                                      ? 'Tulis Aspirasi'
                                      : 'Ubah Aspirasi',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'Akan tampil pada forum suara warga',
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    color: _muted,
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
                      _formLabel('Kategori'),
                      DropdownButtonFormField<String>(
                        initialValue: kategori,
                        decoration: _inputDecoration(),
                        items: const [
                          'Fasilitas Umum',
                          'Kebersihan',
                          'Keamanan',
                          'Sosial',
                        ]
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setSheetState(() => kategori = value);
                          }
                        },
                      ),
                      const SizedBox(height: 15),
                      _formLabel('Judul Usulan *'),
                      TextField(
                        controller: _formTitleController,
                        decoration: _inputDecoration(
                          hint: 'Contoh: Perbaikan lampu gang 3 yang padam...',
                        ),
                      ),
                      const SizedBox(height: 15),
                      _formLabel('Uraian Aspirasi *'),
                      TextField(
                        controller: _formBodyController,
                        minLines: 4,
                        maxLines: 6,
                        decoration: _inputDecoration(
                          hint:
                              'Jelaskan kondisi, lokasi, dan usulan perbaikan secara runtut...',
                        ),
                      ),
                      const SizedBox(height: 15),
                      _formLabel('URL Gambar (Opsional)'),
                      TextField(
                        controller: _formImageController,
                        keyboardType: TextInputType.url,
                        decoration: _inputDecoration(
                          hint: 'https://... (kosongkan bila tanpa gambar)',
                        ),
                      ),
                      const SizedBox(height: 15),
                      _formLabel('Keterangan Gambar (Opsional)'),
                      TextField(
                        controller: _formCaptionController,
                        decoration: _inputDecoration(
                          hint: 'Contoh: Kondisi tiang lampu saat malam',
                        ),
                      ),
                      if (formError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          formError!,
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
                        child: FilledButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  final judul =
                                      _formTitleController.text.trim();
                                  final isi = _formBodyController.text.trim();

                                  if (judul.length < 5) {
                                    _showMessage(
                                        'Judul aspirasi minimal 5 karakter.');
                                    return;
                                  }
                                  if (isi.length < 10) {
                                    _showMessage(
                                        'Uraian aspirasi minimal 10 karakter.');
                                    return;
                                  }

                                  setSheetState(() {
                                    submitting = true;
                                    formError = null;
                                  });

                                  try {
                                    final gambarUrl =
                                        _formImageController.text.trim();
                                    final gambarCaption =
                                        _formCaptionController.text.trim();

                                    if (editing == null) {
                                      await _submitAspiration(
                                        judul: judul,
                                        isi: isi,
                                        kategori: kategori,
                                        gambarUrl: gambarUrl.isEmpty
                                            ? null
                                            : gambarUrl,
                                        gambarCaption: gambarCaption.isEmpty
                                            ? null
                                            : gambarCaption,
                                      );
                                    } else {
                                      await _updateAspiration(
                                        editing.id,
                                        judul: judul,
                                        isi: isi,
                                        kategori: kategori,
                                        gambarUrl: gambarUrl.isEmpty
                                            ? null
                                            : gambarUrl,
                                        gambarCaption: gambarCaption.isEmpty
                                            ? null
                                            : gambarCaption,
                                      );
                                    }

                                    if (!mounted) return;
                                    if (!sheetContext.mounted) return;

                                    Navigator.pop(sheetContext);
                                    _showMessage(
                                      editing == null
                                          ? 'Aspirasi berhasil diajukan dan menunggu ditinjau pengurus.'
                                          : 'Aspirasi berhasil diperbarui.',
                                    );

                                    if (editing == null) {
                                      setState(
                                        () => _selectedTab = 'aspirasiku',
                                      );
                                    }
                                    await _load();
                                  } catch (error) {
                                    if (!mounted) return;
                                    setSheetState(() {
                                      submitting = false;
                                      formError = _errorMessage(error);
                                    });
                                  }
                                },
                          icon: submitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 17),
                          label: Text(
                            submitting
                                ? 'Mengirim...'
                                : editing == null
                                    ? 'Publikasikan ke Forum Suara Warga'
                                    : 'Simpan Perubahan',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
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

  Widget _formLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: _muted,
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
      fillColor: const Color(0xFFF8FAF9),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1EAE4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1EAE4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _green),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF9),
                border: Border.all(color: const Color(0xFFE5EBE7)),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: _text,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aspirasi & Suara Warga',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 12,
                      color: _green,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'RT 05 / RW 08',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tata Tertib Musyawarah',
            onPressed: _openInfoDialog,
            icon: const Icon(Icons.help_outline_rounded, color: _muted),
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
                color: _greenDark,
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

  Widget _buildStatistics() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_greenDark, _green, Color(0xFF0D6B38)],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.groups_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'MUSYAWARAH & TRANSPARANSI RT 05',
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${months[now.month - 1]} ${now.year}',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFB7F5C9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            'Suara Warga Membangun Lingkungan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Setiap usulan dan aduan warga dibahas bersama pengurus RT demi kenyamanan dan keamanan hunian kita.',
            style: GoogleFonts.inter(
              fontSize: 10,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: const Color(0xFFD8F5E1),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statItem('${_result?.diusulkan ?? 0}', 'Diusulkan'),
              const SizedBox(width: 8),
              _statItem('${_result?.diproses ?? 0}', 'Diproses RT'),
              const SizedBox(width: 8),
              _statItem('${_result?.selesai ?? 0}', 'Terealisasi'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.13),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFB7F5C9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWriteCard() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              border: Border.all(color: const Color(0xFFF5DCA8)),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.rate_review_rounded,
              color: Color(0xFF98620B),
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya Usulan atau Keluhan?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sampaikan langsung ke pengurus RT & warga',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          FilledButton.icon(
            onPressed: _role == 'WARGA' ? () => _openForm() : null,
            icon: const Icon(Icons.add_rounded, size: 15),
            label: Text(
              'Tulis',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE99A16),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
        border: Border.all(color: _border.withValues(alpha: 0.8)),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: _text,
        ),
        decoration: InputDecoration(
          hintText: 'Cari usulan, aduan fasilitas, gorong-gorong...',
          hintStyle: GoogleFonts.inter(
            fontSize: 10,
            color: Colors.grey.shade400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: Colors.grey,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                  },
                  icon: const Icon(Icons.close_rounded, size: 17),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in _categories)
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: ChoiceChip(
                label: Text(category.$2),
                selected: _selectedCategory == category.$1,
                onSelected: (_) {
                  setState(() => _selectedCategory = category.$1);
                  _load();
                },
                showCheckmark: false,
                labelStyle: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color:
                      _selectedCategory == category.$1 ? Colors.white : _muted,
                ),
                backgroundColor: Colors.white,
                selectedColor: _green,
                side: BorderSide(
                  color: _selectedCategory == category.$1
                      ? _green
                      : const Color(0xFFE1E8E3),
                ),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1EE),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE2E8E3)),
      ),
      child: Row(
        children: [
          _tabButton(
            label: 'Aspirasi Publik & Voting',
            value: 'publik',
          ),
          _tabButton(
            label: 'Aspirasiku',
            value: 'aspirasiku',
          ),
        ],
      ),
    );
  }

  Widget _tabButton({required String label, required String value}) {
    final selected = _selectedTab == value;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _selectedTab = value);
          _load();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: _border.withValues(alpha: 0.7))
                : null,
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
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: selected ? _green : _muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineLegend() {
    const steps = [
      'Diterima',
      'Ditinjau',
      'Musyawarah',
      'Dikerjakan',
      'Selesai',
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _border.withValues(alpha: 0.8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.timeline_rounded,
                size: 17,
                color: _green,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Alur Aspirasi Warga RT 05',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '5 Tahapan',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: _green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: List.generate(steps.length, (index) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == steps.length - 1 ? 0 : 4,
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCFE3D6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        steps[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Color _statusColor(Aspiration item) {
    if (item.isDone || item.isProcessed) return _green;
    if (item.isRejected) return _red;
    return const Color(0xFF2466A8);
  }

  Color _statusBackground(Aspiration item) {
    if (item.isDone || item.isProcessed) {
      return const Color(0xFFEAF8EF);
    }
    if (item.isRejected) return const Color(0xFFFFF1F0);
    return const Color(0xFFEEF5FF);
  }

  Widget _buildAspirasiCard(Aspiration item) {
    final statusColor = _statusColor(item);
    final statusBackground = _statusBackground(item);

    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: _border.withValues(alpha: 0.8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7ED),
                    shape: BoxShape.circle,
                    border: Border.all(color: _border),
                  ),
                  child: Center(
                    child: Text(
                      _initials(item.namaPengaju),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: _green,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.namaPengaju ?? 'Warga',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_addressLabel(item)} • ${_relativeDate(item.createdAt)}',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      item.statusLabel,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        color: statusColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              item.judul,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                height: 1.4,
                color: _text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.isi,
              style: GoogleFonts.inter(
                fontSize: 10,
                height: 1.6,
                color: const Color(0xFF5F6B64),
              ),
            ),
            if (item.gambarUrl != null && item.gambarUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  children: [
                    Image.network(
                      item.gambarUrl!,
                      width: double.infinity,
                      height: 155,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return Container(
                          height: 155,
                          width: double.infinity,
                          color: const Color(0xFFEAF1EC),
                          child: const Icon(
                            Icons.image_not_supported_outlined,
                            color: _muted,
                            size: 30,
                          ),
                        );
                      },
                    ),
                    if (item.gambarCaption != null &&
                        item.gambarCaption!.isNotEmpty)
                      Positioned(
                        left: 9,
                        bottom: 9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.gambarCaption!,
                            style: GoogleFonts.inter(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (item.tanggapan != null && item.tanggapan!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _border.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: _green,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.tanggapanOleh ?? 'Tanggapan Pengurus',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: _green,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '"${item.tanggapan}"',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        height: 1.6,
                        color: const Color(0xFF48564D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (item.isWaiting) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F7),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFE5EAE7)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Dukungan Dibutuhkan untuk Agenda Musyawarah',
                            style: GoogleFonts.inter(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: _muted,
                            ),
                          ),
                        ),
                        Text(
                          '${item.supportCount} / 100 Suara',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (item.supportCount / 100).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: const Color(0xFFE0E6E2),
                        color: _green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEDF0EE)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: item.isDone
                      ? Row(
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              color: _green,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${item.supportCount} Warga Mendukung & Selesai',
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: _green,
                                ),
                              ),
                            ),
                          ],
                        )
                      : OutlinedButton.icon(
                          onPressed: () => _toggleSupport(item),
                          icon: Icon(
                            item.viewerSupported
                                ? Icons.thumb_up_alt_rounded
                                : Icons.thumb_up_alt_outlined,
                            size: 15,
                            color: item.viewerSupported ? Colors.white : _green,
                          ),
                          label: Text(
                            '${item.supportCount} Warga Mendukung',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                item.viewerSupported ? Colors.white : _green,
                            backgroundColor: item.viewerSupported
                                ? _green
                                : Colors.transparent,
                            side: const BorderSide(color: _green),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _openDetail(item),
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 15, color: _green),
                  label: Text(
                    '${item.commentCount}',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _text,
                    side: const BorderSide(color: Color(0xFFE1E8E3)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Salin aspirasi',
                  onPressed: () => _shareAspirasi(item.judul),
                  icon: const Icon(Icons.share_rounded, size: 17),
                ),
                if (item.isDone)
                  TextButton.icon(
                    onPressed: () {
                      _showMessage(
                        'Laporan pertanggungjawaban realisasi belum tersedia pada demo.',
                      );
                    },
                    icon: const Icon(Icons.visibility_rounded, size: 13),
                    label: Text(
                      'Laporan RT',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: _text,
                      backgroundColor: const Color(0xFFF0F2F1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
              ],
            ),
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
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 38),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: _muted,
              height: 1.5,
            ),
          ),
          if (showRetry) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
              style: FilledButton.styleFrom(backgroundColor: _greenDark),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 20),
                children: [
                  _buildStatistics(),
                  const SizedBox(height: 13),
                  _buildWriteCard(),
                  const SizedBox(height: 13),
                  _buildSearch(),
                  const SizedBox(height: 12),
                  _buildCategoryFilters(),
                  const SizedBox(height: 12),
                  _buildTabs(),
                  const SizedBox(height: 12),
                  _buildTimelineLegend(),
                  const SizedBox(height: 13),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child:
                            CircularProgressIndicator(color: Color(0xFF084C27)),
                      ),
                    )
                  else if (_error != null)
                    _messageCard(
                      icon: Icons.error_outline_rounded,
                      iconColor: _red,
                      title: 'Aspirasi belum dapat dimuat',
                      message: _error!,
                      showRetry: true,
                    )
                  else if (_aspirations.isEmpty)
                    _messageCard(
                      icon: Icons.forum_outlined,
                      iconColor: _green,
                      title: 'Belum ada aspirasi',
                      message: _selectedTab == 'aspirasiku'
                          ? 'Aspirasi yang kamu ajukan akan muncul di halaman ini.'
                          : 'Coba ubah kata pencarian atau kategori aspirasi.',
                    )
                  else
                    for (final item in _aspirations) ...[
                      _buildAspirasiCard(item),
                      const SizedBox(height: 13),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar detail aspirasi: isi penuh, dukungan, komentar, dan aksi
/// pemilik/pengurus sesuai kewenangan.
class _AspirationDetailSheet extends StatefulWidget {
  const _AspirationDetailSheet({
    required this.initial,
    required this.repository,
    required this.userId,
    required this.role,
    required this.onChanged,
    required this.onEdit,
  });

  final Aspiration initial;
  final AspirationRepository repository;
  final String userId;
  final String role;
  final ValueChanged<Aspiration?> onChanged;
  final ValueChanged<Aspiration> onEdit;

  @override
  State<_AspirationDetailSheet> createState() => _AspirationDetailSheetState();
}

class _AspirationDetailSheetState extends State<_AspirationDetailSheet> {
  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _mint = Color(0xFFE8FFF0);
  static const Color _border = Color(0xFFBDEFD2);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _red = Color(0xFFC62828);

  final TextEditingController _commentController = TextEditingController();

  late Aspiration _aspiration;
  List<AspirationComment> _comments = const [];
  bool _loadingDetail = true;
  String? _detailError;
  bool _sendingComment = false;
  bool _togglingSupport = false;

  bool get _isKetuaRt => widget.role == 'KETUA_RT';

  bool get _canModify =>
      _isKetuaRt ||
      (_aspiration.userId == widget.userId && _aspiration.isWaiting);

  @override
  void initState() {
    super.initState();
    _aspiration = widget.initial;
    _loadDetail();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    try {
      final detail =
          await GetAspirationDetail(widget.repository)(_aspiration.id);

      if (!mounted) return;

      setState(() {
        _aspiration = detail.aspiration;
        _comments = detail.comments;
        _loadingDetail = false;
        _detailError = null;
      });
      widget.onChanged(_aspiration);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingDetail = false;
        _detailError = 'Detail terbaru belum dapat dimuat. Informasi di bawah '
            'berasal dari daftar aspirasi.';
      });
    }
  }

  Future<void> _toggleSupport() async {
    if (_togglingSupport) return;

    setState(() => _togglingSupport = true);

    try {
      final updated = _aspiration.viewerSupported
          ? await UnsupportAspiration(widget.repository)(_aspiration.id)
          : await SupportAspiration(widget.repository)(_aspiration.id);

      if (!mounted) return;

      setState(() {
        _aspiration = updated;
        _togglingSupport = false;
      });
      widget.onChanged(updated);
    } catch (error) {
      if (!mounted) return;

      setState(() => _togglingSupport = false);
      _showSheetMessage(_messageFromError(error));
      await _loadDetail();
    }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _sendingComment) return;

    setState(() => _sendingComment = true);

    try {
      final comment =
          await AddAspirationComment(widget.repository)(_aspiration.id, text);

      if (!mounted) return;

      setState(() {
        _comments = [..._comments, comment];
        _aspiration = _aspiration.copyWithCommentCount(_comments.length);
        _sendingComment = false;
      });
      _commentController.clear();
      widget.onChanged(_aspiration);
    } catch (error) {
      if (!mounted) return;

      setState(() => _sendingComment = false);
      _showSheetMessage(_messageFromError(error));
    }
  }

  Future<void> _changeStatus(String status) async {
    final alasanController = TextEditingController();
    final tanggapanController = TextEditingController();

    final result = await showDialog<({String? alasan, String? tanggapan})>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            status == 'DITOLAK'
                ? 'Tolak Aspirasi'
                : status == 'SELESAI'
                    ? 'Tandai Selesai'
                    : 'Tandai Sedang Dikerjakan',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alasan (opsional)',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: alasanController,
                decoration: const InputDecoration(
                  hintText: 'Alasan perubahan status...',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tanggapan resmi (opsional)',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: tanggapanController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tanggapan yang akan tampil ke warga...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: status == 'DITOLAK' ? _red : _greenDark,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, (
                  alasan: alasanController.text.trim().isEmpty
                      ? null
                      : alasanController.text.trim(),
                  tanggapan: tanggapanController.text.trim().isEmpty
                      ? null
                      : tanggapanController.text.trim(),
                ));
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    alasanController.dispose();
    tanggapanController.dispose();

    if (result == null || !mounted) return;

    try {
      final updated = await UpdateAspirationStatus(widget.repository)(
        _aspiration.id,
        status,
        alasan: result.alasan,
        tanggapan: result.tanggapan,
      );

      if (!mounted) return;

      setState(() => _aspiration = updated);
      widget.onChanged(updated);
      _showSheetMessage('Status aspirasi berhasil diperbarui.');
    } catch (error) {
      if (!mounted) return;
      _showSheetMessage(_messageFromError(error));
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Hapus Aspirasi',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Aspirasi ini akan diarsipkan dan tidak lagi tampil di forum warga.',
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
      await DeleteAspiration(widget.repository)(_aspiration.id);

      if (!mounted) return;

      Navigator.pop(context);
      widget.onChanged(null);
    } catch (error) {
      if (!mounted) return;
      _showSheetMessage(_messageFromError(error));
    }
  }

  String _messageFromError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;

      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();
    if (message.isNotEmpty && message != 'Exception') return message;

    return 'Permintaan belum dapat diproses. Silakan coba lagi.';
  }

  void _showSheetMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.inter(fontSize: 12),
          ),
          backgroundColor: _greenDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  String _relativeDate(DateTime? date) {
    if (date == null) return '-';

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
    if (diff < 30) return '$diff hari lalu';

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
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final item = _aspiration;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.kategori.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: _green,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.judul,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          height: 1.35,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${item.namaPengaju ?? 'Warga'} • ${_relativeDate(item.createdAt)}',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (_detailError != null) ...[
              const SizedBox(height: 10),
              Text(
                _detailError!,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: _muted,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (item.gambarUrl != null && item.gambarUrl!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  item.gambarUrl!,
                  width: double.infinity,
                  height: 170,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              item.isi,
              style: GoogleFonts.inter(
                fontSize: 12,
                height: 1.65,
                color: const Color(0xFF3E4A42),
              ),
            ),
            if (item.tanggapan != null && item.tanggapan!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.tanggapanOleh ?? 'Tanggapan Pengurus',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: _green,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.tanggapan!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.55,
                        color: const Color(0xFF3E4A42),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _togglingSupport ? null : _toggleSupport,
                    icon: Icon(
                      item.viewerSupported
                          ? Icons.thumb_up_alt_rounded
                          : Icons.thumb_up_alt_outlined,
                      size: 16,
                      color: item.viewerSupported ? Colors.white : _green,
                    ),
                    label: Text(
                      '${item.supportCount} Warga Mendukung',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          item.viewerSupported ? Colors.white : _green,
                      backgroundColor:
                          item.viewerSupported ? _green : Colors.transparent,
                      side: const BorderSide(color: _green),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.statusLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _greenDark,
                    ),
                  ),
                ),
              ],
            ),
            if (_canModify) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => widget.onEdit(item),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Ubah'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _greenDark,
                        side: const BorderSide(color: _green),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 16, color: _red),
                      label: const Text(
                        'Hapus',
                        style: TextStyle(color: _red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _red),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_isKetuaRt && !item.isDone && !item.isRejected) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (item.isWaiting)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _changeStatus('DIPROSES'),
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: const Text('Tandai Diproses'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _greenDark,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  if (item.isProcessed)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _changeStatus('SELESAI'),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Tandai Selesai'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _greenDark,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _changeStatus('DITOLAK'),
                      icon: const Icon(Icons.block_rounded,
                          size: 16, color: _red),
                      label: const Text(
                        'Tolak',
                        style: TextStyle(color: _red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _red),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const Divider(height: 28),
            Text(
              'Komentar Warga (${_comments.length})',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: _text,
              ),
            ),
            const SizedBox(height: 10),
            if (_loadingDetail)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(color: _greenDark),
                ),
              )
            else if (_comments.isEmpty)
              Text(
                'Belum ada komentar.',
                style: GoogleFonts.inter(fontSize: 11, color: _muted),
              )
            else
              for (final comment in _comments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: _mint,
                        child: Text(
                          _initialsStatic(comment.namaKomentator),
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: _green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${comment.namaKomentator ?? 'Warga'} • ${_relativeDate(comment.createdAt)}',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: _text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              comment.isi,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                height: 1.5,
                                color: const Color(0xFF3E4A42),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            if (item.isRejected)
              Text(
                'Aspirasi ini telah ditolak sehingga tidak dapat dikomentari.',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: _red,
                  height: 1.5,
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tulis komentar...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sendingComment ? null : _sendComment,
                    style: FilledButton.styleFrom(
                      backgroundColor: _greenDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    child: Text(_sendingComment ? '…' : 'Kirim'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _initialsStatic(String? name) {
    final value = (name ?? '').trim();
    if (value.isEmpty) return 'W';

    final parts = value.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'W';

    final first = parts.first[0].toUpperCase();
    if (parts.length == 1) return first;
    return '$first${parts.elementAt(1)[0].toUpperCase()}';
  }
}

extension on Aspiration {
  Aspiration copyWithCommentCount(int count) {
    return Aspiration(
      id: id,
      userId: userId,
      judul: judul,
      isi: isi,
      kategori: kategori,
      status: status,
      statusLabel: statusLabel,
      gambarUrl: gambarUrl,
      gambarCaption: gambarCaption,
      tanggapan: tanggapan,
      tanggapanOleh: tanggapanOleh,
      namaPengaju: namaPengaju,
      blokRumah: blokRumah,
      noRumah: noRumah,
      supportCount: supportCount,
      commentCount: count,
      viewerSupported: viewerSupported,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
