class BloodDriveModel {
  final String id;
  final String title;
  final String organizer; // e.g. "Red Crescent Society", "Quantum Foundation", "Badhan"
  final String location;
  final String date;
  final String time;
  final int registeredDonors;
  final String perk; // e.g. "Free health screening & donor certificate"
  final bool isReminderSet;

  const BloodDriveModel({
    required this.id,
    required this.title,
    required this.organizer,
    required this.location,
    required this.date,
    required this.time,
    required this.registeredDonors,
    required this.perk,
    this.isReminderSet = false,
  });

  BloodDriveModel copyWith({
    String? id,
    String? title,
    String? organizer,
    String? location,
    String? date,
    String? time,
    int? registeredDonors,
    String? perk,
    bool? isReminderSet,
  }) {
    return BloodDriveModel(
      id: id ?? this.id,
      title: title ?? this.title,
      organizer: organizer ?? this.organizer,
      location: location ?? this.location,
      date: date ?? this.date,
      time: time ?? this.time,
      registeredDonors: registeredDonors ?? this.registeredDonors,
      perk: perk ?? this.perk,
      isReminderSet: isReminderSet ?? this.isReminderSet,
    );
  }
}
