import '../../domain/entities/guest_report.dart';

/// Kontrak akses data buku tamu. Implementasi nyata ada di lapisan data.
abstract class GuestBookRepository {
  Future<List<GuestReport>> getGuestHistory({String? status});

  Future<GuestReport> submitGuestReport({
    required String namaTamu,
    required String nikTamu,
    required String hubungan,
    required DateTime tglMulai,
    required DateTime tglSelesai,
  });

  Future<GuestReport> checkoutGuest(String guestId);
}
