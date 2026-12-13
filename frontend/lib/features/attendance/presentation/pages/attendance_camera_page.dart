import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/dio_client.dart';
import '../../../emergency/data/datasources/device_location_datasource.dart';
import '../../../emergency/domain/entities/emergency_coordinates.dart';
import '../../data/datasources/attendance_remote_datasource.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../../domain/usecases/submit_attendance.dart';
import '../../../agenda/domain/entities/agenda.dart';
import 'attendance_success_page.dart';

/// Pengambil foto selfie yang dapat diganti saat pengujian.
typedef PhotoPicker = Future<XFile?> Function();

class AttendanceCameraPage extends StatefulWidget {
  const AttendanceCameraPage({
    super.key,
    required this.event,
    this.user = const {},
    this.repository,
    this.locationFetcher,
    this.photoPicker,
  });

  final AgendaEvent event;
  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final AttendanceRepository? repository;

  /// Dapat diisi saat pengujian untuk mengganti GPS perangkat.
  final LocationFetcher? locationFetcher;

  /// Dapat diisi saat pengujian untuk mengganti pemilih kamera.
  final PhotoPicker? photoPicker;

  @override
  State<AttendanceCameraPage> createState() => _AttendanceCameraPageState();
}

class _AttendanceCameraPageState extends State<AttendanceCameraPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);
  static const Color _red = Color(0xFFC62828);

  late final AttendanceRepository _repository;
  late final LocationFetcher _locationFetcher;
  late final PhotoPicker _photoPicker;

  Uint8List? _photoBytes;
  String? _photoName;
  EmergencyCoordinates? _coordinates;

  // Kamera depan langsung di dalam aplikasi (bukan aplikasi kamera
  // sistem yang membuka kamera belakang secara default).
  CameraController? _cameraController;
  bool _gettingPhoto = false;
  bool _gettingLocation = false;
  bool _submitting = false;
  String? _locationError;
  String? _submitError;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _canSubmit =>
      _role == 'WARGA' && widget.event.isAttendanceOpen && !_submitting;

  bool get _readyToSubmit =>
      _photoBytes != null && _coordinates != null && _canSubmit;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        AttendanceRepositoryImpl(
          AttendanceRemoteDataSource(DioClient.create()),
        );
    _locationFetcher =
        widget.locationFetcher ?? DeviceLocationDataSource().getCurrentLocation;
    _photoPicker = widget.photoPicker ?? _pickFromCamera;

    // Pada jalur produksi, siapkan kamera depan in-app. Bila penguji
    // menyuntikkan photoPicker, inisialisasi kamera dilewati.
    if (widget.photoPicker == null) {
      _initFrontCamera();
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initFrontCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) return;

      CameraDescription? front;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          front = camera;
          break;
        }
      }

      final controller = CameraController(
        front ?? cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
      });
    } catch (_) {
      // Kamera in-app tidak tersedia; tombol foto akan memakai
      // aplikasi kamera sistem sebagai fallback.
    }
  }

  Future<XFile?> _pickFromCamera() {
    return ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      // Resolusi dan kualitas tinggi agar wajah terekam tajam;
      // foto selfie JPEG pada ukuran ini tetap jauh di bawah
      // batas unggah server 5 MB.
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 95,
    );
  }

  Future<void> _takePhoto() async {
    if (_gettingPhoto || _submitting) return;

    setState(() {
      _gettingPhoto = true;
      _submitError = null;
    });

    try {
      XFile? photo;

      final controller = _cameraController;
      if (widget.photoPicker == null &&
          controller != null &&
          controller.value.isInitialized) {
        // Jalur produksi: tangkap dari pratinjau kamera depan in-app.
        photo = await controller.takePicture();
      } else {
        photo = await _photoPicker();
      }

      if (!mounted || photo == null) return;

      final capturedPhoto = photo;
      final bytes = await capturedPhoto.readAsBytes();

      if (!mounted) return;

      setState(() {
        _photoBytes = bytes;
        _photoName = capturedPhoto.name;
        _gettingPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _gettingPhoto = false;
      });

      _showMessage(
        kIsWeb
            ? 'Kamera tidak tersedia atau izin kamera ditolak browser. '
                'Izinkan akses kamera lalu coba lagi.'
            : 'Kamera tidak tersedia atau izin kamera ditolak. '
                'Izinkan akses kamera lalu coba lagi.',
        isError: true,
      );
    }
  }

  Future<void> _loadLocation() async {
    if (_gettingLocation || _submitting) return;

    setState(() {
      _gettingLocation = true;
      _locationError = null;
      _submitError = null;
    });

    try {
      final coordinates = await _locationFetcher();

      if (!mounted) return;

      setState(() {
        _coordinates = coordinates;
        _gettingLocation = false;
      });
    } on LocationException catch (error) {
      if (!mounted) return;

      setState(() {
        _coordinates = null;
        _locationError = error.message;
        _gettingLocation = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _coordinates = null;
        _locationError =
            'Lokasi perangkat tidak tersedia saat ini. Silakan coba lagi.';
        _gettingLocation = false;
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

      if (statusCode == 413) {
        return 'Ukuran foto melebihi batas 5 MB. Ambil foto ulang '
            'dengan kualitas lebih kecil.';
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

    return 'Absensi belum dapat dikirim. Silakan coba lagi.';
  }

  Future<void> _submit() async {
    if (!_readyToSubmit) return;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final attendance = await SubmitAttendance(_repository).call(
        eventId: widget.event.id,
        latitude: _coordinates!.latitude,
        longitude: _coordinates!.longitude,
        isMocked: _coordinates!.isMocked,
        photoBytes: _photoBytes!,
        photoFilename: _photoName ?? 'selfie.jpg',
      );

      if (!mounted) return;

      setState(() {
        _submitting = false;
      });

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AttendanceSuccessPage(
            attendance: attendance,
            user: widget.user,
            repository: _repository,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _submitError = _errorMessage(error);
      });
    }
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

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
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

  String _formatDateTime(DateTime? date) {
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

    String two(int value) => value.toString().padLeft(2, '0');

    return '${date.day} ${months[date.month - 1]} ${date.year}, '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;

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
          'Absensi Kegiatan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: _greenDark,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.judul,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${event.lokasi} • ${_formatDateTime(event.mulaiAt)}'
                  ' - ${_formatDateTime(event.selesaiAt)}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Validasi radius 100 meter dilakukan server. '
                  'Waktu absensi dicatat dari server.',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          if (!event.isAttendanceOpen) ...[
            const SizedBox(height: 12),
            _sectionCard(
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: _muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      event.status == 'BERLANGSUNG'
                          ? 'Absensi tidak dapat dibuka karena titik '
                              'lokasi kegiatan belum dicatat.'
                          : 'Absensi hanya dapat dilakukan saat '
                              'kegiatan sedang berlangsung.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.5,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_role != 'WARGA') ...[
            const SizedBox(height: 12),
            _sectionCard(
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: _muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hanya akun warga yang dapat melakukan absensi. '
                      'Akun pengurus dapat memantau riwayat absensi.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.5,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                  'Foto Selfie',
                  subtitle: 'Ambil foto langsung dari kamera perangkat. '
                      'Foto disimpan privat di server dan hanya dapat '
                      'dibuka melalui akun yang berwenang.',
                ),
                const SizedBox(height: 12),
                // Rasio pratinjau mengikuti rasio kamera aktif agar
                // bingkai yang dilihat pengguna sama dengan foto yang
                // tersimpan (tanpa letterbox/crop yang membingungkan).
                AspectRatio(
                  aspectRatio: (_cameraController != null &&
                          _cameraController!.value.isInitialized)
                      ? _cameraController!.value.aspectRatio
                      : 4 / 3,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F5F1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _photoBytes != null
                        ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                        : (_cameraController != null &&
                                _cameraController!.value.isInitialized)
                            ? FittedBox(
                                fit: BoxFit.cover,
                                child: SizedBox(
                                  width: _cameraController!.value.aspectRatio *
                                      1000,
                                  height: 1000,
                                  child: CameraPreview(_cameraController!),
                                ),
                              )
                            : const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.photo_camera_front_rounded,
                                      size: 42,
                                      color: _muted,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Belum ada foto selfie',
                                      style: TextStyle(color: _muted),
                                    ),
                                  ],
                                ),
                              ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: !_canSubmit || _gettingPhoto
                        ? null
                        : (_photoBytes == null ? _takePhoto : _takePhoto),
                    icon: _gettingPhoto
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.photo_camera_rounded, size: 18),
                    label: Text(
                      _photoBytes == null
                          ? 'Ambil Selfie dengan Kamera'
                          : 'Ganti Foto',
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
                if (kIsWeb) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Pada browser desktop, pemilih kamera dapat '
                    'menampilkan pilihan berkas. Pastikan foto yang '
                    'dipilih adalah selfie yang baru diambil, bukan '
                    'berkas lama.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.5,
                      color: _muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                  'Lokasi Perangkat',
                  subtitle: 'Koordinat diambil dari GPS perangkat dan '
                      'diverifikasi jaraknya di server (radius '
                      '100 meter dari titik kegiatan).',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed:
                        !_canSubmit || _gettingLocation ? null : _loadLocation,
                    icon: _gettingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(
                      _gettingLocation
                          ? 'Mengambil lokasi...'
                          : 'Ambil Lokasi GPS',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _greenDark,
                      side: const BorderSide(color: _green),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),
                if (_coordinates != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Koordinat: ${_coordinates!.latitude.toStringAsFixed(6)}, '
                    '${_coordinates!.longitude.toStringAsFixed(6)}'
                    '${_coordinates!.accuracyMeters != null ? ' • akurasi ±${_coordinates!.accuracyMeters!.toStringAsFixed(0)} m' : ''}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _text,
                    ),
                  ),
                  if (_coordinates!.isMocked) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Perangkat melaporkan lokasi mock GPS. '
                      'Status ini akan dicatat dan tampil sebagai '
                      'peringatan kepada petugas.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.5,
                        color: const Color(0xFFB7791F),
                      ),
                    ),
                  ],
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
                if (kIsWeb) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Di browser web, deteksi mock GPS tidak dapat '
                    'diandalkan; absennya flag mock tidak berarti '
                    'lokasi pasti asli.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.5,
                      color: _muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_submitError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF3C2BE)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: _red,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _submitError!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.5,
                        color: _red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _readyToSubmit ? _submit : null,
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.fact_check_rounded, size: 18),
              label:
                  Text(_submitting ? 'Mengirim absensi...' : 'Kirim Absensi'),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            !_readyToSubmit && _canSubmit
                ? 'Lengkapi foto selfie dan lokasi GPS terlebih dahulu.'
                : event.isAttendanceOpen
                    ? 'Kirim hanya bila kamu berada di lokasi kegiatan.'
                    : 'Absensi saat ini tidak dapat dilakukan.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 10, color: _muted),
          ),
        ],
      ),
    );
  }
}
