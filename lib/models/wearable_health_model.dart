class WearableVitalsSnapshot {
  final int? heartRateBpm;
  final int? systolicMmHg;
  final int? diastolicMmHg;
  final double? oxygenSaturationPct;
  final String sourceApp;
  final String? deviceModel;
  final DateTime syncedAt;

  const WearableVitalsSnapshot({
    this.heartRateBpm,
    this.systolicMmHg,
    this.diastolicMmHg,
    this.oxygenSaturationPct,
    required this.sourceApp,
    this.deviceModel,
    required this.syncedAt,
  });

  String? get bloodPressureFormatted =>
      (systolicMmHg != null && diastolicMmHg != null)
          ? '$systolicMmHg/$diastolicMmHg'
          : null;

  bool get hasAnyReadings =>
      heartRateBpm != null ||
      (systolicMmHg != null && diastolicMmHg != null) ||
      oxygenSaturationPct != null;

  /// Safe blood donation resting pulse: 50 - 100 bpm
  bool get isPulseInDonationRange =>
      heartRateBpm == null || (heartRateBpm! >= 50 && heartRateBpm! <= 100);

  /// Safe blood donation BP: Systolic 90 - 180 mmHg, Diastolic 50 - 100 mmHg
  bool get isBpInDonationRange =>
      (systolicMmHg == null || diastolicMmHg == null) ||
      (systolicMmHg! >= 90 &&
          systolicMmHg! <= 180 &&
          diastolicMmHg! >= 50 &&
          diastolicMmHg! <= 100);

  /// Safe blood oxygen saturation: >= 95%
  bool get isSpo2Healthy =>
      oxygenSaturationPct == null || oxygenSaturationPct! >= 95.0;

  bool get allAvailableVitalsHealthy =>
      isPulseInDonationRange && isBpInDonationRange && isSpo2Healthy;

  Map<String, dynamic> toMap() {
    return {
      'heartRateBpm': heartRateBpm,
      'systolicMmHg': systolicMmHg,
      'diastolicMmHg': diastolicMmHg,
      'oxygenSaturationPct': oxygenSaturationPct,
      'sourceApp': sourceApp,
      'deviceModel': deviceModel,
      'syncedAt': syncedAt.millisecondsSinceEpoch,
    };
  }

  factory WearableVitalsSnapshot.fromMap(Map<String, dynamic> m) {
    final ts = (m['syncedAt'] as num?)?.toInt();
    return WearableVitalsSnapshot(
      heartRateBpm: (m['heartRateBpm'] as num?)?.toInt(),
      systolicMmHg: (m['systolicMmHg'] as num?)?.toInt(),
      diastolicMmHg: (m['diastolicMmHg'] as num?)?.toInt(),
      oxygenSaturationPct: (m['oxygenSaturationPct'] as num?)?.toDouble(),
      sourceApp: (m['sourceApp'] ?? 'Health Connect').toString(),
      deviceModel: m['deviceModel'] as String?,
      syncedAt: ts != null ? DateTime.fromMillisecondsSinceEpoch(ts) : DateTime.now(),
    );
  }
}

enum DonationReadinessStatus {
  cooldownWaiting,
  needsWearableCheckup,
  readyOkToDonate,
  cautionDeferred,
}

class ReadinessCheckItem {
  final String title;
  final String detail;
  /// true = passed, false = caution/failed, null = pending / not synced yet
  final bool? passed;

  const ReadinessCheckItem({
    required this.title,
    required this.detail,
    required this.passed,
  });
}

class DonationReadinessReport {
  final DonationReadinessStatus status;
  final int daysRemaining;
  final DateTime? nextEligibleDate;
  final List<ReadinessCheckItem> checks;
  final String headline;
  final String summary;

  const DonationReadinessReport({
    required this.status,
    required this.daysRemaining,
    this.nextEligibleDate,
    required this.checks,
    required this.headline,
    required this.summary,
  });

  bool get isOkToDonate => status == DonationReadinessStatus.readyOkToDonate;
}
