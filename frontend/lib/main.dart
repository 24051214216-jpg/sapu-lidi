import 'package:flutter/material.dart';

import 'core/storage/secure_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const SapuLidiApp());
}

class SapuLidiApp extends StatelessWidget {
  const SapuLidiApp({super.key, this.storage});

  /// Hanya dipakai pengujian untuk mengganti Secure Storage perangkat.
  final SecureStorage? storage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SapuLidi SuperApp RT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SplashPage(storage: storage),
    );
  }
}
