import '../entities/guest_report.dart';
import '../repositories/guest_book_repository.dart';

class CheckoutGuest {
  const CheckoutGuest(this._repository);

  final GuestBookRepository _repository;

  Future<GuestReport> call(String guestId) {
    return _repository.checkoutGuest(guestId);
  }
}
