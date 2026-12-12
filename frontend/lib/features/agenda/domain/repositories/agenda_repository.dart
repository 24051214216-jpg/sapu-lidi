import '../entities/agenda.dart';

/// Kontrak akses data agenda kegiatan.
abstract class AgendaRepository {
  Future<List<AgendaEvent>> getEvents({
    String? status,
    bool? attendanceOpen,
  });

  Future<AgendaEvent> getEvent(String id);
}
