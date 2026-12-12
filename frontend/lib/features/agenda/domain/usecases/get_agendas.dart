import '../entities/agenda.dart';
import '../repositories/agenda_repository.dart';

class GetAgendas {
  const GetAgendas(this._repository);

  final AgendaRepository _repository;

  Future<List<AgendaEvent>> call({String? status, bool? attendanceOpen}) {
    return _repository.getEvents(
      status: status,
      attendanceOpen: attendanceOpen,
    );
  }
}
