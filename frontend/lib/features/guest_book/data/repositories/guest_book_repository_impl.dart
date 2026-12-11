import '../datasources/guest_remote_datasource.dart';
import '../../domain/entities/guest_report.dart';
import '../../domain/repositories/guest_book_repository.dart';

class GuestBookRepositoryImpl implements GuestBookRepository {
  GuestBookRepositoryImpl(this._remoteDataSource);

  final GuestRemoteDataSource _remoteDataSource;

  @override
  Future<List<GuestReport>> getGuestHistory({String? status}) {
    return _remoteDataSource.getGuests(status: status);
  }

  @override
  Future<GuestReport> submitGuestReport({
    required String namaTamu,
    required String nikTamu,
    required String hubungan,
    required DateTime tglMulai,
    required DateTime tglSelesai,
  }) {
    return _remoteDataSource.createGuest(
      namaTamu: namaTamu,
      nikTamu: nikTamu,
      hubungan: hubungan,
      tglMulai: tglMulai,
      tglSelesai: tglSelesai,
    );
  }

  @override
  Future<GuestReport> checkoutGuest(String guestId) {
    return _remoteDataSource.checkoutGuest(guestId);
  }
}
