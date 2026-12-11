import '../entities/guest_report.dart';
import '../repositories/guest_book_repository.dart';

class SubmitGuestReport {
  const SubmitGuestReport(this._repository);

  final GuestBookRepository _repository;

  Future<GuestReport> call({
    required String namaTamu,
    required String nikTamu,
    required String hubungan,
    required DateTime tglMulai,
    required DateTime tglSelesai,
  }) {
    return _repository.submitGuestReport(
      namaTamu: namaTamu,
      nikTamu: nikTamu,
      hubungan: hubungan,
      tglMulai: tglMulai,
      tglSelesai: tglSelesai,
    );
  }
}
