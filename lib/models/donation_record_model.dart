class DonationRecordModel {
  final String id;
  final DateTime date;
  final String facilityName;
  final String bloodGroup;
  final String componentType; // e.g. "Whole Blood", "Platelets", "PRBC"
  final int units;
  final String certificateId;

  // Mini-Physical & Clinical Vitals
  final double? hemoglobinGdL; // Normal donor threshold >= 12.5 g/dL
  final String? bloodPressure; // e.g. "118/76 mmHg"
  final int? pulseBpm;         // e.g. 72 bpm
  final String? screeningNotes;

  const DonationRecordModel({
    required this.id,
    required this.date,
    required this.facilityName,
    required this.bloodGroup,
    this.componentType = 'Whole Blood',
    this.units = 1,
    required this.certificateId,
    this.hemoglobinGdL,
    this.bloodPressure,
    this.pulseBpm,
    this.screeningNotes,
  });

  int get daysAgo => DateTime.now().difference(date).inDays;

  bool get hasVitals =>
      hemoglobinGdL != null || bloodPressure != null || pulseBpm != null;

  bool get isHemoglobinHealthy =>
      hemoglobinGdL != null && hemoglobinGdL! >= 12.5;

  DonationRecordModel copyWith({
    String? id,
    DateTime? date,
    String? facilityName,
    String? bloodGroup,
    String? componentType,
    int? units,
    String? certificateId,
    double? hemoglobinGdL,
    String? bloodPressure,
    int? pulseBpm,
    String? screeningNotes,
  }) {
    return DonationRecordModel(
      id: id ?? this.id,
      date: date ?? this.date,
      facilityName: facilityName ?? this.facilityName,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      componentType: componentType ?? this.componentType,
      units: units ?? this.units,
      certificateId: certificateId ?? this.certificateId,
      hemoglobinGdL: hemoglobinGdL ?? this.hemoglobinGdL,
      bloodPressure: bloodPressure ?? this.bloodPressure,
      pulseBpm: pulseBpm ?? this.pulseBpm,
      screeningNotes: screeningNotes ?? this.screeningNotes,
    );
  }
}
