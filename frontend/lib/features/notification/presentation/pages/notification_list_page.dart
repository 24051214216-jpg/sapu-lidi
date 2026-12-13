import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/notification_remote_datasource.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/usecases/get_notifications.dart';
import '../../domain/usecases/mark_notification_read.dart';
import '../widgets/notification_tile.dart';

class NotificationListPage extends StatefulWidget {
  const NotificationListPage({super.key, this.repository});

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final NotificationRepository? repository;

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  static const Color _greenDark = Color(0xFF084C27);
  static const Color _green = Color(0xFF107C41);
  static const Color _background = Color(0xFFF4FBF6);
  static const Color _text = Color(0xFF17251C);
  static const Color _muted = Color(0xFF718078);
  static const Color _border = Color(0xFFDFEEE4);
  static const Color _red = Color(0xFFC62828);

  late final NotificationRepository _repository;
  late final GetNotifications _getNotifications;
  late final MarkNotificationRead _markRead;
  late final MarkAllNotificationsRead _markAllRead;

  List<AppNotification> _notifications = const [];
  bool _loading = true;
  String? _error;

  bool get _hasUnread => _notifications.any((n) => !n.isRead);

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        NotificationRepositoryImpl(
          NotificationRemoteDataSource(DioClient.create()),
        );
    _getNotifications = GetNotifications(_repository);
    _markRead = MarkNotificationRead(_repository);
    _markAllRead = MarkAllNotificationsRead(_repository);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final notifications = await _getNotifications(limit: 50);

      if (!mounted) return;

      setState(() {
        _notifications = notifications;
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

    return 'Notifikasi belum dapat dimuat. Silakan coba lagi.';
  }

  Future<void> _handleTap(AppNotification notification) async {
    if (notification.isRead) return;

    // Pembaruan optimistis lokal; kegagalan diselaraskan ulang dari server.
    setState(() {
      _notifications = [
        for (final item in _notifications)
          item.id == notification.id ? item.copyWith(isRead: true) : item,
      ];
    });

    try {
      await _markRead(notification.id);
    } catch (_) {
      if (!mounted) return;
      await _load();
    }
  }

  Future<void> _handleMarkAll() async {
    if (!_hasUnread) return;

    setState(() {
      _notifications = [
        for (final item in _notifications) item.copyWith(isRead: true),
      ];
    });

    try {
      await _markAllRead();
    } catch (_) {
      if (!mounted) return;
      await _load();
    }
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
            title: 'Notifikasi belum dapat dimuat',
            message: _error!,
            showRetry: true,
          ),
        ],
      );
    }

    if (_notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 24, 17, 28),
        children: [
          _messageCard(
            icon: Icons.notifications_none_rounded,
            iconColor: _green,
            title: 'Belum ada notifikasi',
            message: 'Pengumuman dan informasi untukmu akan muncul di sini.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 28),
      children: [
        for (final notification in _notifications) ...[
          NotificationTile(
            notification: notification,
            onTap: () => _handleTap(notification),
          ),
          const SizedBox(height: 10),
        ],
      ],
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
          'Notifikasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _greenDark,
          ),
        ),
        actions: [
          if (_hasUnread)
            IconButton(
              onPressed: _handleMarkAll,
              icon: const Icon(Icons.done_all_rounded, color: _greenDark),
              tooltip: 'Tandai semua dibaca',
            ),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _greenDark),
            tooltip: 'Muat ulang notifikasi',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _greenDark,
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }
}
