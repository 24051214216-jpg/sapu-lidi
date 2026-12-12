import '../datasources/agenda_remote_datasource.dart';
import '../../domain/entities/agenda.dart';
import '../../domain/repositories/agenda_repository.dart';

class AgendaRepositoryImpl implements AgendaRepository {
  AgendaRepositoryImpl(this._remoteDataSource);

  final AgendaRemoteDataSource _remoteDataSource;

  @override
  Future<List<AgendaEvent>> getEvents({
    String? status,
    bool? attendanceOpen,
  }) {
    return _remoteDataSource.getEvents(
      status: status,
      attendanceOpen: attendanceOpen,
    );
  }

  @override
  Future<AgendaEvent> getEvent(String id) {
    return _remoteDataSource.getEvent(id);
  }
}
