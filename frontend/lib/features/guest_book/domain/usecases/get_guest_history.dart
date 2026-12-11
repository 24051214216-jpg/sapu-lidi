import '../entities/guest_report.dart';
import '../repositories/guest_book_repository.dart';

class GetGuestHistory {
  const GetGuestHistory(this._repository);

  final GuestBookRepository _repository;

  Future<List<GuestReport>> call({String? status}) {
    return _repository.getGuestHistory(status: status);
  }
}
