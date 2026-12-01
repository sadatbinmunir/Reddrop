enum RequestUrgency { critical, immediate, within24Hours }

enum TransitStage {
  pledged,
  testing,
  inTransit,
  delivered,
}

class BloodRequestModel {
  final String id;
  final String patientName;
  final String requesterName;
  final String phone;
  final String bloodGroup;
  final int unitsNeeded;
  final int unitsFulfilled; // Tracks pledged/donated units
  final String hospitalName;
  final String note;
  final double latitude;
  final double longitude;
  final RequestUrgency urgency;
  final bool isCodeRed; // Emergency Code Red alert
  final DateTime createdAt;
  final bool isFulfilled;
  final TransitStage transitStage;
  final int estimatedTransitMinutes;

  const BloodRequestModel({
    required this.id,
    required this.patientName,
    required this.requesterName,
    required this.phone,
    required this.bloodGroup,
    required this.unitsNeeded,
    this.unitsFulfilled = 0,
    required this.hospitalName,
    this.note = '',
    required this.latitude,
    required this.longitude,
    required this.urgency,
    this.isCodeRed = false,
    required this.createdAt,
    this.isFulfilled = false,
    this.transitStage = TransitStage.pledged,
    this.estimatedTransitMinutes = 18,
  });

  bool get isFullyFulfilled => unitsFulfilled >= unitsNeeded || isFulfilled;

  double get fulfillmentProgress {
    if (unitsNeeded == 0) return 1.0;
    return (unitsFulfilled / unitsNeeded).clamp(0.0, 1.0);
  }

  String get transitStageTitle {
    switch (transitStage) {
      case TransitStage.pledged:
        return 'Pledged by Donor';
      case TransitStage.testing:
        return 'Laboratory Crossmatch & Testing';
      case TransitStage.inTransit:
        return 'Dispatched • In Transit ($estimatedTransitMinutes mins ETA)';
      case TransitStage.delivered:
        return 'Delivered & Ready for Transfusion';
    }
  }

  int get transitStepIndex {
    switch (transitStage) {
      case TransitStage.pledged:
        return 0;
      case TransitStage.testing:
        return 1;
      case TransitStage.inTransit:
        return 2;
      case TransitStage.delivered:
        return 3;
    }
  }

  BloodRequestModel copyWith({
    String? id,
    String? patientName,
    String? requesterName,
    String? phone,
    String? bloodGroup,
    int? unitsNeeded,
    int? unitsFulfilled,
    String? hospitalName,
    String? note,
    double? latitude,
    double? longitude,
    RequestUrgency? urgency,
    bool? isCodeRed,
    DateTime? createdAt,
    bool? isFulfilled,
    TransitStage? transitStage,
    int? estimatedTransitMinutes,
  }) {
    return BloodRequestModel(
      id: id ?? this.id,
      patientName: patientName ?? this.patientName,
      requesterName: requesterName ?? this.requesterName,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      unitsFulfilled: unitsFulfilled ?? this.unitsFulfilled,
      hospitalName: hospitalName ?? this.hospitalName,
      note: note ?? this.note,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      urgency: urgency ?? this.urgency,
      isCodeRed: isCodeRed ?? this.isCodeRed,
      createdAt: createdAt ?? this.createdAt,
      isFulfilled: isFulfilled ?? this.isFulfilled,
      transitStage: transitStage ?? this.transitStage,
      estimatedTransitMinutes: estimatedTransitMinutes ?? this.estimatedTransitMinutes,
    );
  }
}
