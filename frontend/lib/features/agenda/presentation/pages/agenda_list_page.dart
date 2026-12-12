import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/agenda_remote_datasource.dart';
import '../../data/repositories/agenda_repository_impl.dart';
import '../../domain/entities/agenda.dart';
import '../../domain/repositories/agenda_repository.dart';
import '../../domain/usecases/get_agendas.dart';
import 'agenda_detail_page.dart';

class AgendaListPage extends StatefulWidget {
  const AgendaListPage({super.key, this.user = const {}, this.repository});

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final AgendaRepository? repository;

  @override
  State<AgendaListPage> createState() => _AgendaListPageState();
}

class _AgendaListPageState extends State<AgendaListPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);
  static const Color _red = Color(0xFFC62828);

  static const List<String?> _filterValues = [
    null,
    'AKAN_DATANG',
    'BERLANGSUNG',
    'SELESAI',
  ];

  static const List<String> _filterLabels = [
    'Semua',
    'Akan Datang',
    'Berlangsung',
    'Selesai',
  ];

  late final AgendaRepository _repository;
  late final GetAgendas _getAgendas;

  List<AgendaEvent> _events = const [];
  int _filterIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        AgendaRepositoryImpl(AgendaRemoteDataSource(DioClient.create()));
    _getAgendas = GetAgendas(_repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final events = await _getAgendas(status: _filterValues[_filterIndex]);

      if (!mounted) return;

      setState(() {
        _events = events;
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

    return 'Agenda belum dapat dimuat. Silakan coba lagi.';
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

  String _two(int value) => value.toString().padLeft(2, '0');

  Color _statusColor(String status) {
    switch (status) {
      case 'AKAN_DATANG':
        return const Color(0xFFB7791F);
      case 'BERLANGSUNG':
        return _green;
      case 'SELESAI':
        return const Color(0xFF3B5BA9);
      default:
        return _muted;
    }
  }

  Widget _eventCard(AgendaEvent event) {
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

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AgendaDetailPage(
              event: event,
              repository: _repository,
              user: widget.user,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              decoration: BoxDecoration(
                color: _statusColor(event.status).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(
                children: [
                  Text(
                    '${event.mulaiAt.day}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: _statusColor(event.status),
                    ),
                  ),
                  Text(
                    months[event.mulaiAt.month - 1],
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(event.status),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.judul,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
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
                          color: _statusColor(event.status)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          event.statusLabel.isEmpty
                              ? event.status
                              : event.statusLabel,
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: _statusColor(event.status),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${_formatDate(event.mulaiAt)} • '
                    '${_two(event.mulaiAt.hour)}:${_two(event.mulaiAt.minute)}'
                    '-${_two(event.selesaiAt.hour)}:${_two(event.selesaiAt.minute)}',
                    style: GoogleFonts.inter(fontSize: 11, color: _muted),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: _muted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          event.lokasi,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _muted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (event.isAttendanceOpen) ...[
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.fact_check_rounded,
                          size: 13,
                          color: _green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Lokasi tercatat — siap untuk absensi',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF084C27)),
            ),
          ),
        ],
      );
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _messageCard(
            icon: Icons.error_outline_rounded,
            iconColor: _red,
            message: _error!,
            showRetry: true,
          ),
        ],
      );
    }

    if (_events.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _messageCard(
            icon: Icons.event_busy_rounded,
            iconColor: _muted,
            message: _filterIndex == 0
                ? 'Belum ada kegiatan yang terjadwal.'
                : 'Tidak ada kegiatan dengan status ini.',
            showRetry: false,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
      children: [for (final event in _events) _eventCard(event)],
    );
  }

  Widget _messageCard({
    required IconData icon,
    required Color iconColor,
    required String message,
    required bool showRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 36),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.5,
              color: _text,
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _greenDark),
        ),
        title: Text(
          'Agenda Kegiatan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _greenDark),
            tooltip: 'Muat ulang agenda',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(17, 10, 17, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < _filterLabels.length; i++) ...[
                    ChoiceChip(
                      label: Text(_filterLabels[i]),
                      selected: _filterIndex == i,
                      selectedColor: _greenDark,
                      labelStyle: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _filterIndex == i ? Colors.white : _text,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _filterIndex = i;
                        });
                        _load();
                      },
                    ),
                    if (i != _filterLabels.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: _greenDark,
              onRefresh: _load,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }
}
