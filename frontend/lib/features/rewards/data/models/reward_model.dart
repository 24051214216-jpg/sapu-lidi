// Model JSON Community Rewards dari API.

class RewardBadge {
  const RewardBadge({
    required this.key,
    required this.label,
    this.description,
    this.awardedAt,
  });

  final String key;
  final String label;
  final String? description;
  final DateTime? awardedAt;

  factory RewardBadge.fromJson(Map<String, dynamic> json) {
    return RewardBadge(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? json['key']?.toString() ?? '',
      description: json['description']?.toString(),
      awardedAt: _toDateTime(json['awardedAt']),
    );
  }
}

class RewardContribution {
  const RewardContribution({
    required this.id,
    required this.attendanceId,
    required this.userId,
    required this.eventId,
    required this.status,
    required this.statusLabel,
    this.pointsAwarded = 0,
    this.decisionReason,
    this.verifiedBy,
    this.namaVerifikator,
    this.verifiedAt,
    this.createdAt,
    this.updatedAt,
    this.waktuAbsen,
    this.isMocked = false,
    this.namaWarga,
    this.blokRumah,
    this.noRumah,
    this.eventJudul,
    this.eventLokasi,
    this.eventMulaiAt,
    this.eventSelesaiAt,
    this.eventRewardsEligible = false,
  });

  final String id;
  final String attendanceId;
  final String userId;
  final String eventId;
  final String status;
  final String statusLabel;
  final int pointsAwarded;
  final String? decisionReason;
  final String? verifiedBy;
  final String? namaVerifikator;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? waktuAbsen;
  final bool isMocked;
  final String? namaWarga;
  final String? blokRumah;
  final String? noRumah;
  final String? eventJudul;
  final String? eventLokasi;
  final DateTime? eventMulaiAt;
  final DateTime? eventSelesaiAt;
  final bool eventRewardsEligible;

  bool get isPending => status == 'PENDING';
  bool get isVerified => status == 'VERIFIED';

  factory RewardContribution.fromJson(Map<String, dynamic> json) {
    return RewardContribution(
      id: json['id']?.toString() ?? '',
      attendanceId: json['attendanceId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['statusLabel']?.toString() ?? '',
      pointsAwarded: _toInt(json['pointsAwarded']),
      decisionReason: json['decisionReason']?.toString(),
      verifiedBy: json['verifiedBy']?.toString(),
      namaVerifikator: json['namaVerifikator']?.toString(),
      verifiedAt: _toDateTime(json['verifiedAt']),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
      waktuAbsen: _toDateTime(json['waktuAbsen']),
      isMocked: json['isMocked'] == true,
      namaWarga: json['namaWarga']?.toString(),
      blokRumah: json['blokRumah']?.toString(),
      noRumah: json['noRumah']?.toString(),
      eventJudul: json['eventJudul']?.toString(),
      eventLokasi: json['eventLokasi']?.toString(),
      eventMulaiAt: _toDateTime(json['eventMulaiAt']),
      eventSelesaiAt: _toDateTime(json['eventSelesaiAt']),
      eventRewardsEligible: json['eventRewardsEligible'] == true,
    );
  }
}

class RewardLedgerEntry {
  const RewardLedgerEntry({
    required this.id,
    required this.contributionId,
    required this.userId,
    required this.eventId,
    required this.entryType,
    required this.points,
    required this.description,
    this.eventJudul,
    this.createdAt,
  });

  final String id;
  final String contributionId;
  final String userId;
  final String eventId;
  final String entryType;
  final int points;
  final String description;
  final String? eventJudul;
  final DateTime? createdAt;

  factory RewardLedgerEntry.fromJson(Map<String, dynamic> json) {
    return RewardLedgerEntry(
      id: json['id']?.toString() ?? '',
      contributionId: json['contributionId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      entryType: json['entryType']?.toString() ?? '',
      points: _toInt(json['points']),
      description: json['description']?.toString() ?? '',
      eventJudul: json['eventJudul']?.toString(),
      createdAt: _toDateTime(json['createdAt']),
    );
  }
}

class RewardSummary {
  const RewardSummary({
    required this.totalPoints,
    required this.verifiedCount,
    required this.pendingCount,
    required this.rejectedCount,
    required this.badges,
  });

  final int totalPoints;
  final int verifiedCount;
  final int pendingCount;
  final int rejectedCount;
  final List<RewardBadge> badges;

  bool hasBadge(String key) => badges.any((badge) => badge.key == key);

  factory RewardSummary.fromJson(Map<String, dynamic> json) {
    return RewardSummary(
      totalPoints: _toInt(json['totalPoints']),
      verifiedCount: _toInt(json['verifiedCount']),
      pendingCount: _toInt(json['pendingCount']),
      rejectedCount: _toInt(json['rejectedCount']),
      badges: _badgesFromJson(json['badges']),
    );
  }
}

class MyRewards {
  const MyRewards({
    required this.summary,
    required this.contributions,
    required this.ledger,
  });

  final RewardSummary summary;
  final List<RewardContribution> contributions;
  final List<RewardLedgerEntry> ledger;

  factory MyRewards.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'];
    if (summary is! Map) {
      throw const FormatException('Ringkasan Rewards tidak ditemukan.');
    }

    return MyRewards(
      summary: RewardSummary.fromJson(Map<String, dynamic>.from(summary)),
      contributions: _contributionsFromJson(json['contributions']),
      ledger: _ledgerFromJson(json['ledger']),
    );
  }
}

class PublicRewardSummary {
  const PublicRewardSummary({
    required this.userId,
    required this.nama,
    required this.totalPoints,
    required this.verifiedCount,
    required this.badges,
  });

  final String userId;
  final String nama;
  final int totalPoints;
  final int verifiedCount;
  final List<RewardBadge> badges;

  factory PublicRewardSummary.fromJson(Map<String, dynamic> json) {
    return PublicRewardSummary(
      userId: json['userId']?.toString() ?? '',
      nama: json['nama']?.toString() ?? 'Warga',
      totalPoints: _toInt(json['totalPoints']),
      verifiedCount: _toInt(json['verifiedCount']),
      badges: _badgesFromJson(json['badges']),
    );
  }
}

List<RewardBadge> _badgesFromJson(Object? value) {
  if (value is! List) return const [];

  return value
      .whereType<Map>()
      .map((item) => RewardBadge.fromJson(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}

List<RewardContribution> _contributionsFromJson(Object? value) {
  if (value is! List) return const [];

  return value
      .whereType<Map>()
      .map(
        (item) => RewardContribution.fromJson(Map<String, dynamic>.from(item)),
      )
      .toList(growable: false);
}

List<RewardLedgerEntry> _ledgerFromJson(Object? value) {
  if (value is! List) return const [];

  return value
      .whereType<Map>()
      .map(
        (item) => RewardLedgerEntry.fromJson(Map<String, dynamic>.from(item)),
      )
      .toList(growable: false);
}

int _toInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _toDateTime(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
