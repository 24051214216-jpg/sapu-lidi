import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sapu_lidi/features/aspiration/domain/entities/aspiration.dart';
import 'package:sapu_lidi/features/aspiration/domain/repositories/aspiration_repository.dart';
import 'package:sapu_lidi/features/aspiration/presentation/pages/aspirasi_page.dart';

Aspiration _aspiration({
  String id = '91111111-1111-4111-8111-111111111101',
  String judul = 'Penambahan Titik Lampu Jalan LED',
  String isi = 'Gang 3 cukup gelap saat malam hari dan rawan bagi warga.',
  String kategori = 'Fasilitas Umum',
  String status = 'DIAJUKAN',
  int supportCount = 2,
  bool viewerSupported = false,
  String userId = '11111111-1111-4111-8111-111111111111',
}) {
  return Aspiration(
    id: id,
    userId: userId,
    judul: judul,
    isi: isi,
    kategori: kategori,
    status: status,
    statusLabel: status == 'DIAJUKAN'
        ? 'Ditinjau Pengurus'
        : status == 'DIPROSES'
            ? 'Sedang Dikerjakan'
            : 'Selesai Terealisasi',
    namaPengaju: 'Budi Santoso (Demo)',
    blokRumah: 'A',
    noRumah: '1',
    supportCount: supportCount,
    commentCount: 1,
    viewerSupported: viewerSupported,
    createdAt: DateTime(2026, 12, 10, 8),
    updatedAt: DateTime(2026, 12, 10, 8),
  );
}

class _FakeAspirationRepository implements AspirationRepository {
  _FakeAspirationRepository(this._items);

  List<Aspiration> _items;
  String? createdTitle;
  final List<String> supportCalls = [];
  final List<String> statusCalls = [];
  int commentCalls = 0;

  Aspiration _copy(
    Aspiration item, {
    bool? viewerSupported,
    int? supportCount,
    String? status,
  }) {
    return Aspiration(
      id: item.id,
      userId: item.userId,
      judul: item.judul,
      isi: item.isi,
      kategori: item.kategori,
      status: status ?? item.status,
      statusLabel:
          status == 'DIPROSES' ? 'Sedang Dikerjakan' : item.statusLabel,
      gambarUrl: item.gambarUrl,
      gambarCaption: item.gambarCaption,
      tanggapan: item.tanggapan,
      tanggapanOleh: item.tanggapanOleh,
      namaPengaju: item.namaPengaju,
      blokRumah: item.blokRumah,
      noRumah: item.noRumah,
      supportCount: supportCount ?? item.supportCount,
      commentCount: item.commentCount,
      viewerSupported: viewerSupported ?? item.viewerSupported,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt,
    );
  }

  @override
  Future<AspirationListResult> getAspirations({
    String? kategori,
    String? status,
    String? q,
    bool? mineOnly,
    int? limit,
    int? offset,
  }) async {
    var result = List<Aspiration>.of(_items);
    if (kategori != null) {
      result = result.where((a) => a.kategori == kategori).toList();
    }
    if (mineOnly == true) {
      result = result
          .where((a) => a.userId == '11111111-1111-4111-8111-111111111111')
          .toList();
    }
    return AspirationListResult(
      items: result,
      total: _items.length,
      diusulkan: _items.length,
      diproses: _items.where((a) => a.isProcessed).length,
      selesai: _items.where((a) => a.isDone).length,
    );
  }

  @override
  Future<({Aspiration aspiration, List<AspirationComment> comments})>
      getAspirationDetail(String id) async {
    final aspiration = _items.firstWhere((a) => a.id == id);
    return (
      aspiration: aspiration,
      comments: [
        AspirationComment(
          id: '93111111-1111-4111-8111-111111111101',
          aspirationId: id,
          userId: '11111111-1111-4111-8111-111111111112',
          isi: 'Usulan diterima dan dibahas.',
          namaKomentator: 'Ketua RT (Demo)',
          createdAt: DateTime(2026, 12, 11, 8),
        ),
      ],
    );
  }

  @override
  Future<Aspiration> createAspiration({
    required String judul,
    required String isi,
    required String kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) async {
    createdTitle = judul;
    final created = _aspiration(judul: judul, isi: isi, kategori: kategori);
    _items = [created, ..._items];
    return created;
  }

  @override
  Future<Aspiration> updateAspiration(
    String id, {
    String? judul,
    String? isi,
    String? kategori,
    String? gambarUrl,
    String? gambarCaption,
  }) async {
    return getAspirationDetail(id).then((d) => d.aspiration);
  }

  @override
  Future<Aspiration> deleteAspiration(String id) async {
    final removed = _items.firstWhere((a) => a.id == id);
    _items = _items.where((a) => a.id != id).toList();
    return removed;
  }

  @override
  Future<Aspiration> supportAspiration(String id) async {
    supportCalls.add(id);
    final index = _items.indexWhere((a) => a.id == id);
    final updated = _copy(
      _items[index],
      viewerSupported: true,
      supportCount: _items[index].supportCount + 1,
    );
    _items[index] = updated;
    return updated;
  }

  @override
  Future<Aspiration> unsupportAspiration(String id) async {
    final index = _items.indexWhere((a) => a.id == id);
    final updated = _copy(
      _items[index],
      viewerSupported: false,
      supportCount: (_items[index].supportCount - 1).clamp(0, 1 << 30),
    );
    _items[index] = updated;
    return updated;
  }

  @override
  Future<AspirationComment> addComment(String id, String isi) async {
    commentCalls += 1;
    return AspirationComment(
      id: '93111111-1111-4111-8111-111111111102',
      aspirationId: id,
      userId: '11111111-1111-4111-8111-111111111111',
      isi: isi,
      namaKomentator: 'Budi Santoso (Demo)',
      createdAt: DateTime(2026, 12, 12, 8),
    );
  }

  @override
  Future<Aspiration> updateAspirationStatus(
    String id,
    String status, {
    String? alasan,
    String? tanggapan,
  }) async {
    statusCalls.add('$id:$status');
    final index = _items.indexWhere((a) => a.id == id);
    final updated = _copy(_items[index], status: status);
    _items[index] = updated;
    return updated;
  }
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required _FakeAspirationRepository repository,
  Map<String, dynamic> user = const {
    'id': '11111111-1111-4111-8111-111111111111',
    'role': 'WARGA',
  },
}) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: AspirasiPage(repository: repository, user: user),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets(
    'halaman Aspirasi tidak lagi memiliki bilah navigasi tiruan',
    (tester) async {
      final repository = _FakeAspirationRepository([_aspiration()]);

      await _pumpPage(tester, repository: repository);

      expect(find.text('Komunitas'), findsNothing);
      expect(find.byIcon(Icons.forum_rounded), findsNothing);
    },
  );

  testWidgets('daftar server tampil dan dukungan dapat berbeda', (
    tester,
  ) async {
    final repository = _FakeAspirationRepository([_aspiration()]);

    await _pumpPage(tester, repository: repository);

    expect(find.text('Penambahan Titik Lampu Jalan LED'), findsOneWidget);
    expect(find.text('2 Warga Mendukung'), findsOneWidget);

    await tester.tap(find.text('2 Warga Mendukung'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(repository.supportCalls, [
      '91111111-1111-4111-8111-111111111101',
    ]);
    expect(find.text('3 Warga Mendukung'), findsOneWidget);
  });

  testWidgets('ketuk kartu membuka detail berisi komentar server',
      (tester) async {
    final repository = _FakeAspirationRepository([_aspiration()]);

    await _pumpPage(tester, repository: repository);

    await tester.tap(find.text('Penambahan Titik Lampu Jalan LED'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Usulan diterima dan dibahas.'), findsOneWidget);
    expect(find.text('Tulis komentar...'), findsOneWidget);
  });

  testWidgets('formulir aspirasi mengirim data ke repository server',
      (tester) async {
    final repository = _FakeAspirationRepository([_aspiration()]);

    await _pumpPage(tester, repository: repository);

    await tester.ensureVisible(find.text('Tulis').first);
    await tester.tap(find.text('Tulis'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(
      find.widgetWithText(
          TextField, 'Contoh: Perbaikan lampu gang 3 yang padam...'),
      'Perbaikan Saluran Air Gang 5',
    );
    await tester.enterText(
      find.widgetWithText(TextField,
          'Jelaskan kondisi, lokasi, dan usulan perbaikan secara runtut...'),
      'Saluran air gang 5 tersumbat dan perlu pengerukan segera oleh warga.',
    );

    await tester.ensureVisible(
      find.text('Publikasikan ke Forum Suara Warga'),
    );
    await tester.tap(find.text('Publikasikan ke Forum Suara Warga'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.createdTitle, 'Perbaikan Saluran Air Gang 5');
    expect(
      find.textContaining('menunggu ditinjau pengurus'),
      findsWidgets,
    );
  });

  testWidgets('Ketua RT dapat menandai aspirasi sedang dikerjakan',
      (tester) async {
    final repository = _FakeAspirationRepository([_aspiration()]);

    await _pumpPage(
      tester,
      repository: repository,
      user: const {
        'id': '11111111-1111-4111-8111-111111111112',
        'role': 'KETUA_RT',
      },
    );

    await tester.tap(find.text('Penambahan Titik Lampu Jalan LED'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Tandai Diproses'), findsOneWidget);

    await tester.ensureVisible(find.text('Tandai Diproses'));
    await tester.tap(find.text('Tandai Diproses'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.statusCalls, [
      '91111111-1111-4111-8111-111111111101:DIPROSES',
    ]);
  });
}
