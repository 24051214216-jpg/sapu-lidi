/// Koordinat target laporan SOS.
class EmergencyCoordinates {
  const EmergencyCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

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
