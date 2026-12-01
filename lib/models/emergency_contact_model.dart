class EmergencyContactModel {
  final String id;
  final String name;
  final String phone;
  final String relationship; // e.g. "Mother", "Partner", "Doctor"

  const EmergencyContactModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.relationship,
  });

  EmergencyContactModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? relationship,
  }) {
    return EmergencyContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relationship: relationship ?? this.relationship,
    );
  }
}
