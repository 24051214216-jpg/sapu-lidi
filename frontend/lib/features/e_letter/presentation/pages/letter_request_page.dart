import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/letter_remote_datasource.dart';
import '../../data/repositories/e_letter_repository_impl.dart';
import '../../domain/entities/letter_request.dart';
import '../../domain/entities/letter_type.dart';
import '../../domain/repositories/e_letter_repository.dart';
import '../../domain/usecases/get_letter_history.dart';
import '../../domain/usecases/get_letter_types.dart';
import '../../domain/usecases/submit_letter_request.dart';
import '../../domain/usecases/update_letter_status.dart';

const Color _primary = Color(0xFF006130);
const Color _primaryContainer = Color(0xFF107C41);
const Color _green = Color(0xFF107C41);
const Color _background = Color(0xFFFAF8FF);
const Color _surface = Color(0xFFFFFFFF);
const Color _surfaceLow = Color(0xFFF2F3FF);
const Color _surfaceHigh = Color(0xFFE2E7FF);
const Color _ink = Color(0xFF17251C);
const Color _muted = Color(0xFF718078);
const Color _tertiary = Color(0xFF005988);
const Color _danger = Color(0xFFB42318);

const List<IconData> _letterTypeIcons = [
  Icons.description_outlined,
  Icons.home_work_outlined,
  Icons.favorite_outline_rounded,
  Icons.storefront_outlined,
  Icons.transfer_within_a_station,
];

IconData _iconForType(int index) {
  return index < _letterTypeIcons.length
      ? _letterTypeIcons[index]
      : Icons.description_outlined;
}

String _formatDate(DateTime date) {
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

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _formatDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '${_formatDate(date)} • $hour:$minute';
}

String _statusLabel(String status) {
  switch (status) {
    case 'PENDING':
      return 'Menunggu Verifikasi';
    case 'DIPROSES':
      return 'Sedang Diproses';
    case 'SELESAI':
      return 'Selesai';
    case 'DITOLAK':
      return 'Ditolak';
    default:
      return status;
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
          'Pastikan backend berjalan lalu coba lagi.';
    }
  }

  return 'Permintaan belum dapat diproses. Silakan coba lagi.';
}

class LetterRequestPage extends StatefulWidget {
  const LetterRequestPage({
    super.key,
    required this.user,
    this.repository,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final ELetterRepository? repository;

  @override
  State<LetterRequestPage> createState() => _LetterRequestPageState();
}

class _LetterRequestPageState extends State<LetterRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _purposeController = TextEditingController();
  late final TextEditingController _phoneController;

  late final ELetterRepository _repository;
  late final GetLetterTypes _getLetterTypes;
  late final SubmitLetterRequest _submitLetterRequest;

  List<LetterType> _types = const [];
  bool _loadingTypes = true;
  String? _typesError;
  int? _selectedType;
  bool _submitting = false;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _isReviewer => _role == 'KETUA_RT' || _role == 'KOORDINATOR';

  bool get _canSubmit => _role == 'WARGA';

  String get _name {
    final value = widget.user['nama']?.toString().trim();
    return value == null || value.isEmpty ? 'Warga SapuLidi' : value;
  }

  String get _phone {
    final value = widget.user['noHp']?.toString().trim();
    return value == null || value.isEmpty ? '' : value;
  }

  String get _address {
    final block = widget.user['blokRumah']?.toString().trim() ?? '';
    final number = widget.user['noRumah']?.toString().trim() ?? '';

    final parts = <String>[
      if (block.isNotEmpty && block != '-') 'Blok $block',
      if (number.isNotEmpty && number != '-') 'No. $number',
    ];

    return parts.isEmpty ? 'Alamat domisili belum tersedia' : parts.join(' • ');
  }

  String get _initial => _name.isEmpty ? 'W' : _name[0].toUpperCase();

  TextStyle get _heading => GoogleFonts.plusJakartaSans(
        color: _ink,
        fontWeight: FontWeight.w800,
      );

  TextStyle get _body => GoogleFonts.inter(
        color: _muted,
        fontSize: 12,
      );

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: _phone);
    _repository = widget.repository ??
        ELetterRepositoryImpl(
          LetterRemoteDataSource(DioClient.create()),
        );
    _getLetterTypes = GetLetterTypes(_repository);
    _submitLetterRequest = SubmitLetterRequest(_repository);

    if (_canSubmit) {
      _loadTypes();
    }
  }

  @override
  void dispose() {
    _purposeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadTypes() async {
    setState(() {
      _loadingTypes = true;
      _typesError = null;
    });

    try {
      final types = await _getLetterTypes();

      if (!mounted) return;

      setState(() {
        _types = types;
        _loadingTypes = false;
        if (_selectedType != null && _selectedType! >= types.length) {
          _selectedType = null;
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingTypes = false;
        _typesError = _errorMessage(error);
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: _danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Bantuan Pengajuan E-Surat', style: _heading),
        content: Text(
          'Pilih kategori surat yang dibutuhkan, tuliskan tujuan pengajuan '
          'minimal 10 karakter, lalu kirim. Pengajuan tersimpan di database '
          'SapuLidi dan statusnya dapat dipantau di Riwayat Pengajuan.',
          style: _body.copyWith(height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LetterHistoryPage(
          repository: _repository,
          viewerRole: _role,
          isStaffView: _isReviewer,
          title: 'Riwayat Pengajuan E-Surat',
        ),
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (_selectedType == null || _selectedType! >= _types.length) {
      _showMessage('Pilih kategori surat terlebih dahulu.');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    try {
      final letter = await _submitLetterRequest(
        jenisSurat: _types[_selectedType!].jenisSurat,
        keperluan: _purposeController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _submitting = false;
        _purposeController.clear();
        _selectedType = null;
      });

      await _showSubmitSuccess(letter);
    } catch (error) {
      if (!mounted) return;

      setState(() => _submitting = false);
      _showError(_errorMessage(error));
    }
  }

  Future<void> _showSubmitSuccess(LetterRequest letter) async {
    final openHistory = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: Color(0xFFE3F8E9),
              child: Icon(
                Icons.check_circle_rounded,
                color: _primary,
                size: 43,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pengajuan Berhasil',
              style: _heading.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 9),
            Text(
              'Pengajuan ${letter.jenisSurat} berhasil disimpan. '
              'ID pengajuan ${letter.kodePengajuan}. '
              'Status awal: ${letter.statusLabel}.',
              textAlign: TextAlign.center,
              style: _body.copyWith(height: 1.6),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lihat Riwayat'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (openHistory == true) {
      _openHistory();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isReviewer) {
      return LetterHistoryPage(
        repository: _repository,
        viewerRole: _role,
        isStaffView: true,
        title: 'Pengajuan E-Surat Warga',
      );
    }

    if (!_canSubmit) {
      return LetterHistoryPage(
        repository: _repository,
        viewerRole: _role,
        isStaffView: false,
        title: 'Riwayat Pengajuan E-Surat',
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0.5,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
        ),
        title: Text(
          'Form Pengajuan E Surat',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat Pengajuan',
            onPressed: _openHistory,
            icon: const Icon(Icons.history_rounded, color: _muted),
          ),
          IconButton(
            tooltip: 'Bantuan',
            onPressed: _showHelp,
            icon: const Icon(Icons.help_outline_rounded, color: _muted),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProgress(),
                        const SizedBox(height: 18),
                        _buildApplicantCard(),
                        const SizedBox(height: 24),
                        _buildCategorySection(),
                        const SizedBox(height: 24),
                        _buildFormFields(),
                        const SizedBox(height: 22),
                        _buildInformationCard(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _buildBottomAction(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'LANGKAH 1 DARI 2',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: _primary,
                letterSpacing: 1,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: _surfaceHigh,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                'Estimasi: 2 Menit',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: _muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: const LinearProgressIndicator(
            value: 0.5,
            minHeight: 7,
            backgroundColor: _surfaceHigh,
            valueColor: AlwaysStoppedAnimation<Color>(_primary),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Data Permohonan Surat',
          style: _heading.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 4),
        Text(
          'Surat Pengantar RT / Surat Keterangan Warga Mandiri',
          style: _body.copyWith(fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildApplicantCard() {
    final status = widget.user['status']?.toString() ?? 'Aktif';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: _primary,
                size: 20,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'DATA PEMOHON TERVERIFIKASI',
                  style: GoogleFonts.inter(
                    color: _primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8F9DF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: GoogleFonts.inter(
                    color: const Color(0xFF005228),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFFE8FFF0),
                child: Text(
                  _initial,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _primary,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _heading.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Identitas mengikuti data akun terdaftar',
                      style: _body.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        _smallTag('Warga Terdaftar', _tertiary),
                        _smallTag('Data Akun', _muted),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _surfaceLow,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  color: _primary,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ALAMAT DOMISILI TERDAFTAR',
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: _muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _address,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pilih Kategori Surat',
                style: _heading.copyWith(fontSize: 16),
              ),
            ),
            Text(
              'WAJIB DIPILIH',
              style: GoogleFonts.inter(
                color: _primary,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Pilih jenis surat sesuai kebutuhan administrasi kamu.',
          style: _body.copyWith(fontSize: 10),
        ),
        const SizedBox(height: 12),
        if (_loadingTypes)
          _categoryStateCard(
            icon: Icons.hourglass_empty_rounded,
            title: 'Memuat jenis surat...',
          )
        else if (_typesError != null)
          _categoryStateCard(
            icon: Icons.cloud_off_rounded,
            title: 'Jenis surat belum dapat dimuat',
            description: _typesError,
            onRetry: _loadTypes,
          )
        else if (_types.isEmpty)
          _categoryStateCard(
            icon: Icons.description_outlined,
            title: 'Belum ada jenis surat tersedia',
            description: 'Silakan hubungi pengurus RT untuk informasi layanan.',
          )
        else
          for (var index = 0; index < _types.length; index++)
            _buildTypeTile(index),
      ],
    );
  }

  Widget _categoryStateCard({
    required IconData icon,
    required String title,
    String? description,
    VoidCallback? onRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE5EAE7)),
      ),
      child: Column(
        children: [
          Icon(icon, color: _muted, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 5),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 9,
                height: 1.5,
                color: _muted,
              ),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypeTile(int index) {
    final type = _types[index];
    final selected = _selectedType == index;
    final icon = _iconForType(index);

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: selected ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: () => setState(() => _selectedType = index),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: selected ? _primary : const Color(0xFFE5EAE7),
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: selected ? _primary : _surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: selected ? Colors.white : _muted,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.jenisSurat,
                        style: GoogleFonts.inter(
                          color: _ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        type.deskripsi,
                        style: GoogleFonts.inter(
                          color: _muted,
                          fontSize: 9,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: selected ? _primary : _surfaceHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: selected ? Colors.white : Colors.transparent,
                    size: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Keperluan / Alasan Pengajuan',
                style: _heading.copyWith(fontSize: 13),
              ),
            ),
            Text(
              'Min. 10 Karakter',
              style: GoogleFonts.inter(fontSize: 9, color: _muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _purposeController,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          style: GoogleFonts.inter(fontSize: 12, color: _ink),
          decoration: InputDecoration(
            hintText:
                'Contoh: Untuk persyaratan administrasi seleksi rekrutmen...',
            hintStyle: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE5EAE7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: _primary),
            ),
          ),
          validator: (value) {
            final purpose = value?.trim() ?? '';
            if (purpose.length < 10) {
              return 'Keperluan minimal 10 karakter.';
            }
            return null;
          },
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: Text(
                'No. WhatsApp Akun (Notifikasi Status)',
                style: _heading.copyWith(fontSize: 12),
              ),
            ),
            const Icon(Icons.lock_rounded, size: 14, color: _primary),
            const SizedBox(width: 3),
            Text(
              'Data Akun',
              style: GoogleFonts.inter(
                fontSize: 8,
                color: _primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _phoneController,
          readOnly: true,
          keyboardType: TextInputType.phone,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.phone_iphone_rounded,
              color: _primary,
            ),
            suffixIcon: const Icon(Icons.lock_outline_rounded, size: 16),
            hintText: '+62 8xx-xxxx-xxxx',
            hintStyle: GoogleFonts.inter(fontSize: 11),
            helperText: 'Mengikuti nomor akun terdaftar',
            helperStyle: GoogleFonts.inter(fontSize: 9, color: _muted),
            filled: true,
            fillColor: _surfaceLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE5EAE7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: _primary),
            ),
          ),
          validator: (value) {
            final phone = value?.trim() ?? '';
            if (phone.isEmpty || phone.length < 9) {
              return 'Nomor WhatsApp akun belum tersedia.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildInformationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFDDEEFF).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: const BoxDecoration(
              color: Color(0xFFCDE8FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_rounded,
              color: _tertiary,
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verifikasi Pengurus RT',
                  style: GoogleFonts.inter(
                    color: _tertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pengajuan akan diperiksa oleh Ketua RT. Status dapat '
                  'dipantau kapan saja di Riwayat Pengajuan. Bukti '
                  'pengajuan dalam PDF dapat diunduh dari detail; surat '
                  'resmi PDF + QR diterbitkan setelah disetujui Ketua RT.',
                  style: GoogleFonts.inter(
                    color: _muted,
                    fontSize: 10,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 49,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryContainer,
                    disabledBackgroundColor: _primary.withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _submitting
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Menyimpan Pengajuan...',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Ajukan Surat Pengantar',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    color: _primary,
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Data Anda dilindungi dan digunakan untuk pengajuan surat',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LetterHistoryPage extends StatefulWidget {
  const LetterHistoryPage({
    super.key,
    required this.repository,
    required this.viewerRole,
    this.title = 'Riwayat Pengajuan E-Surat',
    this.isStaffView = false,
  });

  final ELetterRepository repository;
  final String viewerRole;
  final String title;
  final bool isStaffView;

  @override
  State<LetterHistoryPage> createState() => _LetterHistoryPageState();
}

class _LetterHistoryPageState extends State<LetterHistoryPage> {
  late final GetLetterHistory _getHistory;
  late final UpdateLetterStatus _updateStatus;

  List<LetterRequest> _letters = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'SEMUA';
  String? _updatingId;

  bool get _canManageStatus => widget.viewerRole == 'KETUA_RT';

  List<LetterRequest> get _filteredLetters {
    if (_filter == 'SEMUA') return _letters;

    return _letters
        .where((letter) => letter.status == _filter)
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _getHistory = GetLetterHistory(widget.repository);
    _updateStatus = UpdateLetterStatus(widget.repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final letters = await _getHistory();

      if (!mounted) return;

      setState(() {
        _letters = letters;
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: _danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openDetail(LetterRequest letter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LetterDetailPage(
          letter: letter,
          viewerRole: widget.viewerRole,
        ),
      ),
    );
  }

  List<String> _nextStatuses(String status) {
    switch (status) {
      case 'PENDING':
        return const ['DIPROSES', 'SELESAI', 'DITOLAK'];
      case 'DIPROSES':
        return const ['SELESAI', 'DITOLAK'];
      default:
        return const [];
    }
  }

  Future<void> _changeStatus(LetterRequest letter) async {
    final options = _nextStatuses(letter.status);

    if (options.isEmpty) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DDD8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Ubah Status Pengajuan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${letter.jenisSurat} • ${letter.kodePengajuan}',
                style: GoogleFonts.inter(fontSize: 10, color: _muted),
              ),
              const SizedBox(height: 14),
              for (final status in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor:
                        _statusColor(status).withValues(alpha: 0.12),
                    child: Icon(
                      _statusIcon(status),
                      color: _statusColor(status),
                      size: 19,
                    ),
                  ),
                  title: Text(
                    _statusLabel(status),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  subtitle: Text(
                    _statusDescription(status),
                    style: GoogleFonts.inter(fontSize: 9, color: _muted),
                  ),
                  onTap: () => Navigator.pop(sheetContext, status),
                ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;

    setState(() => _updatingId = letter.id);

    try {
      await _updateStatus(letter.id, selected);

      if (!mounted) return;

      setState(() => _updatingId = null);
      _showMessage(
        'Status ${letter.kodePengajuan} diubah menjadi '
        '${_statusLabel(selected)}.',
      );
      await _load();
    } catch (error) {
      if (!mounted) return;

      setState(() => _updatingId = null);
      _showError(_errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.title,
          style: GoogleFonts.plusJakartaSans(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: _muted),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: _green,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Memuat pengajuan surat...',
              style: GoogleFonts.inter(fontSize: 10, color: _muted),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 42,
                color: Color(0xFFB54708),
              ),
              const SizedBox(height: 12),
              Text(
                'Pengajuan belum dapat dimuat',
                style: GoogleFonts.plusJakartaSans(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _error ?? 'Silakan coba lagi.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final letters = _filteredLetters;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.isStaffView)
            Container(
              padding: const EdgeInsets.all(13),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF8EF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBDEFD2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.groups_rounded, color: _green, size: 18),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _canManageStatus
                          ? 'Kamu dapat memeriksa dan mengubah status '
                              'pengajuan surat warga.'
                          : 'Kamu dapat memantau seluruh pengajuan surat '
                              'warga. Perubahan status dilakukan Ketua RT.',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: _primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _filterChip('Semua', 'SEMUA', _letters.length),
              for (final status in const [
                'PENDING',
                'DIPROSES',
                'SELESAI',
                'DITOLAK',
              ])
                _filterChip(
                  _statusLabel(status),
                  status,
                  _letters.where((letter) => letter.status == status).length,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (letters.isEmpty)
            _emptyState()
          else
            for (final letter in letters) ...[
              _buildLetterCard(letter),
              const SizedBox(height: 10),
            ],
          if (letters.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Tarik ke bawah untuk memperbarui data.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 9, color: _muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value, int count) {
    final selected = _filter == value;

    return Material(
      color: selected ? _green : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _filter = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? _green : const Color(0xFFE1E7E3),
            ),
          ),
          child: Text(
            '$label ($count)',
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _green,
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    final text = _filter == 'SEMUA'
        ? 'Pengajuan surat yang kamu buat akan muncul di sini.'
        : 'Tidak ada pengajuan dengan status ${_statusLabel(_filter)}.';

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.description_outlined,
            size: 48,
            color: _green,
          ),
          const SizedBox(height: 14),
          Text(
            'Belum Ada Pengajuan',
            style: GoogleFonts.plusJakartaSans(
              color: _ink,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLetterCard(LetterRequest letter) {
    final updating = _updatingId == letter.id;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _openDetail(letter),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8FFF0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.description_outlined,
                      color: _green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          letter.jenisSurat,
                          style: GoogleFonts.inter(
                            color: _ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${letter.kodePengajuan} • '
                          '${_formatDate(letter.createdAt)}',
                          style: GoogleFonts.inter(
                            color: _muted,
                            fontSize: 9,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _statusChip(letter.status),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _muted,
                  ),
                ],
              ),
              if (widget.isStaffView) ...[
                const SizedBox(height: 10),
                Text(
                  '${letter.namaPemohon ?? 'Warga'} • ${letter.alamatPemohon}',
                  style: GoogleFonts.inter(
                    color: _muted,
                    fontSize: 9,
                  ),
                ),
              ],
              if (!letter.isFinal && _canManageStatus) ...[
                const SizedBox(height: 11),
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: OutlinedButton.icon(
                    onPressed: updating ? null : () => _changeStatus(letter),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green,
                      side: const BorderSide(color: Color(0xFFBDEFD2)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: updating
                        ? const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: _green,
                            ),
                          )
                        : const Icon(Icons.edit_note_rounded, size: 16),
                    label: Text(
                      updating ? 'Menyimpan...' : 'Ubah Status',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LetterDetailPage extends StatefulWidget {
  const LetterDetailPage({
    super.key,
    required this.letter,
    required this.viewerRole,
    this.dataSource,
  });

  final LetterRequest letter;
  final String viewerRole;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final LetterRemoteDataSource? dataSource;

  @override
  State<LetterDetailPage> createState() => _LetterDetailPageState();
}

class _LetterDetailPageState extends State<LetterDetailPage> {
  late final LetterRemoteDataSource _dataSource;
  String? _downloading;

  LetterRequest get letter => widget.letter;

  @override
  void initState() {
    super.initState();
    _dataSource =
        widget.dataSource ?? LetterRemoteDataSource(DioClient.create());
  }

  Future<void> _downloadPdf({required bool official}) async {
    final kind = official ? 'resmi' : 'bukti';
    if (_downloading != null) return;

    setState(() => _downloading = kind);

    try {
      final bytes = official
          ? await _dataSource.downloadOfficialPdf(letter.id)
          : await _dataSource.downloadReceiptPdf(letter.id);

      if (!mounted) return;

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: official
                  ? '${letter.kodePengajuan}.pdf'
                  : 'bukti-${letter.kodePengajuan}.pdf',
              mimeType: 'application/pdf',
            ),
          ],
          subject: letter.jenisSurat,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_errorMessage(error))),
      );
    } finally {
      if (mounted) {
        setState(() => _downloading = null);
      }
    }
  }

  Widget _buildDocumentCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dokumen Surat',
            style: GoogleFonts.plusJakartaSans(
              color: _ink,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            letter.hasOfficialPdf
                ? 'Surat resmi PDF + QR Code sudah diterbitkan dan dapat diunduh.'
                : 'Surat resmi PDF + QR Code diterbitkan setelah pengajuan disetujui Ketua RT.',
            style: GoogleFonts.inter(
              color: _muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          if (letter.hasOfficialPdf)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _downloading == null
                    ? () => _downloadPdf(official: true)
                    : null,
                icon: _downloading == 'resmi'
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: Text(
                  _downloading == 'resmi'
                      ? 'Mengunduh...'
                      : 'Unduh Surat Resmi (PDF + QR)',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          if (letter.hasOfficialPdf) const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _downloading == null
                  ? () => _downloadPdf(official: false)
                  : null,
              icon: _downloading == 'bukti'
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(
                _downloading == 'bukti'
                    ? 'Mengunduh...'
                    : 'Unduh Bukti Pengajuan (PDF)',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                side: const BorderSide(color: _green),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Detail Pengajuan',
          style: GoogleFonts.plusJakartaSans(
            color: _ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(17),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.description_rounded,
                  size: 36,
                  color: _green,
                ),
                const SizedBox(height: 14),
                Text(
                  letter.jenisSurat,
                  style: GoogleFonts.plusJakartaSans(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${letter.kodePengajuan} • ID ${letter.id}',
                  style: GoogleFonts.inter(
                    color: _muted,
                    fontSize: 9,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                _statusChip(letter.status),
                const Divider(height: 28),
                _detailRow('Nama Pemohon', letter.namaPemohon ?? '-'),
                _detailRow('Alamat', letter.alamatPemohon),
                _detailRow(
                    'Tanggal Pengajuan', _formatDateTime(letter.createdAt)),
                _detailRow('WhatsApp', letter.noHpPemohon ?? '-'),
                _detailRow('Keperluan', letter.keperluan),
              ],
            ),
          ),
          const SizedBox(height: 17),
          _buildDocumentCard(),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tahapan Pengajuan',
                  style: GoogleFonts.plusJakartaSans(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 18),
                _timelineItem(
                  'Pengajuan Dibuat',
                  'Pengajuan tercatat pada ${_formatDateTime(letter.createdAt)}.',
                  true,
                  false,
                ),
                _timelineItem(
                  'Verifikasi Pengurus RT',
                  _verificationDescription(letter.status),
                  letter.status != 'PENDING',
                  false,
                ),
                if (letter.status == 'DITOLAK')
                  _timelineItem(
                    'Pengajuan Ditolak',
                    'Pengajuan tidak dapat dilanjutkan. Hubungi pengurus RT '
                        'untuk informasi lebih lanjut.',
                    true,
                    true,
                    color: _danger,
                    icon: Icons.close_rounded,
                  )
                else
                  _timelineItem(
                    'Penyelesaian',
                    letter.status == 'SELESAI'
                        ? 'Pengajuan telah diselesaikan oleh pengurus RT.'
                        : 'Menunggu penyelesaian pengajuan.',
                    letter.status == 'SELESAI',
                    true,
                  ),
                const SizedBox(height: 8),
                Text(
                  'Status diperbarui oleh Ketua RT melalui server SapuLidi. '
                  'Surat resmi PDF + QR Code dapat diunduh dari kartu '
                  'Dokumen Surat setelah pengajuan disetujui.',
                  style: GoogleFonts.inter(
                    color: _muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _verificationDescription(String status) {
    switch (status) {
      case 'DIPROSES':
        return 'Pengajuan sedang diproses oleh pengurus RT.';
      case 'SELESAI':
        return 'Pengajuan telah diverifikasi dan diselesaikan.';
      case 'DITOLAK':
        return 'Pengajuan ditolak oleh Ketua RT.';
      default:
        return 'Menunggu pemeriksaan pengurus RT.';
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              color: _muted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              color: _ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineItem(
    String title,
    String description,
    bool active,
    bool last, {
    Color color = _green,
    IconData icon = Icons.check_rounded,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 25,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: active ? color : const Color(0xFFE8EEE9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    active ? icon : Icons.more_horiz_rounded,
                    color: active ? Colors.white : _muted,
                    size: 13,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: const Color(0xFFE0E9E2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: GoogleFonts.inter(
                      color: _muted,
                      fontSize: 9,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _statusChip(String status) {
  final color = _statusColor(status);

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      _statusLabel(status),
      style: GoogleFonts.inter(
        color: color,
        fontSize: 9,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

Color _statusColor(String status) {
  switch (status) {
    case 'DIPROSES':
      return _tertiary;
    case 'SELESAI':
      return _green;
    case 'DITOLAK':
      return _danger;
    default:
      return const Color(0xFFB54708);
  }
}

IconData _statusIcon(String status) {
  switch (status) {
    case 'DIPROSES':
      return Icons.autorenew_rounded;
    case 'SELESAI':
      return Icons.check_circle_outline_rounded;
    case 'DITOLAK':
      return Icons.cancel_outlined;
    default:
      return Icons.hourglass_top_rounded;
  }
}

String _statusDescription(String status) {
  switch (status) {
    case 'DIPROSES':
      return 'Tandai pengajuan sedang ditangani pengurus.';
    case 'SELESAI':
      return 'Tandai pengajuan telah selesai diproses.';
    case 'DITOLAK':
      return 'Tandai pengajuan tidak dapat dilanjutkan.';
    default:
      return 'Kembalikan pengajuan ke antrean verifikasi.';
  }
}
