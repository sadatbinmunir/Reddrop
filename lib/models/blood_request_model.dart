enum RequestUrgency { critical, immediate, within24Hours }

enum TransitStage {
  pledged,
  testing,
  inTransit,
  delivered,
}

class BloodRequestModel {
  final String id;
  final String requesterId;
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
  final DateTime? expiresAt;
  final DateTime? lastCheckupAt;
  final bool isFulfilled;
  final TransitStage transitStage;
  final int estimatedTransitMinutes;

  const BloodRequestModel({
    required this.id,
    this.requesterId = '',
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
    this.expiresAt,
    this.lastCheckupAt,
    this.isFulfilled = false,
    this.transitStage = TransitStage.pledged,
    this.estimatedTransitMinutes = 18,
  });

  bool get isFullyFulfilled => unitsFulfilled >= unitsNeeded || isFulfilled;

  /// True when an open request has gone 4+ hours since creation/last check-up
  bool get needsDeliveryCheckup {
    if (isFullyFulfilled || isExpired) return false;
    final baseline = lastCheckupAt ?? createdAt;
    return DateTime.now().difference(baseline).inHours >= 4;
  }

  DateTime get effectiveExpiresAt {
    if (expiresAt != null) return expiresAt!;
    final hours = (urgency == RequestUrgency.within24Hours && !isCodeRed) ? 48 : 24;
    return createdAt.add(Duration(hours: hours));
  }

  bool get isExpired => !isFullyFulfilled && DateTime.now().isAfter(effectiveExpiresAt);

  String expiryLabel({bool isBangla = false}) {
    if (isFullyFulfilled) {
      return isBangla ? 'সম্পন্ন' : 'Completed';
    }
    final remaining = effectiveExpiresAt.difference(DateTime.now());
    if (remaining.isNegative) {
      return isBangla ? 'মেয়াদ শেষ' : 'Expired';
    }
    if (remaining.inHours >= 1) {
      final h = remaining.inHours;
      return isBangla ? '$h ঘণ্টা বাকি' : '${h}h left';
    }
    final m = remaining.inMinutes.clamp(1, 59);
    return isBangla ? '$m মিনিট বাকি' : '${m}m left';
  }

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
    String? requesterId,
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
    DateTime? expiresAt,
    DateTime? lastCheckupAt,
    bool? isFulfilled,
    TransitStage? transitStage,
    int? estimatedTransitMinutes,
  }) {
    return BloodRequestModel(
      id: id ?? this.id,
      requesterId: requesterId ?? this.requesterId,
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
      expiresAt: expiresAt ?? this.expiresAt,
      lastCheckupAt: lastCheckupAt ?? this.lastCheckupAt,
      isFulfilled: isFulfilled ?? this.isFulfilled,
      transitStage: transitStage ?? this.transitStage,
      estimatedTransitMinutes: estimatedTransitMinutes ?? this.estimatedTransitMinutes,
    );
  }
}
