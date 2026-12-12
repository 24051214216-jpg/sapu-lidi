import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/agenda/domain/entities/agenda.dart';
import 'package:sapu_lidi/features/agenda/domain/repositories/agenda_repository.dart';
import 'package:sapu_lidi/features/agenda/presentation/pages/agenda_list_page.dart';

AgendaEvent _event({
  required String status,
  required String judul,
  bool withLocation = true,
  bool attendanceOpen = false,
}) {
  return AgendaEvent(
    id: '51111111-1111-4111-8111-111111111103',
    judul: judul,
    deskripsi: 'Deskripsi kegiatan.',
    lokasi: 'Lapangan RT 05',
    mulaiAt: DateTime(2026, 12, 17, 7),
    selesaiAt: DateTime(2026, 12, 17, 10),
    latitude: withLocation ? -6.1944 : null,
    longitude: withLocation ? 106.8229 : null,
    status: status,
    statusLabel: status == 'AKAN_DATANG'
        ? 'Akan Datang'
        : status == 'BERLANGSUNG'
            ? 'Berlangsung'
            : 'Selesai',
    isAttendanceOpen: attendanceOpen,
  );
}

class _FakeAgendaRepository implements AgendaRepository {
  final List<AgendaEvent> all = [
    _event(status: 'AKAN_DATANG', judul: 'Kerja Bakti Bulanan'),
    _event(
      status: 'BERLANGSUNG',
      judul: 'Kerja Bakti Hari Ini (Demo)',
      attendanceOpen: true,
    ),
  ];

  String? lastStatus;
  bool? lastAttendanceOpen;

  @override
  Future<List<AgendaEvent>> getEvents({
    String? status,
    bool? attendanceOpen,
  }) async {
    lastStatus = status;
    lastAttendanceOpen = attendanceOpen;

    var result = all;
    if (status != null) {
      result = result.where((event) => event.status == status).toList();
    }
    if (attendanceOpen == true) {
      result = result.where((event) => event.isAttendanceOpen).toList();
    }
    return result;
  }

  @override
  Future<AgendaEvent> getEvent(String id) async {
    return all.firstWhere((event) => event.id == id);
  }
}

Future<void> _pumpPage(
  WidgetTester tester,
  _FakeAgendaRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: AgendaListPage(
        user: const {'role': 'WARGA'},
        repository: repository,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('menampilkan daftar kegiatan dari repository', (tester) async {
    final repository = _FakeAgendaRepository();

    await _pumpPage(tester, repository);

    expect(find.text('Kerja Bakti Bulanan'), findsOneWidget);
    expect(find.text('Kerja Bakti Hari Ini (Demo)'), findsOneWidget);
    expect(find.text('Akan Datang'), findsWidgets);
    expect(find.textContaining('Lapangan RT 05'), findsWidgets);
  });

  testWidgets('chip Berlangsung memfilter lewat status BERLANGSUNG',
      (tester) async {
    final repository = _FakeAgendaRepository();

    await _pumpPage(tester, repository);

    // Chip ketiga (Semua, Akan Datang, Berlangsung, Selesai).
    await tester.tap(find.byType(ChoiceChip).at(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.lastStatus, 'BERLANGSUNG');
    expect(find.text('Kerja Bakti Hari Ini (Demo)'), findsOneWidget);
    expect(find.text('Kerja Bakti Bulanan'), findsNothing);
  });

  testWidgets('filter tanpa hasil menampilkan empty state', (tester) async {
    final repository = _FakeAgendaRepository();

    await _pumpPage(tester, repository);

    await tester.tap(find.byType(ChoiceChip).at(3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.lastStatus, 'SELESAI');
    expect(
      find.text('Tidak ada kegiatan dengan status ini.'),
      findsOneWidget,
    );
  });
}
