import 'emergency_contact_model.dart';

enum AccountRole { user, bloodBank }

enum DonationType { wholeBlood, powerRed, platelets, plasma }

extension DonationTypeInfo on DonationType {
  String get label {
    switch (this) {
      case DonationType.wholeBlood:
        return 'Whole Blood';
      case DonationType.powerRed:
        return 'Power Red';
      case DonationType.platelets:
        return 'Platelets';
      case DonationType.plasma:
        return 'Plasma';
    }
  }

  int get cooldownDays {
    switch (this) {
      case DonationType.wholeBlood:
        return 90;
      case DonationType.powerRed:
        return 112;
      case DonationType.platelets:
        return 7;
      case DonationType.plasma:
        return 28;
    }
  }

  String get storageKey {
    switch (this) {
      case DonationType.wholeBlood:
        return 'wholeBlood';
      case DonationType.powerRed:
        return 'powerRed';
      case DonationType.platelets:
        return 'platelets';
      case DonationType.plasma:
        return 'plasma';
    }
  }

  static DonationType fromStorageKey(String? key) {
    switch (key) {
      case 'powerRed':
        return DonationType.powerRed;
      case 'platelets':
        return DonationType.platelets;
      case 'plasma':
        return DonationType.plasma;
      case 'wholeBlood':
      default:
        return DonationType.wholeBlood;
    }
  }
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String bloodGroup;
  final AccountRole role;
  final bool isDonor;
  final bool isAvailable;
  final DateTime? lastDonationDate;
  final DonationType lastDonationType;
  final DateTime? lastScreenedAt;
  final bool isPrivateMode;
  final double latitude;
  final double longitude;
  final bool broadcastLiveLocation;
  final bool isHealthQuizPassed;
  final int totalDonations;
  final int livesSaved;
  final List<EmergencyContactModel> emergencyContacts;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.bloodGroup,
    this.role = AccountRole.user,
    this.isDonor = false,
    this.isAvailable = true,
    this.lastDonationDate,
    this.lastDonationType = DonationType.wholeBlood,
    this.lastScreenedAt,
    this.isPrivateMode = false,
    required this.latitude,
    required this.longitude,
    this.broadcastLiveLocation = true,
    this.isHealthQuizPassed = false,
    this.totalDonations = 0,
    this.livesSaved = 0,
    this.emergencyContacts = const [],
  });

  String get donorId {
    final cleaned = id.replaceAll('user_', '').toUpperCase();
    final shortId = cleaned.length > 6 ? cleaned.substring(0, 6) : cleaned;
    return 'RD-$shortId';
  }

  String get publicDisplayName => isPrivateMode ? 'Private Donor' : name;

  /// Recently screened badge: passed safety quiz & screened within the last 90 days
  bool get isRecentlyScreened {
    if (!isHealthQuizPassed || lastScreenedAt == null) return false;
    return DateTime.now().difference(lastScreenedAt!).inDays <= 90;
  }

  int get requiredCooldownDays => lastDonationType.cooldownDays;

  /// Check if donor is medically eligible based on their last donation type interval
  bool get isEligibleToDonate {
    if (lastDonationDate == null) return true;
    final daysSince = DateTime.now().difference(lastDonationDate!).inDays;
    return daysSince >= requiredCooldownDays;
  }

  int get daysUntilEligible {
    if (lastDonationDate == null) return 0;
    final daysSince = DateTime.now().difference(lastDonationDate!).inDays;
    return (requiredCooldownDays - daysSince).clamp(0, requiredCooldownDays);
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? bloodGroup,
    AccountRole? role,
    bool? isDonor,
    bool? isAvailable,
    DateTime? lastDonationDate,
    bool clearLastDonationDate = false,
    DonationType? lastDonationType,
    DateTime? lastScreenedAt,
    bool? isPrivateMode,
    double? latitude,
    double? longitude,
    bool? broadcastLiveLocation,
    bool? isHealthQuizPassed,
    int? totalDonations,
    int? livesSaved,
    List<EmergencyContactModel>? emergencyContacts,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      role: role ?? this.role,
      isDonor: isDonor ?? this.isDonor,
      isAvailable: isAvailable ?? this.isAvailable,
      lastDonationDate: clearLastDonationDate
          ? null
          : (lastDonationDate ?? this.lastDonationDate),
      lastDonationType: lastDonationType ?? this.lastDonationType,
      lastScreenedAt: lastScreenedAt ?? this.lastScreenedAt,
      isPrivateMode: isPrivateMode ?? this.isPrivateMode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      broadcastLiveLocation: broadcastLiveLocation ?? this.broadcastLiveLocation,
      isHealthQuizPassed: isHealthQuizPassed ?? this.isHealthQuizPassed,
      totalDonations: totalDonations ?? this.totalDonations,
      livesSaved: livesSaved ?? this.livesSaved,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
    );
  }
}
