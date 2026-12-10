import 'package:sapu_lidi/core/storage/secure_storage.dart';

/// Secure Storage palsu agar widget test tidak bergantung pada plugin perangkat.
class FakeSecureStorage extends SecureStorage {
  FakeSecureStorage({
    this.token,
    Map<String, dynamic>? user,
  }) : user = user ?? <String, dynamic>{};

  String? token;
  Map<String, dynamic> user;

  @override
  Future<String?> getAccessToken() async => token;

  @override
  Future<Map<String, dynamic>> getUser() async => user;

  @override
  Future<void> saveUser(Map<String, dynamic> value) async {
    user = value;
  }

  @override
  Future<void> saveAccessToken(String value) async {
    token = value;
  }

  @override
  Future<void> deleteAccessToken() async {
    token = null;
  }

  @override
  Future<void> deleteUser() async {
    user = <String, dynamic>{};
  }

  @override
  Future<void> deleteSession() async {
    token = null;
    user = <String, dynamic>{};
  }
}

/// Profil contoh untuk pengujian sesi dan dashboard.
const Map<String, dynamic> demoUser = <String, dynamic>{
  'id': 'demo-1',
  'nama': 'Warga Demo',
  'noHp': '081200000001',
  'email': 'warga.demo@example.com',
  'emailVerified': true,
  'role': 'WARGA',
  'status': 'AKTIF',
  'blokRumah': 'A',
  'noRumah': '1',
};
