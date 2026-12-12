/// Koordinat target laporan SOS dan absensi.
class EmergencyCoordinates {
  const EmergencyCoordinates({
    required this.latitude,
    required this.longitude,
    this.isMocked = false,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;

  /// Laporan OS bahwa posisi berasal dari mock provider (Android).
  /// Di web platform selalu false dan tidak berarti lokasi pasti asli.
  final bool isMocked;

  /// Perkiraan akurasi horizontal dalam meter, bila tersedia.
  final double? accuracyMeters;

  bool get isValid =>
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180 &&
      latitude.isFinite &&
      longitude.isFinite;
}

/// Sumber koordinat yang dapat diganti saat pengujian.
typedef LocationFetcher = Future<EmergencyCoordinates> Function();

/// Kegagalan mengambil lokasi perangkat dengan pesan untuk pengguna.
class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}
