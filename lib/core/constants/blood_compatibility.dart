class BloodCompatibility {
  static const List<String> bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  // Map of recipient blood group to compatible donor blood groups
  static const Map<String, List<String>> _canReceiveFrom = {
    'A+': ['A+', 'A-', 'O+', 'O-'],
    'A-': ['A-', 'O-'],
    'B+': ['B+', 'B-', 'O+', 'O-'],
    'B-': ['B-', 'O-'],
    'AB+': ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'], // Universal Recipient
    'AB-': ['AB-', 'A-', 'B-', 'O-'],
    'O+': ['O+', 'O-'],
    'O-': ['O-'], // Universal Donor can only receive from O-
  };

  // Map of donor blood group to who they can donate to
  static const Map<String, List<String>> _canDonateTo = {
    'A+': ['A+', 'AB+'],
    'A-': ['A+', 'A-', 'AB+', 'AB-'],
    'B+': ['B+', 'AB+'],
    'B-': ['B+', 'B-', 'AB+', 'AB-'],
    'AB+': ['AB+'],
    'AB-': ['AB+', 'AB-'],
    'O+': ['O+', 'A+', 'B+', 'AB+'],
    'O-': ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'], // Universal Donor
  };

  /// Returns true if donor blood is compatible with recipient blood
  static bool isCompatible(String donorGroup, String recipientGroup) {
    final compatibleDonors = _canReceiveFrom[recipientGroup];
    if (compatibleDonors == null) return false;
    return compatibleDonors.contains(donorGroup);
  }

  /// Get list of donor types a recipient can receive from
  static List<String> getCompatibleDonors(String recipientGroup) {
    return _canReceiveFrom[recipientGroup] ?? [];
  }

  /// Get list of recipients a donor can give blood to
  static List<String> getCompatibleRecipients(String donorGroup) {
    return _canDonateTo[donorGroup] ?? [];
  }

  /// Whether a blood group is the universal donor
  static bool isUniversalDonor(String group) => group == 'O-';

  /// Whether a blood group is the universal recipient
  static bool isUniversalRecipient(String group) => group == 'AB+';
}
