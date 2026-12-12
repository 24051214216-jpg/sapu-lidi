import '../entities/agenda.dart';
import '../repositories/agenda_repository.dart';

class GetAgendaDetail {
  const GetAgendaDetail(this._repository);

  final AgendaRepository _repository;

  Future<AgendaEvent> call(String id) {
    return _repository.getEvent(id);
  }
}
