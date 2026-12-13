import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/finance_remote_datasource.dart';
import '../../data/models/finance_summary_model.dart';

/// Pengambil gambar bukti transfer; dapat diganti saat pengujian.
typedef BuktiPicker = Future<({Uint8List bytes, String filename})?> Function(
    ImageSource);

class FinancePage extends StatefulWidget {
  const FinancePage({
    super.key,
    required this.user,
    this.dataSource,
    this.buktiPicker,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final FinanceRemoteDataSource? dataSource;

  /// Dapat diisi saat pengujian untuk mengganti pemilih gambar.
  final BuktiPicker? buktiPicker;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  static const Color _green = Color(0xFF006130);
  static const Color _greenLight = Color(0xFF107C41);
  static const Color _background = Color(0xFFFAF8FF);
  static const Color _text = Color(0xFF131B2E);
  static const Color _muted = Color(0xFF667085);
  static const Color _line = Color(0xFFE7EAF2);
  static const Color _softGreen = Color(0xFFE8F8ED);
  static const Color _softBlue = Color(0xFFEAF3FF);
  static const String _demoQrisAsset = 'assets/images/qris_simulasi_demo.png';

  late final FinanceRemoteDataSource _financeDataSource;
  FinanceSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  List<PendingPayment> _pendingPayments = const [];
  bool _loadingPending = false;
  bool _downloadingPdf = false;

  Map<String, dynamic> get user => widget.user;

  String get _role => _userValue('role').isEmpty ? 'WARGA' : _userValue('role');

  bool get _isVerifier => _role == 'KETUA_RT' || _role == 'KOORDINATOR';

  /// Hanya warga yang boleh mengajukan pembayaran iuran (lihat
  /// `canSubmitPayment` di backend).
  bool get _canSubmitPayment => _role == 'WARGA';

  @override
  void initState() {
    super.initState();
    _financeDataSource =
        widget.dataSource ?? FinanceRemoteDataSource(DioClient.create());
    _loadSummary();
    if (_isVerifier) {
      _loadPendingPayments();
    }
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await _financeDataSource.getSummary();

      if (!mounted) return;

      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = _messageFromDioError(error);
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Data keuangan belum dapat dimuat. '
            'Periksa koneksi lalu coba lagi.';
      });
    }
  }

  String _messageFromDioError(DioException error) {
    final statusCode = error.response?.statusCode;
    final serverMessage = error.response?.data is Map
        ? (error.response?.data['message']?.toString())
        : null;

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

    return 'Data keuangan belum dapat dimuat. Silakan coba lagi.';
  }

  String _userValue(String key) {
    final value = user[key]?.toString().trim();

    if (value == null || value.isEmpty) {
      return '';
    }

    return value;
  }

  String get _residentName {
    return _userValue('nama').isEmpty ? 'Warga SapuLidi' : _userValue('nama');
  }

  String get _residentAddress {
    final parts = <String>[];

    final blok = _userValue('blokRumah');
    final rumah = _userValue('noRumah');
    final rt = _userValue('rt');
    final rw = _userValue('rw');

    if (blok.isNotEmpty) {
      parts.add('Blok $blok');
    }

    if (rumah.isNotEmpty) {
      parts.add('No. $rumah');
    }

    if (rt.isNotEmpty) {
      parts.add('RT $rt');
    }

    if (rw.isNotEmpty) {
      parts.add('RW $rw');
    }

    return parts.isEmpty ? 'Data alamat belum tersedia' : parts.join(' • ');
  }

  String get _communityLabel {
    final rt = _userValue('rt');
    final rw = _userValue('rw');

    if (rt.isEmpty && rw.isEmpty) {
      return 'GOTONG ROYONG WARGA';
    }

    final parts = <String>[];

    if (rt.isNotEmpty) {
      parts.add('RT $rt');
    }

    if (rw.isNotEmpty) {
      parts.add('RW $rw');
    }

    return 'GOTONG ROYONG ${parts.join(' / ')}';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.inter(fontSize: 12)),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  String _errorText(Object error) {
    if (error is DioException) {
      return _messageFromDioError(error);
    }

    final message = error.toString().replaceFirst('Exception: ', '').trim();
    if (message.isNotEmpty && message != 'Exception') return message;

    return 'Permintaan belum dapat diproses. Silakan coba lagi.';
  }

  Future<void> _loadPendingPayments() async {
    if (!_isVerifier) return;

    setState(() => _loadingPending = true);

    try {
      final pending = await _financeDataSource.getPendingPayments();

      if (!mounted) return;

      setState(() {
        _pendingPayments = pending;
        _loadingPending = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _pendingPayments = const [];
        _loadingPending = false;
      });
    }
  }

  Future<({Uint8List bytes, String filename})?> _pickBukti(
    ImageSource source,
  ) async {
    if (widget.buktiPicker != null) {
      return widget.buktiPicker!(source);
    }

    final image = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );

    if (image == null) return null;

    return (bytes: await image.readAsBytes(), filename: image.name);
  }

  void _openUploadSheet(InvoiceSummary invoice) {
    Uint8List? buktiBytes;
    String? buktiFilename;
    var submitting = false;
    String? sheetError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                  Text(
                    'Upload Bukti Transfer',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: _text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tagihan ${invoice.periode} • ${_formatRupiah(invoice.totalTagihan)}',
                    style: GoogleFonts.inter(fontSize: 11, color: _muted),
                  ),
                  const SizedBox(height: 14),
                  if (buktiBytes == null) ...[
                    Text(
                      'Pilih foto bukti transfer dari galeri atau kamera. '
                      'Pembayaran harus sebesar total tagihan.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.5,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: submitting
                                ? null
                                : () async {
                                    final picked = await _pickBukti(
                                      ImageSource.gallery,
                                    );
                                    if (!mounted || picked == null) return;
                                    setSheetState(() {
                                      buktiBytes = picked.bytes;
                                      buktiFilename = picked.filename;
                                      sheetError = null;
                                    });
                                  },
                            icon: const Icon(Icons.photo_library_rounded),
                            label: const Text('Galeri'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: submitting
                                ? null
                                : () async {
                                    final picked = await _pickBukti(
                                      ImageSource.camera,
                                    );
                                    if (!mounted || picked == null) return;
                                    setSheetState(() {
                                      buktiBytes = picked.bytes;
                                      buktiFilename = picked.filename;
                                      sheetError = null;
                                    });
                                  },
                            icon: const Icon(Icons.photo_camera_rounded),
                            label: const Text('Kamera'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        buktiBytes!,
                        height: 190,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      buktiFilename ?? 'Bukti transfer',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: _muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    TextButton.icon(
                      onPressed: submitting
                          ? null
                          : () => setSheetState(() {
                                buktiBytes = null;
                                buktiFilename = null;
                              }),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Ganti gambar'),
                    ),
                  ],
                  if (sheetError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      sheetError!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFFB42318),
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (buktiBytes == null || submitting)
                          ? null
                          : () async {
                              setSheetState(() {
                                submitting = true;
                                sheetError = null;
                              });

                              try {
                                await _financeDataSource.submitPayment(
                                  invoiceId: invoice.id,
                                  jumlah: invoice.totalTagihan,
                                  buktiBytes: buktiBytes!,
                                  buktiFilename:
                                      buktiFilename ?? 'bukti-transfer.jpg',
                                );

                                if (!mounted) return;
                                if (!sheetContext.mounted) return;

                                Navigator.pop(sheetContext);
                                _showMessage(
                                  'Pembayaran berhasil diajukan. '
                                  'Status tagihan menunggu verifikasi pengurus.',
                                );
                                await _loadSummary();
                              } catch (error) {
                                if (!mounted) return;
                                setSheetState(() {
                                  submitting = false;
                                  sheetError = _errorText(error);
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
                        submitting ? 'Mengirim...' : 'Kirim Pembayaran',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openInvoiceDetail(InvoiceSummary invoice) {
    final relatedPayments = (_summary?.pembayaran ?? const <PaymentSummary>[])
        .where((payment) => payment.invoiceId == invoice.id)
        .toList(growable: false);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.92,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                    children: [
                      Expanded(
                        child: Text(
                          'Detail Tagihan',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: _text,
                          ),
                        ),
                      ),
                      _statusChip(
                        label: invoice.statusLabel,
                        color: _invoiceChipColor(invoice.status),
                        textColor: _invoiceChipTextColor(invoice.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _detailLine('Periode', invoice.periode),
                  _detailLine(
                    'Total tagihan',
                    _formatRupiah(invoice.totalTagihan),
                  ),
                  _detailLine('Status', invoice.statusLabel),
                  if (relatedPayments.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Pembayaran terkait',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final payment in relatedPayments)
                      Text(
                        '${_formatRupiah(payment.jumlah)} • ${payment.statusLabel}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: _muted,
                        ),
                      ),
                  ],
                  if (invoice.status == 'BELUM_BAYAR' && _canSubmitPayment) ...[
                    const SizedBox(height: 16),
                    _buildDemoQrisSection(invoice),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _openUploadSheet(invoice);
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: const Text('Bayar Tagihan Ini'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Informasi QRIS simulasi khusus demonstrasi.
  ///
  /// Bagian ini hanya ilustrasi visual. Widget ini tidak memanggil payment
  /// gateway, tidak membuat Payment, dan tidak mengubah status Invoice atau
  /// saldo CashLedger.
  Widget _buildDemoQrisSection(InvoiceSummary invoice) {
    return Container(
      key: const Key('demo-qris-section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: _softGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 19,
                  color: _green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pembayaran melalui QRIS',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'QRIS (Simulasi)',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _line),
              ),
              child: Image.asset(
                _demoQrisAsset,
                width: 176,
                height: 176,
                fit: BoxFit.contain,
                semanticLabel: 'Ilustrasi QRIS simulasi demo',
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'RT 04 / RW 07 Sukamaju (Demo)',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Metode pembayaran: QRIS (Simulasi)',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: _softGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  'Nominal tagihan',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatRupiah(invoice.totalTagihan),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _green,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF5C6C6)),
            ),
            child: Text(
              'QRIS DEMO — TIDAK DAPAT DIGUNAKAN UNTUK TRANSAKSI NYATA',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFB42318),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 11, color: _muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadCashPdf() async {
    if (_downloadingPdf) return;

    setState(() => _downloadingPdf = true);

    try {
      final bytes = await _financeDataSource.downloadCashReportPdf();

      if (!mounted) return;

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: 'laporan-kas-sapulidi.pdf',
              mimeType: 'application/pdf',
            ),
          ],
          subject: 'Laporan Kas SapuLidi',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorText(error));
    } finally {
      if (mounted) {
        setState(() => _downloadingPdf = false);
      }
    }
  }

  Future<void> _launchContact(FinanceContact contact, String mode) async {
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
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        'Tidak dapat membuka kontak. Nomor ${contact.nama}: ${contact.noHp}',
      );
    }
  }

  Future<void> _showContacts() async {
    List<FinanceContact> contacts;

    try {
      contacts = await _financeDataSource.getContacts();
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorText(error));
      return;
    }

    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Kontak Pengurus Keuangan',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          content: contacts.isEmpty
              ? Text(
                  'Kontak pengurus belum tersedia dari server.',
                  style: GoogleFonts.inter(fontSize: 12, color: _muted),
                )
              : SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final contact in contacts)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: _softGreen,
                            child: Icon(
                              Icons.person_rounded,
                              color: _green,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            contact.nama,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                          subtitle: Text(
                            '${contact.roleLabel} • ${contact.noHp}',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _muted,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: _muted,
                          ),
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _showContactActions(contact);
                          },
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showContactActions(FinanceContact contact) {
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
            style: GoogleFonts.inter(fontSize: 12, color: _muted, height: 1.5),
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
              style: FilledButton.styleFrom(backgroundColor: _green),
            ),
          ],
        );
      },
    );
  }

  void _openPendingDetail(PendingPayment payment) {
    var deciding = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                    Text(
                      'Verifikasi Pembayaran',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _detailLine(
                      'Pembayar',
                      '${payment.namaPembayar ?? 'Warga'}'
                          '${payment.blokRumah != null ? ' • Blok ${payment.blokRumah}' : ''}'
                          '${payment.noRumah != null ? ' No. ${payment.noRumah}' : ''}',
                    ),
                    _detailLine('Periode', payment.periode),
                    _detailLine('Jumlah', _formatRupiah(payment.jumlah)),
                    const SizedBox(height: 12),
                    Text(
                      'Bukti transfer',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<Uint8List>(
                      future: _financeDataSource.getProofBytes(payment.id),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: _green,
                              ),
                            ),
                          );
                        }

                        if (snapshot.hasError || snapshot.data == null) {
                          return Text(
                            'Bukti transfer belum dapat dimuat.',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _muted,
                            ),
                          );
                        }

                        return ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            snapshot.data!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: deciding
                                ? null
                                : () async {
                                    setSheetState(() => deciding = true);
                                    try {
                                      await _financeDataSource.verifyPayment(
                                        payment.id,
                                        'DITOLAK',
                                      );

                                      if (!mounted) return;
                                      if (!sheetContext.mounted) return;

                                      Navigator.pop(sheetContext);
                                      _showMessage(
                                        'Pembayaran ditolak. Tagihan warga '
                                        'kembali berstatus belum dibayar.',
                                      );
                                      await _loadSummary();
                                      await _loadPendingPayments();
                                    } catch (error) {
                                      if (!mounted) return;
                                      setSheetState(() => deciding = false);
                                      _showMessage(_errorText(error));
                                    }
                                  },
                            icon: const Icon(
                              Icons.block_rounded,
                              size: 16,
                              color: Color(0xFFB42318),
                            ),
                            label: const Text(
                              'Tolak',
                              style: TextStyle(color: Color(0xFFB42318)),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFFB42318),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: deciding
                                ? null
                                : () async {
                                    setSheetState(() => deciding = true);
                                    try {
                                      await _financeDataSource.verifyPayment(
                                        payment.id,
                                        'DITERIMA',
                                      );

                                      if (!mounted) return;
                                      if (!sheetContext.mounted) return;

                                      Navigator.pop(sheetContext);
                                      _showMessage(
                                        'Pembayaran diterima. Tagihan '
                                        'warga lunas dan kas bertambah.',
                                      );
                                      await _loadSummary();
                                      await _loadPendingPayments();
                                    } catch (error) {
                                      if (!mounted) return;
                                      setSheetState(() => deciding = false);
                                      _showMessage(_errorText(error));
                                    }
                                  },
                            icon: deciding
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 16),
                            label: const Text('Terima'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPendingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Verifikasi Pembayaran',
                  style: _sectionTitle,
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang antrean',
                onPressed: _loadingPending ? null : _loadPendingPayments,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: _cardDecoration(radius: 18),
          child: _loadingPending
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: CircularProgressIndicator(color: _green),
                  ),
                )
              : _pendingPayments.isEmpty
                  ? _emptyInformation(
                      icon: Icons.verified_user_rounded,
                      title: 'Tidak ada pembayaran menunggu',
                      description: 'Pengajuan bukti transfer dari warga akan '
                          'muncul di sini untuk diverifikasi.',
                    )
                  : Column(
                      children: [
                        for (final payment in _pendingPayments)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _openPendingDetail(payment),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8F9FC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _line),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.pending_actions_rounded,
                                      color: Color(0xFF966000),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            payment.namaPembayar ?? 'Warga',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: _text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Iuran ${payment.periode} • '
                                            '${_formatRupiah(payment.jumlah)}',
                                            style: GoogleFonts.inter(
                                              fontSize: 10,
                                              color: _muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: _muted,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration({
    double radius = 22,
  }) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _line.withValues(alpha: 0.75)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF17251C).withValues(alpha: 0.055),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  TextStyle get _sectionTitle => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _text,
      );

  TextStyle get _bodyStyle => GoogleFonts.inter(
        fontSize: 11,
        height: 1.5,
        color: _muted,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _background,
      child: RefreshIndicator(
        color: _green,
        onRefresh: _loadSummary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 14, 13, 28),
          children: [
            _buildCommunityCard(),
            const SizedBox(height: 15),
            if (_isLoading)
              _buildLoadingCard()
            else if (_errorMessage != null)
              _buildErrorCard()
            else ...[
              _buildBillCard(context),
              const SizedBox(height: 15),
              _buildCashTransparencyCard(context),
              if (_isVerifier) ...[
                const SizedBox(height: 17),
                _buildPendingSection(),
              ],
              const SizedBox(height: 17),
              _buildPaymentHistory(),
            ],
            const SizedBox(height: 17),
            _buildHelpCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: _green,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Memuat data keuangan...',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: Color(0xFFB54708),
            size: 32,
          ),
          const SizedBox(height: 9),
          Text(
            'Data keuangan belum tersedia',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _errorMessage ?? 'Silakan coba lagi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              height: 1.5,
              color: _muted,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadSummary,
            style: OutlinedButton.styleFrom(
              foregroundColor: _green,
              side: const BorderSide(color: _green),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(
              'Coba lagi',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatRupiah(num value) {
    final digits = value.round().abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final sign = value < 0 ? '-' : '';
    return '${sign}Rp $buffer';
  }

  // ============================================================
  // KARTU INFORMASI WARGA
  // ============================================================

  Widget _buildCommunityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF006130),
            Color(0xFF107C41),
            Color(0xFF26975B),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF96F7AF),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _communityLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: const Color(0xFFB6FFC5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Iuran Tepat Waktu, Warga Tenang',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Warga: $_residentName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: const Color(0xFFD9FBE3),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _residentAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: const Color(0xFFD9FBE3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 67,
            height: 67,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              size: 36,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TAGIHAN DAN RINCIAN IURAN
  // ============================================================

  Widget _buildBillCard(BuildContext context) {
    final summary = _summary;
    final aktif = summary?.tagihanAktif;
    final tagihan = summary?.tagihan ?? const <InvoiceSummary>[];
    final rekeningKas =
        summary?.rekeningKas ?? const CashAccountInfo.unavailable();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(radius: 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 19,
                color: _muted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Periode Tagihan',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      aktif?.periode ?? 'Tidak ada tagihan aktif',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                  ],
                ),
              ),
              if (aktif != null)
                _statusChip(
                  label: aktif.statusLabel,
                  color: _invoiceChipColor(aktif.status),
                  textColor: _invoiceChipTextColor(aktif.status),
                )
              else
                _statusChip(
                  label: 'Lunas semua',
                  color: const Color(0xFFE8F8ED),
                  textColor: const Color(0xFF0B7A3B),
                ),
            ],
          ),
          const SizedBox(height: 15),

          // Total kewajiban.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total Kewajiban Iuran',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: _muted,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${tagihan.length} tagihan tercatat',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          color: _green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  aktif == null
                      ? _formatRupiah(0)
                      : _formatRupiah(aktif.totalTagihan),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  aktif == null
                      ? 'Semua tagihan iuran sudah lunas.'
                      : 'Tagihan ${aktif.periode} • ${aktif.statusLabel}',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Rincian iuran.
          Text(
            'Rincian Iuran',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 9),
          if (tagihan.isEmpty)
            _emptyInformation(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada tagihan iuran',
              description: 'Tagihan akan muncul di sini setelah pengurus '
                  'keuangan menerbitkannya.',
            )
          else
            ...tagihan.take(3).map(
                  (invoice) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: _invoiceRow(invoice),
                  ),
                ),
          const SizedBox(height: 7),

          // Rekening resmi.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFFE1E6F5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_rounded,
                      color: _green,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Rekening Resmi Kas RT',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                    ),
                    _statusChip(
                      label: rekeningKas.available
                          ? (rekeningKas.isDemo ? 'Demo' : 'Tersedia')
                          : 'Belum tersedia',
                      color: rekeningKas.available
                          ? _softGreen
                          : const Color(0xFFE1E9F2),
                      textColor: rekeningKas.available ? _green : _muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: rekeningKas.available
                      ? Row(
                          children: [
                            const Icon(
                              Icons.account_balance_rounded,
                              color: _green,
                              size: 18,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${rekeningKas.bankName} • ${rekeningKas.accountNumber}',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _text,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    rekeningKas.accountName!,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: _muted,
                                    ),
                                  ),
                                  if (rekeningKas.isDemo) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Akun simulasi demo — jangan transfer nyata.',
                                      style: GoogleFonts.inter(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFFB42318),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              color: _muted,
                              size: 18,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Informasi rekening',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      color: _muted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Belum tersedia',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _text,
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
          ),
          if (_canSubmitPayment) ...[
            const SizedBox(height: 13),

            // Tombol unggah bukti transfer.
            SizedBox(
              width: double.infinity,
              height: 43,
              child: FilledButton.icon(
                onPressed: () {
                  final aktif = _summary?.tagihanAktif;

                  if (aktif == null) {
                    _showMessage('Semua tagihan iuran sudah lunas.');
                    return;
                  }

                  if (aktif.status == 'MENUNGGU_VERIFIKASI') {
                    _showMessage(
                      'Pembayaran ${aktif.periode} sedang menunggu '
                      'verifikasi pengurus.',
                    );
                    return;
                  }

                  if (aktif.status != 'BELUM_BAYAR') {
                    _showMessage(
                      'Tagihan ${aktif.periode} berstatus ${aktif.statusLabel}.',
                    );
                    return;
                  }

                  _openUploadSheet(aktif);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                icon: const Icon(
                  Icons.upload_file_rounded,
                  size: 17,
                ),
                label: Text(
                  'Upload Bukti Transfer Manual',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // TRANSPARANSI KAS RT
  // ============================================================

  Widget _buildCashTransparencyCard(BuildContext context) {
    final kas = _summary?.kas;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF2678B9),
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transparansi Kas RT',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Ringkasan pemasukan dan pengeluaran lingkungan',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
              _statusChip(
                label: 'Kas RT',
                color: const Color(0xFFEAF3FF),
                textColor: const Color(0xFF2678B9),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _cashMetric(
                  icon: Icons.south_rounded,
                  label: 'Masuk',
                  value: kas == null ? '-' : _formatRupiah(kas.totalMasuk),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _cashMetric(
                  icon: Icons.north_rounded,
                  label: 'Keluar',
                  value: kas == null ? '-' : _formatRupiah(kas.totalKeluar),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),

          // Saldo kas lingkungan.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: _green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Kas Lingkungan',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        kas == null
                            ? 'Data kas belum tersedia.'
                            : _formatRupiah(kas.saldo),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton.icon(
              onPressed: _downloadingPdf ? null : _downloadCashPdf,
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                backgroundColor: const Color(0xFFF7F8FF),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.download_for_offline_outlined,
                size: 17,
              ),
              label: Text(
                _downloadingPdf
                    ? 'Menyiapkan PDF...'
                    : 'Unduh PDF Laporan Kas RT',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cashMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2FF),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: _green,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RIWAYAT PEMBAYARAN
  // ============================================================

  Widget _buildPaymentHistory() {
    final pembayaran = _summary?.pembayaran ?? const <PaymentSummary>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat Pembayaran',
                  style: _sectionTitle,
                ),
              ),
              Text(
                '${pembayaran.length} transaksi',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  color: _green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: _cardDecoration(radius: 18),
          child: pembayaran.isEmpty
              ? _emptyInformation(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada pembayaran',
                  description: 'Riwayat pembayaran iuran akan muncul di sini '
                      'setelah kamu mengirim bukti transfer.',
                )
              : Column(
                  children: pembayaran
                      .map(
                        (payment) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _paymentRow(payment),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
      ],
    );
  }

  Widget _invoiceRow(InvoiceSummary invoice) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openInvoiceDetail(invoice),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 16,
              color: _green,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                invoice.periode,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _text,
                ),
              ),
            ),
            Text(
              _formatRupiah(invoice.totalTagihan),
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
            const SizedBox(width: 8),
            _statusChip(
              label: invoice.statusLabel,
              color: _invoiceChipColor(invoice.status),
              textColor: _invoiceChipTextColor(invoice.status),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentRow(PaymentSummary payment) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 33,
            height: 33,
            decoration: const BoxDecoration(
              color: _softGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.payments_rounded,
              size: 17,
              color: _greenLight,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Iuran ${payment.periode}',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payment.statusLabel,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatRupiah(payment.jumlah),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ],
      ),
    );
  }

  Color _invoiceChipColor(String status) {
    switch (status) {
      case 'LUNAS':
        return const Color(0xFFE8F8ED);
      case 'MENUNGGU_VERIFIKASI':
        return const Color(0xFFFFF3DB);
      default:
        return const Color(0xFFFDECEC);
    }
  }

  Color _invoiceChipTextColor(String status) {
    switch (status) {
      case 'LUNAS':
        return const Color(0xFF0B7A3B);
      case 'MENUNGGU_VERIFIKASI':
        return const Color(0xFF966000);
      default:
        return const Color(0xFFB42318);
    }
  }

  // ============================================================
  // BANTUAN PENGURUS KEUANGAN
  // ============================================================

  Widget _buildHelpCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2FF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BUTUH BANTUAN?',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: const Color(0xFF2678B9),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hubungi Pengurus Keuangan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Konsultasikan kendala pembayaran atau informasi '
                  'iuran lingkungan.',
                  style: _bodyStyle,
                ),
                const SizedBox(height: 11),
                OutlinedButton.icon(
                  onPressed: _showContacts,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _text,
                    backgroundColor: Colors.white,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(
                    Icons.chat_outlined,
                    size: 15,
                    color: _green,
                  ),
                  label: Text(
                    'Chat Pengurus Keuangan',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 62,
            height: 75,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: _green,
              size: 39,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KOMPONEN BANTU
  // ============================================================

  Widget _statusChip({
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 8,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _emptyInformation({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _line,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: const BoxDecoration(
              color: _softGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: _greenLight,
              size: 20,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 4),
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
      ),
    );
  }
}
