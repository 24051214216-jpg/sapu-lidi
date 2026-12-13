import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/device_location_datasource.dart';
import '../../data/datasources/emergency_remote_datasource.dart';
import '../../data/repositories/emergency_repository_impl.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/emergency_coordinates.dart';
import '../../domain/repositories/emergency_repository.dart';
import '../../domain/usecases/submit_emergency_report.dart';
import 'dispatch_status_page.dart';
import 'responder_dashboard_page.dart';

class SosPage extends StatefulWidget {
  const SosPage({
    super.key,
    this.user = const {},
    this.repository,
    this.locationFetcher,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final EmergencyRepository? repository;

  /// Dapat diisi saat pengujian untuk mengganti GPS perangkat.
  final LocationFetcher? locationFetcher;

  @override
  State<SosPage> createState() => _SosPageState();
}

class _Category {
  const _Category(this.title, this.description, this.icon, this.color);

  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

class _SosPageState extends State<SosPage> {
  static const Color _green = Color(0xFF107C41);
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _red = Color(0xFFC62828);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);

  static const List<_Category> _categories = [
    _Category(
      'Pos Ronda',
      'Gangguan keamanan, pencurian, dan kamtibmas.',
      Icons.security_rounded,
      Color(0xFF2676C9),
    ),
    _Category(
      'Damkar & Warga',
      'Kebakaran, asap, kebocoran gas, dan sejenisnya.',
      Icons.local_fire_department_rounded,
      Color(0xFFC62828),
    ),
    _Category(
      'Ambulans RW',
      'Keadaan darurat medis dan kebutuhan ambulans.',
      Icons.medical_services_rounded,
      Color(0xFF168B68),
    ),
    _Category(
      'Tim Reaksi Bencana',
      'Pohon roboh, kabel putus, dan genangan.',
      Icons.flood_rounded,
      Color(0xFFB7791F),
    ),
  ];

  Timer? _holdTimer;
  bool _isHolding = false;
  int _remainingSeconds = 3;
  int _selectedCategoryIndex = 0;

  late final EmergencyRepository _repository;
  late final LocationFetcher _locationFetcher;

  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();

  bool _gettingLocation = false;
  bool _submitting = false;
  String? _locationError;
  String? _coordinateError;
  String? _locationSource;

  List<EmergencyContact> _contacts = const [];
  bool _loadingContacts = true;
  String? _contactsError;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _canSubmit => _role == 'WARGA';

  bool get _isStaffViewer =>
      ['KETUA_RT', 'KOORDINATOR', 'PETUGAS_KEAMANAN'].contains(_role);

  String get _selectedCategory => _categories[_selectedCategoryIndex].title;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        EmergencyRepositoryImpl(
          EmergencyRemoteDataSource(DioClient.create()),
        );
    _locationFetcher =
        widget.locationFetcher ?? DeviceLocationDataSource().getCurrentLocation;
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() {
      _loadingContacts = true;
      _contactsError = null;
    });

    try {
      final contacts = await _repository.getContacts();

      if (!mounted) return;

      setState(() {
        _contacts = contacts;
        _loadingContacts = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _contacts = const [];
        _loadingContacts = false;
        _contactsError = _errorMessage(error);
      });
    }
  }

  Future<void> _launchContact(EmergencyContact contact, String mode) async {
    final digits = contact.noHp.replaceAll(RegExp(r'\D'), '');
    final international =
        digits.startsWith('0') ? '62${digits.substring(1)}' : digits;
    final url =
        mode == 'wa' ? 'https://wa.me/$international' : 'tel:${contact.noHp}';

    try {
      final launched = await launchUrlString(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showMessage(
          'Tidak ada aplikasi yang dapat membuka kontak ini. '
          'Nomor: ${contact.noHp}',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        'Tidak dapat membuka kontak. Nomor ${contact.nama}: ${contact.noHp}',
        isError: true,
      );
    }
  }

  void _showContactActions(EmergencyContact contact) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            contact.nama,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          content: Text(
            '${contact.roleLabel}\n${contact.noHp}',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _muted,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _launchContact(contact, 'tel');
              },
              icon: const Icon(Icons.call_rounded, size: 16),
              label: const Text('Telepon'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _launchContact(contact, 'wa');
              },
              icon: const Icon(Icons.chat_rounded, size: 16),
              label: const Text('WhatsApp'),
              style: FilledButton.styleFrom(backgroundColor: _red),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    if (_gettingLocation || _submitting) return;

    setState(() {
      _gettingLocation = true;
      _locationError = null;
      _coordinateError = null;
    });

    try {
      final coordinates = await _locationFetcher();

      if (!mounted) return;

      setState(() {
        _latitudeController.text = coordinates.latitude.toStringAsFixed(6);
        _longitudeController.text = coordinates.longitude.toStringAsFixed(6);
        _locationSource = 'GPS perangkat';
        _gettingLocation = false;
      });
    } on LocationException catch (error) {
      if (!mounted) return;

      setState(() {
        _locationError = error.message;
        _gettingLocation = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _locationError = 'Lokasi perangkat tidak tersedia saat ini. '
            'Isi koordinat secara manual.';
        _gettingLocation = false;
      });
    }
  }

  ({double latitude, double longitude})? _readManualCoordinates() {
    final latitudeText = _latitudeController.text.trim().replaceAll(',', '.');
    final longitudeText = _longitudeController.text.trim().replaceAll(',', '.');
    final latitude = double.tryParse(latitudeText);
    final longitude = double.tryParse(longitudeText);

    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      setState(() {
        _coordinateError =
            'Koordinat belum lengkap atau di luar rentang yang sah. '
            'Latitude harus -90 sampai 90 dan longitude -180 sampai 180.';
      });
      return null;
    }

    setState(() {
      _coordinateError = null;
    });

    return (latitude: latitude, longitude: longitude);
  }

  void _startHold() {
    if (_isHolding || _submitting || _gettingLocation) return;

    if (!_canSubmit) {
      _showMessage(
        'Akun pengurus tidak dapat mengirim SOS. '
        'Gunakan Dashboard Petugas untuk memantau laporan.',
        isError: true,
      );
      return;
    }

    _holdTimer?.cancel();

    setState(() {
      _isHolding = true;
      _remainingSeconds = 3;
    });

    _holdTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds <= 1) {
        timer.cancel();

        setState(() {
          _remainingSeconds = 0;
          _isHolding = false;
        });

        _showActivationConfirmation();
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  void _cancelHold() {
    if (!_isHolding) return;

    _holdTimer?.cancel();

    setState(() {
      _isHolding = false;
      _remainingSeconds = 3;
    });
  }

  Future<void> _showActivationConfirmation() async {
    final coordinates = _readManualCoordinates();

    if (coordinates == null) {
      _showMessage(
        'Lengkapi lokasi laporan terlebih dahulu.',
        isError: true,
      );
      setState(() {
        _remainingSeconds = 3;
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: _red,
            size: 42,
          ),
          title: Text(
            'Konfirmasi keadaan darurat',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Kirim laporan kategori "$_selectedCategory" '
            'pada koordinat (${coordinates.latitude.toStringAsFixed(5)}, '
            '${coordinates.longitude.toStringAsFixed(5)})?\n\n'
            'Laporan akan disimpan ke server dengan status awal '
            '"Menunggu". Aplikasi saat ini belum memiliki push '
            'notification, sehingga kiriman ini bukan jaminan '
            'petugas telah menerima bantuan.',
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.6,
              color: _muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Tidak, kembali'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, kirim SOS'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (confirmed == true) {
      await _submit(coordinates);
    } else {
      setState(() {
        _remainingSeconds = 3;
      });
    }
  }

  Future<void> _submit(
    ({double latitude, double longitude}) coordinates,
  ) async {
    if (_submitting) return;

    setState(() {
      _submitting = true;
    });

    try {
      final report = await SubmitEmergencyReport(_repository).call(
        kategori: _selectedCategory,
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
      );

      if (!mounted) return;

      setState(() {
        _submitting = false;
        _remainingSeconds = 3;
      });

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DispatchStatusPage(
            user: widget.user,
            repository: _repository,
            initialReport: report,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _remainingSeconds = 3;
      });

      _showMessage(_errorMessage(error), isError: true);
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

    return 'Laporan SOS belum dapat dikirim. Silakan coba lagi.';
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? _red : _greenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openMyReports() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DispatchStatusPage(
          user: widget.user,
          repository: _repository,
        ),
      ),
    );
  }

  void _openResponderDashboard() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResponderDashboardPage(
          user: widget.user,
          repository: _repository,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _text,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 1.5,
              color: _muted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _emergencyCategory(_Category category, int index) {
    final selected = _selectedCategoryIndex == index;

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: _submitting
          ? null
          : () => setState(() => _selectedCategoryIndex = index),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? category.color : _border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(category.icon, color: category.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category.description,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.4,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: selected ? category.color : _muted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactTile(EmergencyContact contact) {
    final IconData icon = switch (contact.role) {
      'PETUGAS_KEAMANAN' => Icons.security_rounded,
      'KETUA_RT' => Icons.shield_rounded,
      _ => Icons.groups_rounded,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _showContactActions(contact),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Icon(icon, color: _green, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.nama,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${contact.roleLabel} • ${contact.noHp}',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _contactsSection() {
    if (_loadingContacts) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Center(child: CircularProgressIndicator(color: _greenDark)),
      );
    }

    if (_contactsError != null) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: _red, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _contactsError!,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: _muted,
                  height: 1.5,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadContacts,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (_contacts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Text(
          'Kontak pengurus darurat belum tersedia dari server.',
          style: GoogleFonts.inter(fontSize: 11, color: _muted),
        ),
      );
    }

    return Column(
      children: [for (final contact in _contacts) _contactTile(contact)],
    );
  }

  InputDecoration _coordinateDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF7FAF8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _green),
      ),
    );
  }

  Widget _locationSection() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Lokasi Laporan',
            subtitle: 'Ambil lokasi dari GPS perangkat, atau isi koordinat '
                'secara manual bila izin/location tidak tersedia.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _gettingLocation || _submitting ? null : _loadLocation,
              icon: _gettingLocation
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                _gettingLocation ? 'Mengambil lokasi...' : 'Ambil Lokasi GPS',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _greenDark,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
          if (_locationSource != null) ...[
            const SizedBox(height: 8),
            Text(
              'Sumber lokasi: $_locationSource',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _green,
              ),
            ),
          ],
          if (_locationError != null) ...[
            const SizedBox(height: 8),
            Text(
              _locationError!,
              style: GoogleFonts.inter(
                fontSize: 11,
                height: 1.5,
                color: _red,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9.\-]'),
                    ),
                  ],
                  decoration: _coordinateDecoration(
                    'Latitude',
                    'Contoh: -7.335000',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9.\-]'),
                    ),
                  ],
                  decoration: _coordinateDecoration(
                    'Longitude',
                    'Contoh: 112.740000',
                  ),
                ),
              ),
            ],
          ),
          if (_coordinateError != null) ...[
            const SizedBox(height: 8),
            Text(
              _coordinateError!,
              style: GoogleFonts.inter(
                fontSize: 11,
                height: 1.5,
                color: _red,
              ),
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _greenDark),
        ),
        title: Text(
          'Tombol Siaga Darurat (SOS)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 17, 17, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              color: _greenDark,
              borderRadius: BorderRadius.circular(21),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shield_rounded,
                      color: Color(0xFF9BE7B5),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'SIAGA LINGKUNGAN 24 JAM',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: const Color(0xFFB9F2CC),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  'Butuh bantuan segera?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Gunakan tombol darurat untuk mengirim laporan '
                  'keadaan darurat lingkungan ke server.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    height: 1.6,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: 17),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFFB9F2CC),
                        size: 18,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Tekan dan tahan tombol SOS selama 3 detik.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          _locationSection(),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                Text(
                  'TEKAN DAN TAHAN UNTUK SOS',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 17),
                GestureDetector(
                  onLongPressStart: (_) => _startHold(),
                  onLongPressEnd: (_) => _cancelHold(),
                  child: Listener(
                    onPointerDown: (_) => _startHold(),
                    onPointerUp: (_) => _cancelHold(),
                    onPointerCancel: (_) => _cancelHold(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 154,
                      height: 154,
                      decoration: BoxDecoration(
                        color: _isHolding ? const Color(0xFF9D1717) : _red,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _red.withValues(alpha: 0.20),
                            blurRadius: _isHolding ? 8 : 22,
                            spreadRadius: _isHolding ? 1 : 5,
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFFFD8D8),
                          width: 5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.sos_rounded,
                            color: Colors.white,
                            size: 54,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _submitting
                                ? 'MENGIRIM...'
                                : _isHolding
                                    ? 'TAHAN $_remainingSeconds'
                                    : 'DARURAT',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _submitting
                      ? 'Laporan sedang dikirim ke server...'
                      : _isHolding
                          ? 'Tahan terus sampai hitungan selesai'
                          : 'Tekan dan tahan selama 3 detik',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _isHolding ? _red : _text,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Lepaskan tombol sebelum 3 detik untuk membatalkan.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          _sectionTitle(
            'Pusat Bantuan Darurat',
            subtitle: 'Pilih kategori bantuan sesuai kondisi darurat, '
                'lalu tahan tombol SOS.',
          ),
          const SizedBox(height: 11),
          for (var i = 0; i < _categories.length; i++) ...[
            _emergencyCategory(_categories[i], i),
            if (i != _categories.length - 1) const SizedBox(height: 9),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _submitting ? null : _openMyReports,
                  icon: const Icon(Icons.receipt_long_rounded, size: 17),
                  label:
                      Text(_isStaffViewer ? 'Laporan Masuk' : 'Laporan Saya'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _greenDark,
                    side: const BorderSide(color: _green),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
              if (_isStaffViewer) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _openResponderDashboard,
                    icon: const Icon(Icons.shield_rounded, size: 17),
                    label: const Text('Dashboard Petugas'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _greenDark,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          _sectionTitle(
            'Kontak Penting Lingkungan',
            subtitle:
                'Pengurus lingkungan dari data server. Ketuk kontak untuk '
                'menelepon atau chat WhatsApp.',
          ),
          const SizedBox(height: 11),
          _contactsSection(),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF2D9AC)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFB7791F),
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Jangan gunakan fitur darurat untuk uji coba tanpa '
                    'kebutuhan. Laporan disimpan ke server dengan status '
                    'awal Menunggu; aplikasi belum memiliki push '
                    'notification, WhatsApp, atau SMS untuk memberi tahu '
                    'petugas secara otomatis.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.5,
                      color: const Color(0xFF79551D),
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
}
