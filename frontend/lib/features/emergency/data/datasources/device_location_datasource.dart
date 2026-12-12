import 'package:geolocator/geolocator.dart';

import '../../domain/entities/emergency_coordinates.dart';

/// Mengambil koordinat perangkat melalui plugin geolocator.
///
/// Kegagalan izin atau layanan lokasi diterjemahkan menjadi
/// [LocationException] agar halaman dapat menawarkan input manual.
class DeviceLocationDataSource {
  Future<EmergencyCoordinates> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw const LocationException(
        'Layanan lokasi perangkat tidak aktif. '
        'Aktifkan GPS atau isi koordinat secara manual.',
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. '
        'Aktifkan izin lokasi di pengaturan aplikasi '
        'atau isi koordinat secara manual.',
      );
    }

    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Izin lokasi ditolak. Silakan izinkan akses lokasi '
        'atau isi koordinat secara manual.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final coordinates = EmergencyCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
        isMocked: position.isMocked,
        accuracyMeters: position.accuracy,
      );

      if (!coordinates.isValid) {
        throw const LocationException(
          'Koordinat dari perangkat tidak valid. '
          'Isi koordinat secara manual.',
        );
      }

      return coordinates;
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(
        'Lokasi perangkat tidak tersedia saat ini. '
        'Isi koordinat secara manual.',
      );
    }
  }
}
