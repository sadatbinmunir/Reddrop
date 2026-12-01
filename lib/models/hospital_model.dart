enum StockStatus { critical, moderate, healthy }

class HospitalModel {
  final String id;
  final String name;
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final bool isBloodBank;
  final bool isVerified;
  final String? licenseId;
  final Map<String, int> inventory; // e.g. {'A+': 12, 'O-': 2, ...}

  const HospitalModel({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    this.isBloodBank = false,
    this.isVerified = false,
    this.licenseId,
    required this.inventory,
  });

  HospitalModel copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    double? latitude,
    double? longitude,
    bool? isBloodBank,
    bool? isVerified,
    String? licenseId,
    Map<String, int>? inventory,
  }) {
    return HospitalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isBloodBank: isBloodBank ?? this.isBloodBank,
      isVerified: isVerified ?? this.isVerified,
      licenseId: licenseId ?? this.licenseId,
      inventory: inventory ?? this.inventory,
    );
  }

  /// Total units available in this facility
  int get totalUnitsAvailable {
    return inventory.values.fold(0, (sum, count) => sum + count);
  }

  /// Check stock for a specific blood group
  int getStock(String bloodGroup) {
    return inventory[bloodGroup] ?? 0;
  }

  /// Get status of blood stock: critical (< 3), moderate (3-6), healthy (> 6)
  StockStatus getStockStatus(String bloodGroup) {
    final count = getStock(bloodGroup);
    if (count < 3) return StockStatus.critical;
    if (count <= 6) return StockStatus.moderate;
    return StockStatus.healthy;
  }

  /// List of blood groups currently in critical shortage at this facility
  List<String> get criticalShortageGroups {
    return inventory.entries
        .where((entry) => entry.value < 3)
        .map((entry) => entry.key)
        .toList();
  }
}
