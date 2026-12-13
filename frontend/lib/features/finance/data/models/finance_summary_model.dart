/// Model ringkasan keuangan warga dari `GET /finance/summary`.
class FinanceSummary {
  const FinanceSummary({
    required this.kas,
    required this.tagihanAktif,
    required this.tagihan,
    required this.pembayaran,
    this.rekeningKas = const CashAccountInfo.unavailable(),
  });

  final CashSummary kas;
  final InvoiceSummary? tagihanAktif;
  final List<InvoiceSummary> tagihan;
  final List<PaymentSummary> pembayaran;
  final CashAccountInfo rekeningKas;

  factory FinanceSummary.fromJson(Map<String, dynamic> json) {
    final kasJson = json['kas'];

    if (kasJson is! Map) {
      throw const FormatException('Ringkasan kas tidak ditemukan.');
    }

    final tagihanJson = json['tagihan'];
    final pembayaranJson = json['pembayaran'];

    return FinanceSummary(
      kas: CashSummary.fromJson(Map<String, dynamic>.from(kasJson)),
      tagihanAktif: json['tagihanAktif'] is Map
          ? InvoiceSummary.fromJson(
              Map<String, dynamic>.from(json['tagihanAktif'] as Map),
            )
          : null,
      tagihan: tagihanJson is List
          ? tagihanJson
              .whereType<Map>()
              .map(
                (item) => InvoiceSummary.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <InvoiceSummary>[],
      pembayaran: pembayaranJson is List
          ? pembayaranJson
              .whereType<Map>()
              .map(
                (item) => PaymentSummary.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <PaymentSummary>[],
      rekeningKas: json['rekeningKas'] is Map
          ? CashAccountInfo.fromJson(
              Map<String, dynamic>.from(json['rekeningKas'] as Map),
            )
          : const CashAccountInfo.unavailable(),
    );
  }
}

/// Informasi rekening resmi Kas RT dari konfigurasi backend.
class CashAccountInfo {
  const CashAccountInfo({
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    this.isDemo = false,
  });

  const CashAccountInfo.unavailable()
      : bankName = null,
        accountNumber = null,
        accountName = null,
        isDemo = false;

  final String? bankName;
  final String? accountNumber;
  final String? accountName;
  final bool isDemo;

  bool get available =>
      (bankName?.trim().isNotEmpty ?? false) &&
      (accountNumber?.trim().isNotEmpty ?? false) &&
      (accountName?.trim().isNotEmpty ?? false);

  factory CashAccountInfo.fromJson(Map<String, dynamic> json) {
    return CashAccountInfo(
      bankName: _stringOrNull(json['bankName']),
      accountNumber: _stringOrNull(json['accountNumber']),
      accountName: _stringOrNull(json['accountName']),
      isDemo: json['isDemo'] == true,
    );
  }
}

String? _stringOrNull(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

class CashSummary {
  const CashSummary({
    required this.saldo,
    required this.totalMasuk,
    required this.totalKeluar,
  });

  final double saldo;
  final double totalMasuk;
  final double totalKeluar;

  factory CashSummary.fromJson(Map<String, dynamic> json) {
    return CashSummary(
      saldo: _toDouble(json['saldo']),
      totalMasuk: _toDouble(json['totalMasuk']),
      totalKeluar: _toDouble(json['totalKeluar']),
    );
  }
}

class InvoiceSummary {
  const InvoiceSummary({
    required this.id,
    required this.bulan,
    required this.tahun,
    required this.periode,
    required this.totalTagihan,
    required this.status,
    required this.statusLabel,
  });

  final String id;
  final int bulan;
  final int tahun;
  final String periode;
  final double totalTagihan;
  final String status;
  final String statusLabel;

  bool get isLunas => status == 'LUNAS';

  factory InvoiceSummary.fromJson(Map<String, dynamic> json) {
    return InvoiceSummary(
      id: (json['id'] ?? '').toString(),
      bulan: _toInt(json['bulan']),
      tahun: _toInt(json['tahun']),
      periode: (json['periode'] ?? '').toString(),
      totalTagihan: _toDouble(json['totalTagihan']),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['statusLabel'] ?? json['status'] ?? '').toString(),
    );
  }
}

class PaymentSummary {
  const PaymentSummary({
    required this.id,
    required this.invoiceId,
    required this.periode,
    required this.jumlah,
    required this.status,
    required this.statusLabel,
    this.createdAt,
  });

  final String id;
  final String invoiceId;
  final String periode;
  final double jumlah;
  final String status;
  final String statusLabel;
  final DateTime? createdAt;

  factory PaymentSummary.fromJson(Map<String, dynamic> json) {
    return PaymentSummary(
      id: (json['id'] ?? '').toString(),
      invoiceId: (json['invoiceId'] ?? '').toString(),
      periode: (json['periode'] ?? '').toString(),
      jumlah: _toDouble(json['jumlah']),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['statusLabel'] ?? json['status'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

/// Pembayaran pada antrean verifikasi pengurus.
class PendingPayment {
  const PendingPayment({
    required this.id,
    required this.invoiceId,
    required this.periode,
    required this.jumlah,
    required this.status,
    required this.statusLabel,
    this.namaPembayar,
    this.blokRumah,
    this.noRumah,
    this.createdAt,
  });

  final String id;
  final String invoiceId;
  final String periode;
  final double jumlah;
  final String status;
  final String statusLabel;
  final String? namaPembayar;
  final String? blokRumah;
  final String? noRumah;
  final DateTime? createdAt;

  factory PendingPayment.fromJson(Map<String, dynamic> json) {
    return PendingPayment(
      id: (json['id'] ?? '').toString(),
      invoiceId: (json['invoiceId'] ?? '').toString(),
      periode: (json['periode'] ?? '').toString(),
      jumlah: _toDouble(json['jumlah']),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['statusLabel'] ?? json['status'] ?? '').toString(),
      namaPembayar: json['namaPembayar']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

/// Kontak pengurus dari data pengguna server.
class FinanceContact {
  const FinanceContact({
    required this.id,
    required this.nama,
    required this.noHp,
    required this.role,
    required this.roleLabel,
    this.blokRumah,
    this.noRumah,
  });

  final String id;
  final String nama;
  final String noHp;
  final String role;
  final String roleLabel;
  final String? blokRumah;
  final String? noRumah;

  factory FinanceContact.fromJson(Map<String, dynamic> json) {
    return FinanceContact(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      noHp: (json['noHp'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      roleLabel: (json['roleLabel'] ?? json['role'] ?? '').toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
    );
  }
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _toInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
