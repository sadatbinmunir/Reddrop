import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/user_model.dart';
import '../models/hospital_model.dart';
import '../models/blood_request_model.dart';
import '../models/appointment_model.dart';
import '../models/donor_badge_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/blood_drive_model.dart';
import '../models/donation_record_model.dart';
import '../models/chat_model.dart';
import '../models/wearable_health_model.dart';
import '../services/firebase_service.dart';
import '../services/wearable_health_service.dart';
import '../core/constants/blood_compatibility.dart';

class QrDonorScanResult {
  final bool isValid;
  final String? errorMessage;
  final String uid;
  final String donorId;
  final String name;
  final String bloodGroup;
  final String phone;
  final bool isEligible;
  final bool healthCleared;
  final String? readinessHeadline;
  final String? wearableSummary;

  const QrDonorScanResult({
    required this.isValid,
    this.errorMessage,
    this.uid = '',
    this.donorId = '',
    this.name = '',
    this.bloodGroup = 'O+',
    this.phone = '',
    this.isEligible = false,
    this.healthCleared = false,
    this.readinessHeadline,
    this.wearableSummary,
  });

  factory QrDonorScanResult.invalid(String message) => QrDonorScanResult(
        isValid: false,
        errorMessage: message,
      );

  factory QrDonorScanResult.manual({
    required String donorId,
    required String name,
    required String bloodGroup,
  }) =>
      QrDonorScanResult(
        isValid: true,
        donorId: donorId,
        name: name,
        bloodGroup: bloodGroup,
        isEligible: true,
        healthCleared: true,
        readinessHeadline: 'Manual Reception Check-In',
      );
}

class BackupDonorMatch {
  final UserModel donor;
  final double distanceKm;

  const BackupDonorMatch({
    required this.donor,
    required this.distanceKm,
  });

  bool get isRecentlyScreened => donor.isRecentlyScreened;
  bool get isEligibleNow => donor.isEligibleToDonate;
}

class AppState extends ChangeNotifier {
  // Theme Mode (Dark Mode support)
  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  // Current user (clean initial state — populated upon login or registration)
  UserModel _currentUser = const UserModel(
    id: 'guest',
    name: 'Guest User',
    email: '',
    phone: '',
    bloodGroup: 'O+',
    isDonor: false,
    isAvailable: true,
    lastDonationDate: null,
    latitude: 23.8103,
    longitude: 90.4125,
    broadcastLiveLocation: false,
    isHealthQuizPassed: false,
    totalDonations: 0,
    livesSaved: 0,
    emergencyContacts: [],
  );

  UserModel get currentUser => _currentUser;

  // Search Radius in km (default 10 km)
  double _searchRadiusKm = 10.0;
  double get searchRadiusKm => _searchRadiusKm;

  // Location
  double _currentLat = 23.8103;
  double _currentLng = 90.4125;
  bool _isLoadingLocation = false;
  bool get isLoadingLocation => _isLoadingLocation;
  double get currentLat => _currentLat;
  double get currentLng => _currentLng;

  // Filter blood group
  String? _selectedFilterBloodGroup;
  String? get selectedFilterBloodGroup => _selectedFilterBloodGroup;

  // Account Role (User vs Blood Bank)
  AccountRole _accountRole = AccountRole.user;
  AccountRole get accountRole => _accountRole;
  bool get isBloodBankAccount => _accountRole == AccountRole.bloodBank;

  String _managedHospitalId = '';
  String _bloodBankLicenseId = '';
  String get bloodBankLicenseId => _bloodBankLicenseId;

  // Blood Bank Local Database Connector State
  bool _isLocalDbConnected = false;
  String _localDbType = 'PostgreSQL / MySQL Local Server';
  String _localDbEndpoint = '';
  bool _autoSyncLocalDb = true;
  DateTime? _lastLocalDbSync;
  int _syncedDbRecordsCount = 0;

  bool get isLocalDbConnected => _isLocalDbConnected;
  String get localDbType => _localDbType;
  String get localDbEndpoint => _localDbEndpoint;
  bool get autoSyncLocalDb => _autoSyncLocalDb;
  DateTime? get lastLocalDbSync => _lastLocalDbSync;
  int get syncedDbRecordsCount => _syncedDbRecordsCount;

  // Data lists (real live state — zero placeholder data)
  List<UserModel> _remoteDonors = [];
  List<UserModel> _donors = [];
  List<HospitalModel> _hospitals = [];
  List<BloodRequestModel> _requests = [];
  List<AppointmentModel> _appointments = [];
  List<BloodDriveModel> _bloodDrives = [];
  List<DonationRecordModel> _donationHistory = [];
  List<ChatThreadModel> _chatThreads = [];
  bool _hidePhoneNumber = false;
  bool _isFirebaseAuthenticated = false;

  // Wearable / Health Connect (Google & Samsung Health) + Daily Countdown State
  WearableVitalsSnapshot? _wearableVitals;
  bool _isSyncingWearable = false;
  bool _wearableNeedsInstall = false;
  String? _wearableStatusMessage;
  bool _dailyDonationReminderEnabled = true;
  bool _isBangla = false;
  bool _isEmergencyGuestMode = false;

  WearableVitalsSnapshot? get wearableVitals => _wearableVitals;
  bool get isSyncingWearable => _isSyncingWearable;
  bool get wearableNeedsInstall => _wearableNeedsInstall;
  String? get wearableStatusMessage => _wearableStatusMessage;
  bool get dailyDonationReminderEnabled => _dailyDonationReminderEnabled;
  bool get isBangla => _isBangla;
  bool get isEmergencyGuestMode => _isEmergencyGuestMode;
  bool get isPrivateMode => _currentUser.isPrivateMode;
  bool get isWearableConnected => _wearableVitals != null;

  void toggleLanguage() {
    _isBangla = !_isBangla;
    notifyListeners();
    _syncUserToFirestore();
  }

  void setLanguage(bool bangla) {
    if (_isBangla == bangla) return;
    _isBangla = bangla;
    notifyListeners();
    _syncUserToFirestore();
  }

  DateTime? get nextEligibleDonationDate =>
      _currentUser.lastDonationDate?.add(Duration(days: _currentUser.requiredCooldownDays));

  bool get isEmailVerified => FirebaseService.isEmailVerified;

  StreamSubscription<List<HospitalModel>>? _hospitalsSub;
  StreamSubscription<List<UserModel>>? _donorsSub;
  StreamSubscription<List<BloodRequestModel>>? _requestsSub;
  StreamSubscription<List<AppointmentModel>>? _appointmentsSub;
  StreamSubscription<List<BloodDriveModel>>? _drivesSub;
  StreamSubscription<List<DonationRecordModel>>? _donationsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _chatsSub;

  bool get isFirebaseAuthenticated => _isFirebaseAuthenticated;

  List<UserModel> get allDonors => _donors;
  List<HospitalModel> get allHospitals => _hospitals;
  List<BloodRequestModel> get allRequests => _requests;
  List<AppointmentModel> get myAppointments => _appointments;
  List<BloodDriveModel> get bloodDrives => _bloodDrives;
  List<DonationRecordModel> get donationHistory => _donationHistory;
  List<ChatThreadModel> get chatThreads => _chatThreads;
  bool get hidePhoneNumber => _hidePhoneNumber;

  int get totalUnreadMessages =>
      _chatThreads.fold(0, (sum, t) => sum + t.unreadCount);

  // Live Community Goal Metrics computed from real requests & donations
  int get communityGoalPledged =>
      _requests.fold(0, (sum, r) => sum + r.unitsFulfilled) + _donationHistory.length;
  int get communityGoalTotal => 500;
  double get communityGoalProgress => (communityGoalPledged / communityGoalTotal).clamp(0.0, 1.0);

  AppState() {
    determineCurrentLocation();
    if (FirebaseService.isAvailable) {
      _initFirebaseBackend();
    }
  }

  @override
  void dispose() {
    _hospitalsSub?.cancel();
    _donorsSub?.cancel();
    _requestsSub?.cancel();
    _appointmentsSub?.cancel();
    _drivesSub?.cancel();
    _donationsSub?.cancel();
    _chatsSub?.cancel();
    super.dispose();
  }

  void _rebuildDonorsList() {
    _donors = _remoteDonors.where((d) => d.id != _currentUser.id).toList();
  }

  Future<void> _initFirebaseBackend() async {
    try {
      _hospitalsSub?.cancel();
      _hospitalsSub = FirebaseService.hospitalsStream().listen((list) {
        _hospitals = list;
        notifyListeners();
      });

      _donorsSub?.cancel();
      _donorsSub = FirebaseService.activeDonorsStream().listen((list) {
        _remoteDonors = list;
        _rebuildDonorsList();
        notifyListeners();
      });

      _requestsSub?.cancel();
      _requestsSub = FirebaseService.requestsStream().listen((list) {
        _requests = list;
        notifyListeners();
      });

      _appointmentsSub?.cancel();
      _appointmentsSub = FirebaseService.appointmentsStream().listen((list) {
        _appointments = list;
        notifyListeners();
      });

      _drivesSub?.cancel();
      _drivesSub = FirebaseService.bloodDrivesStream().listen((list) {
        _bloodDrives = list;
        notifyListeners();
      });

      final currentAuth = FirebaseService.currentAuthUser;
      if (currentAuth != null) {
        await _loadAuthenticatedUserProfile(currentAuth.uid);
      }
    } catch (e) {
      debugPrint('Firebase stream setup error: $e');
    }
  }

  Future<void> _loadAuthenticatedUserProfile(String uid) async {
    _isFirebaseAuthenticated = true;
    final data = await FirebaseService.fetchUserDoc(uid);
    if (data != null) {
      final loaded = FirebaseService.userFromMap(uid, data);
      _currentUser = loaded;
      _accountRole = loaded.role;
      _hidePhoneNumber = data['hidePhoneNumber'] as bool? ?? false;
      _dailyDonationReminderEnabled = data['dailyDonationReminder'] as bool? ?? true;
      _isBangla = (data['language'] as String? ?? 'en') == 'bn';
      final wearableRaw = data['wearableVitals'];
      if (wearableRaw is Map) {
        _wearableVitals = WearableVitalsSnapshot.fromMap(Map<String, dynamic>.from(wearableRaw));
      }
      final hospId = data['managedHospitalId'] as String?;
      if (hospId != null && hospId.isNotEmpty) {
        _managedHospitalId = hospId;
      }
      final licId = data['bloodBankLicenseId'] as String?;
      if (licId != null && licId.isNotEmpty) {
        _bloodBankLicenseId = licId;
      }
      _rebuildDonorsList();
    }

    _donationsSub?.cancel();
    _donationsSub = FirebaseService.userDonationsStream(uid).listen((list) {
      if (list.isNotEmpty) {
        _donationHistory = list;
        notifyListeners();
      }
    });

    _chatsSub?.cancel();
    _chatsSub = FirebaseService.userChatsStream(uid).listen((docs) {
      final remoteThreads = docs.map((d) {
        final ids = List<String>.from(d['participantIds'] ?? []);
        final peerId = ids.firstWhere((id) => id != uid, orElse: () => 'peer');
        final names = Map<String, dynamic>.from(d['names'] ?? {});
        final bgs = Map<String, dynamic>.from(d['bloodGroups'] ?? {});
        final lastText = (d['lastMessageText'] ?? '').toString();
        final lastAtMs = (d['lastMessageAt'] as num?)?.toInt();
        final lastSender = (d['lastMessageSenderId'] ?? '').toString();
        final threadId = (d['id'] ?? d['docId'] ?? '').toString();

        return ChatThreadModel(
          id: threadId,
          peerId: peerId,
          peerName: (names[peerId] ?? 'RedDrop Member').toString(),
          peerBloodGroup: (bgs[peerId] ?? 'O+').toString(),
          peerRoleLabel: (d['peerRoleLabel'] ?? 'RedDrop Member').toString(),
          peerPhone: (d['peerPhone'] ?? '').toString(),
          isPhoneMasked: d['isPhoneMasked'] as bool? ?? false,
          requestId: d['requestId'] as String?,
          messages: lastText.isNotEmpty
              ? [
                  ChatMessageModel(
                    id: 'preview_$threadId',
                    senderId: lastSender,
                    senderName: '',
                    text: lastText,
                    timestamp: lastAtMs != null
                        ? DateTime.fromMillisecondsSinceEpoch(lastAtMs)
                        : DateTime.now(),
                    isFromMe: lastSender == uid,
                  ),
                ]
              : [],
        );
      }).toList();

      final existingById = {for (final t in _chatThreads) t.id: t};
      for (final rt in remoteThreads) {
        final prev = existingById[rt.id];
        existingById[rt.id] = prev != null && prev.messages.length > rt.messages.length
            ? prev
            : rt;
      }
      _chatThreads = existingById.values.toList();
      notifyListeners();
    });

    notifyListeners();
  }

  void _syncUserToFirestore() {
    if (!FirebaseService.isAvailable || !_isFirebaseAuthenticated) return;
    FirebaseService.saveUserProfile(
      _currentUser,
      hidePhone: _hidePhoneNumber,
      dailyDonationReminder: _dailyDonationReminderEnabled,
      language: _isBangla ? 'bn' : 'en',
      wearableVitals: _wearableVitals?.toMap(),
      managedHospitalId: _accountRole == AccountRole.bloodBank ? _managedHospitalId : null,
      licenseId: _accountRole == AccountRole.bloodBank ? _bloodBankLicenseId : null,
    );
  }

  /// Request GPS permission and fetch live device coordinates
  Future<void> determineCurrentLocation() async {
    _isLoadingLocation = true;
    notifyListeners();

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _isLoadingLocation = false;
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _isLoadingLocation = false;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _isLoadingLocation = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      _currentLat = position.latitude;
      _currentLng = position.longitude;

      _currentUser = _currentUser.copyWith(
        latitude: _currentLat,
        longitude: _currentLng,
      );

      // Sync updated live GPS coordinates to Firestore
      _syncUserToFirestore();
    } catch (e) {
      debugPrint('Error getting GPS location: $e');
    } finally {
      _isLoadingLocation = false;
      notifyListeners();
    }
  }

  /// Toggle Donor Mode (Regular User <-> Donor Mode)
  void toggleDonorMode(bool isDonor) {
    _currentUser = _currentUser.copyWith(isDonor: isDonor);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Toggle donor availability
  void toggleDonorAvailability(bool isAvailable) {
    _currentUser = _currentUser.copyWith(isAvailable: isAvailable);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Toggle live location broadcasting for donors
  void toggleLiveLocationBroadcast(bool broadcast) {
    _currentUser = _currentUser.copyWith(broadcastLiveLocation: broadcast);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Update user's blood group
  void updateUserBloodGroup(String group) {
    _currentUser = _currentUser.copyWith(bloodGroup: group);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Set health quiz status & stamp recent screening date
  void updateHealthQuizStatus(bool passed) {
    _currentUser = _currentUser.copyWith(
      isHealthQuizPassed: passed,
      lastScreenedAt: passed ? DateTime.now() : _currentUser.lastScreenedAt,
    );
    _rebuildDonorsList();
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Private Mode: hide user from public map & donor directory and mask phone number
  void togglePrivateMode(bool enabled) {
    if (enabled) {
      _hidePhoneNumber = true;
    }
    _currentUser = _currentUser.copyWith(
      isPrivateMode: enabled,
      isAvailable: enabled ? false : _currentUser.isAvailable,
      broadcastLiveLocation: enabled ? false : _currentUser.broadcastLiveLocation,
    );
    _rebuildDonorsList();
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Adjust search radius (e.g. 2 km - 25 km)
  void setSearchRadius(double radius) {
    _searchRadiusKm = radius;
    notifyListeners();
  }

  /// Filter by specific blood group
  void setFilterBloodGroup(String? group) {
    _selectedFilterBloodGroup = group;
    notifyListeners();
  }

  /// Distance calculation using Haversine formula
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        math.cos((lat2 - lat1) * p) / 2 +
        math.cos(lat1 * p) *
            math.cos(lat2 * p) *
            (1 - math.cos((lon2 - lon1) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a)); // 2 * R * asin... 12742 km is Earth's diameter
  }

  /// Donors within active radius (excluding Private Mode & non-broadcasting users)
  List<UserModel> get nearbyDonors {
    return _donors.where((donor) {
      if (donor.isPrivateMode || !donor.isDonor || !donor.isAvailable || !donor.broadcastLiveLocation) {
        return false;
      }
      final distance = calculateDistance(_currentLat, _currentLng, donor.latitude, donor.longitude);
      if (distance > _searchRadiusKm) return false;

      if (_selectedFilterBloodGroup != null) {
        return BloodCompatibility.isCompatible(donor.bloodGroup, _selectedFilterBloodGroup!);
      }
      return true;
    }).toList();
  }

  /// Hospitals within active radius
  List<HospitalModel> get nearbyHospitals {
    final list = _hospitals.where((hospital) {
      final distance = calculateDistance(_currentLat, _currentLng, hospital.latitude, hospital.longitude);
      if (distance > _searchRadiusKm) return false;

      if (_selectedFilterBloodGroup != null) {
        return hospital.getStock(_selectedFilterBloodGroup!) > 0;
      }
      return true;
    }).toList();

    // Sort by proximity
    list.sort((a, b) {
      final distA = calculateDistance(_currentLat, _currentLng, a.latitude, a.longitude);
      final distB = calculateDistance(_currentLat, _currentLng, b.latitude, b.longitude);
      return distA.compareTo(distB);
    });
    return list;
  }

  /// Active (non-expired) requests within radius
  List<BloodRequestModel> get nearbyRequests {
    final list = _requests.where((req) {
      if (req.isExpired) return false;
      final distance = calculateDistance(_currentLat, _currentLng, req.latitude, req.longitude);
      return distance <= _searchRadiusKm;
    }).toList();

    // Sort by: Code Red first, then creation time descending
    list.sort((a, b) {
      if (a.isCodeRed && !b.isCodeRed) return -1;
      if (!a.isCodeRed && b.isCodeRed) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  /// Expired requests within radius (can be viewed & renewed)
  List<BloodRequestModel> get expiredNearbyRequests {
    final list = _requests.where((req) {
      if (!req.isExpired) return false;
      final distance = calculateDistance(_currentLat, _currentLng, req.latitude, req.longitude);
      return distance <= _searchRadiusKm;
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Active (non-expired) Code Red emergencies within radius
  List<BloodRequestModel> get activeCodeReds {
    return _requests
        .where((req) => req.isCodeRed && !req.isFullyFulfilled && !req.isExpired)
        .where((req) => calculateDistance(_currentLat, _currentLng, req.latitude, req.longitude) <= _searchRadiusKm)
        .toList();
  }

  /// Requests posted by the current user (active + expired + fulfilled)
  List<BloodRequestModel> get myPostedRequests {
    final list = _requests
        .where((req) => req.requesterId == _currentUser.id)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Mark a posted blood request as fulfilled immediately
  void markRequestAsFulfilled(String requestId) {
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index == -1) return;
    final req = _requests[index];
    final updated = req.copyWith(
      unitsFulfilled: req.unitsNeeded,
      isFulfilled: true,
      transitStage: TransitStage.delivered,
    );
    _requests[index] = updated;
    FirebaseService.saveRequest(updated);
    notifyListeners();
  }

  /// Cancel and remove a posted blood request
  Future<void> cancelBloodRequest(String requestId) async {
    _requests.removeWhere((r) => r.id == requestId);
    notifyListeners();
    try {
      await FirebaseService.deleteRequest(requestId);
    } catch (e) {
      debugPrint('Delete request skipped: $e');
    }
  }

  /// Requests posted by the current user that are due for a blood-received check-up
  List<BloodRequestModel> get pendingCheckupRequests =>
      myPostedRequests.where((req) => req.needsDeliveryCheckup).toList();

  /// Snooze the delivery check-up prompt when the user is still waiting
  void snoozeRequestCheckup(String requestId) {
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index == -1) return;
    final updated = _requests[index].copyWith(lastCheckupAt: DateTime.now());
    _requests[index] = updated;
    FirebaseService.saveRequest(updated);
    notifyListeners();
  }

  /// Smart backup donor scan: finds compatible, available, non-private donors within [maxRadiusKm]
  /// prioritized by: Recently Screened ✓ + Eligible Now + Closest Distance
  List<BackupDonorMatch> scanBackupDonorsForRequest(
    BloodRequestModel req, {
    double maxRadiusKm = 25.0,
  }) {
    final matches = <BackupDonorMatch>[];
    for (final donor in _donors) {
      if (donor.id == _currentUser.id) continue;
      if (donor.isPrivateMode || !donor.isDonor || !donor.isAvailable) continue;
      if (!BloodCompatibility.isCompatible(donor.bloodGroup, req.bloodGroup)) continue;

      final dist = calculateDistance(req.latitude, req.longitude, donor.latitude, donor.longitude);
      if (dist <= maxRadiusKm) {
        matches.add(BackupDonorMatch(donor: donor, distanceKm: dist));
      }
    }

    matches.sort((a, b) {
      final aScore = (a.isEligibleNow ? 2 : 0) + (a.isRecentlyScreened ? 1 : 0);
      final bScore = (b.isEligibleNow ? 2 : 0) + (b.isRecentlyScreened ? 1 : 0);
      if (aScore != bScore) return bScore.compareTo(aScore);
      return a.distanceKm.compareTo(b.distanceKm);
    });
    return matches;
  }

  /// Renew an expired or expiring request for another 24 hours (or custom duration)
  void renewBloodRequest(String requestId, {int extendHours = 24}) {
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index == -1) return;
    final updated = _requests[index].copyWith(
      expiresAt: DateTime.now().add(Duration(hours: extendHours)),
    );
    _requests[index] = updated;
    FirebaseService.saveRequest(updated);
    notifyListeners();
  }

  /// Pledge a blood unit for a request (Fulfillment tracker)
  bool pledgeDonation(String requestId) {
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index != -1) {
      final req = _requests[index];
      if (req.unitsFulfilled < req.unitsNeeded) {
        final updatedFulfilled = req.unitsFulfilled + 1;
        _requests[index] = req.copyWith(
          unitsFulfilled: updatedFulfilled,
          isFulfilled: updatedFulfilled >= req.unitsNeeded,
        );

        // Update user stats
        _currentUser = _currentUser.copyWith(
          totalDonations: _currentUser.totalDonations + 1,
          livesSaved: _currentUser.livesSaved + 3,
        );

        FirebaseService.saveRequest(_requests[index]);
        _syncUserToFirestore();
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  /// Advance Transit Stage for simulation demo
  void advanceTransitStage(String requestId) {
    final index = _requests.indexWhere((r) => r.id == requestId);
    if (index != -1) {
      final req = _requests[index];
      TransitStage nextStage;
      switch (req.transitStage) {
        case TransitStage.pledged:
          nextStage = TransitStage.testing;
          break;
        case TransitStage.testing:
          nextStage = TransitStage.inTransit;
          break;
        case TransitStage.inTransit:
          nextStage = TransitStage.delivered;
          break;
        case TransitStage.delivered:
          nextStage = TransitStage.pledged; // cycle back for demo
          break;
      }
      _requests[index] = req.copyWith(
        transitStage: nextStage,
        isFulfilled: nextStage == TransitStage.delivered,
      );
      FirebaseService.saveRequest(_requests[index]);
      notifyListeners();
    }
  }

  /// Add Emergency Contact (Family Next of Kin)
  void addEmergencyContact({
    required String name,
    required String phone,
    required String relationship,
  }) {
    final newContact = EmergencyContactModel(
      id: 'ec_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phone: phone,
      relationship: relationship,
    );
    final updatedList = List<EmergencyContactModel>.from(_currentUser.emergencyContacts)..add(newContact);
    _currentUser = _currentUser.copyWith(emergencyContacts: updatedList);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Remove Emergency Contact
  void removeEmergencyContact(String id) {
    final updatedList = _currentUser.emergencyContacts.where((c) => c.id != id).toList();
    _currentUser = _currentUser.copyWith(emergencyContacts: updatedList);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Send SOS SMS to Emergency Family Contacts
  Future<void> sendSosToFamilyContacts({
    required String patientName,
    required String hospitalName,
    required String bloodGroup,
  }) async {
    if (_currentUser.emergencyContacts.isEmpty) return;
    final firstContact = _currentUser.emergencyContacts.first;
    final cleanPhone = firstContact.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final mapsLink = 'https://maps.google.com/?q=$_currentLat,$_currentLng';
    final message =
        'REDDROP SOS ALERT: Emergency blood ($bloodGroup) requested for $patientName at $hospitalName. My live GPS: $mapsLink';

    final Uri smsUri = Uri.parse('sms:$cleanPhone?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }

  /// Book hospital donation appointment slot
  void bookAppointment({
    required String hospitalId,
    required String hospitalName,
    required String hospitalAddress,
    required DateTime date,
    required String timeSlot,
  }) {
    final newApt = AppointmentModel(
      id: 'apt_${DateTime.now().millisecondsSinceEpoch}',
      hospitalId: hospitalId,
      hospitalName: hospitalName,
      hospitalAddress: hospitalAddress,
      date: date,
      timeSlot: timeSlot,
      donorName: _currentUser.name,
      bloodGroup: _currentUser.bloodGroup,
      status: 'Confirmed',
    );

    _appointments.insert(0, newApt);
    FirebaseService.saveAppointment(newApt, donorUid: _currentUser.id);
    notifyListeners();
  }

  /// Cancel an appointment
  void cancelAppointment(String id) {
    _appointments.removeWhere((a) => a.id == id);
    FirebaseService.deleteAppointment(id);
    notifyListeners();
  }

  /// Toggle reminder for a mobile blood drive
  void toggleDriveReminder(String id) {
    final index = _bloodDrives.indexWhere((d) => d.id == id);
    if (index != -1) {
      final drive = _bloodDrives[index];
      _bloodDrives[index] = drive.copyWith(isReminderSet: !drive.isReminderSet);
      notifyListeners();
    }
  }

  /// Gamification: Unlockable Donor Badges
  List<DonorBadgeModel> get donorBadges {
    return [
      DonorBadgeModel(
        id: 'badge_first_drop',
        title: 'First Drop',
        description: 'Completed your first voluntary blood donation',
        icon: Icons.water_drop,
        badgeColor: const Color(0xFFCD7F32), // Bronze
        isUnlocked: _currentUser.totalDonations >= 1,
        requirement: '1 Donation completed',
      ),
      DonorBadgeModel(
        id: 'badge_life_guardian',
        title: 'Life Guardian',
        description: 'Successfully donated blood 3 or more times',
        icon: Icons.shield,
        badgeColor: const Color(0xFFC0C0C0), // Silver
        isUnlocked: _currentUser.totalDonations >= 3,
        requirement: '3 Donations completed',
      ),
      DonorBadgeModel(
        id: 'badge_golden_savior',
        title: 'Golden Savior',
        description: 'Reached 5 donations milestone! Exceptional lifesaver',
        icon: Icons.emoji_events,
        badgeColor: const Color(0xFFFFD700), // Gold
        isUnlocked: _currentUser.totalDonations >= 5,
        requirement: '5 Donations completed',
      ),
      DonorBadgeModel(
        id: 'badge_rare_blood',
        title: 'Rare Blood Hero',
        description: 'Bearer of critical negative Rh factor blood group',
        icon: Icons.star,
        badgeColor: const Color(0xFFAB47BC), // Purple
        isUnlocked: _currentUser.bloodGroup.contains('-'),
        requirement: 'Rh-Negative blood group',
      ),
      DonorBadgeModel(
        id: 'badge_medical_clear',
        title: 'Medical Clearance',
        description: 'Passed 30-sec safety and eligibility evaluation',
        icon: Icons.verified_user,
        badgeColor: const Color(0xFF2E7D32), // Green
        isUnlocked: _currentUser.isHealthQuizPassed,
        requirement: 'Pass Health Quiz',
      ),
    ];
  }

  /// Open turn-by-turn navigation in external maps app
  Future<void> openTurnByTurnDirections(double destLat, double destLng) async {
    final Uri googleMapsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng',
    );
    if (await canLaunchUrl(googleMapsUrl)) {
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    }
  }

  /// Trigger CODE RED Emergency SOS!
  void triggerCodeRed({
    required String patientName,
    required String bloodGroup,
    required int unitsNeeded,
    required String hospitalName,
    required String note,
    required String contactPhone,
  }) {
    final now = DateTime.now();
    final newCodeRed = BloodRequestModel(
      id: 'code_red_${now.millisecondsSinceEpoch}',
      requesterId: _currentUser.id,
      patientName: patientName,
      requesterName: _currentUser.name,
      phone: contactPhone.isNotEmpty ? contactPhone : _currentUser.phone,
      bloodGroup: bloodGroup,
      unitsNeeded: unitsNeeded,
      unitsFulfilled: 0,
      hospitalName: hospitalName,
      note: note,
      latitude: _currentLat,
      longitude: _currentLng,
      urgency: RequestUrgency.critical,
      isCodeRed: true,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
    );

    _requests.insert(0, newCodeRed);
    FirebaseService.saveRequest(newCodeRed);
    notifyListeners();
  }

  /// Create a normal blood request
  void createBloodRequest({
    required String patientName,
    required String bloodGroup,
    required int unitsNeeded,
    required String hospitalName,
    required String note,
    required String contactPhone,
    required RequestUrgency urgency,
    DateTime? expiresAt,
  }) {
    final now = DateTime.now();
    final defaultHours = urgency == RequestUrgency.within24Hours ? 48 : 24;
    final newReq = BloodRequestModel(
      id: 'req_${now.millisecondsSinceEpoch}',
      requesterId: _currentUser.id,
      patientName: patientName,
      requesterName: _currentUser.name,
      phone: contactPhone.isNotEmpty ? contactPhone : _currentUser.phone,
      bloodGroup: bloodGroup,
      unitsNeeded: unitsNeeded,
      unitsFulfilled: 0,
      hospitalName: hospitalName,
      note: note,
      latitude: _currentLat + (math.Random().nextDouble() * 0.02 - 0.01),
      longitude: _currentLng + (math.Random().nextDouble() * 0.02 - 0.01),
      urgency: urgency,
      isCodeRed: false,
      createdAt: now,
      expiresAt: expiresAt ?? now.add(Duration(hours: defaultHours)),
    );

    _requests.insert(0, newReq);
    FirebaseService.saveRequest(newReq);
    notifyListeners();
  }

  // ===========================================================================
  // REAL FIREBASE AUTHENTICATION & FIRESTORE SYNC (SPARK PLAN)
  // ===========================================================================

  /// Register a real User account in Firebase Auth + Firestore
  Future<String?> registerUserWithFirebase({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String bloodGroup,
    required bool showOnMapAlways,
  }) async {
    if (!FirebaseService.isAvailable) {
      registerAsUser(
        name: name,
        email: email,
        phone: phone,
        bloodGroup: bloodGroup,
        showOnMapAlways: showOnMapAlways,
      );
      return null;
    }

    try {
      final cred = await FirebaseService.signUpWithEmail(email, password);
      final uid = cred.user!.uid;

      _accountRole = AccountRole.user;
      _isFirebaseAuthenticated = true;
      _currentUser = UserModel(
        id: uid,
        name: name.trim().isNotEmpty ? name.trim() : 'RedDrop Donor',
        email: email.trim(),
        phone: phone.trim().isNotEmpty ? phone.trim() : '+880 1700-000000',
        bloodGroup: bloodGroup,
        role: AccountRole.user,
        isDonor: showOnMapAlways,
        isAvailable: showOnMapAlways,
        broadcastLiveLocation: showOnMapAlways,
        latitude: _currentLat,
        longitude: _currentLng,
        totalDonations: 0,
        livesSaved: 0,
        emergencyContacts: _currentUser.emergencyContacts,
      );

      await FirebaseService.saveUserProfile(_currentUser, hidePhone: _hidePhoneNumber);
      await _loadAuthenticatedUserProfile(uid);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return FirebaseService.mapAuthError(e);
    } catch (e) {
      return 'Registration failed: $e';
    }
  }

  /// Register a real Blood Bank account in Firebase Auth + Firestore
  Future<String?> registerBloodBankWithFirebase({
    required String facilityName,
    required String email,
    required String password,
    required String phone,
    required String address,
    required String licenseId,
  }) async {
    if (!FirebaseService.isAvailable) {
      registerAsBloodBank(
        facilityName: facilityName,
        email: email,
        phone: phone,
        address: address,
        licenseId: licenseId,
      );
      return null;
    }

    try {
      final cred = await FirebaseService.signUpWithEmail(email, password);
      final uid = cred.user!.uid;

      _accountRole = AccountRole.bloodBank;
      _isFirebaseAuthenticated = true;
      _bloodBankLicenseId = licenseId.trim().isNotEmpty ? licenseId.trim() : 'DGHS-BB-2026-8841';

      final bankName = facilityName.trim().isNotEmpty ? facilityName.trim() : 'RedDrop Blood Bank';
      final bankPhone = phone.trim().isNotEmpty ? phone.trim() : '+880 1711-009988';
      final bankAddress = address.trim().isNotEmpty ? address.trim() : 'Dhaka Medical Hub';
      final hospitalId = 'bank_$uid';

      final newFacility = HospitalModel(
        id: hospitalId,
        name: bankName,
        address: bankAddress,
        phone: bankPhone,
        latitude: _currentLat + 0.006,
        longitude: _currentLng + 0.005,
        isBloodBank: true,
        isVerified: false,
        licenseId: _bloodBankLicenseId,
        inventory: {
          'A+': 0,
          'A-': 0,
          'B+': 0,
          'B-': 0,
          'AB+': 0,
          'AB-': 0,
          'O+': 0,
          'O-': 0,
        },
      );

      _managedHospitalId = hospitalId;
      _hospitals.removeWhere((h) => h.id == hospitalId);
      _hospitals.insert(0, newFacility);

      _currentUser = UserModel(
        id: uid,
        name: bankName,
        email: email.trim(),
        phone: bankPhone,
        bloodGroup: 'O+',
        role: AccountRole.bloodBank,
        isDonor: false,
        isAvailable: false,
        broadcastLiveLocation: false,
        latitude: _currentLat,
        longitude: _currentLng,
        totalDonations: 0,
        livesSaved: 0,
        emergencyContacts: const [],
      );

      await FirebaseService.saveHospital(newFacility);
      await FirebaseService.saveUserProfile(
        _currentUser,
        managedHospitalId: hospitalId,
        licenseId: _bloodBankLicenseId,
      );
      await _loadAuthenticatedUserProfile(uid);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return FirebaseService.mapAuthError(e);
    } catch (e) {
      return 'Blood Bank registration failed: $e';
    }
  }

  /// Sign in using real Firebase Auth and load User or Blood Bank profile
  Future<String?> signInWithFirebase({
    required String email,
    required String password,
    required AccountRole selectedRole,
  }) async {
    if (!FirebaseService.isAvailable) {
      signInWithRole(email: email, role: selectedRole);
      return null;
    }

    try {
      final cred = await FirebaseService.signInWithEmail(email, password);
      final uid = cred.user!.uid;
      await _loadAuthenticatedUserProfile(uid);

      // Update GPS coordinates on login
      _currentUser = _currentUser.copyWith(
        latitude: _currentLat,
        longitude: _currentLng,
      );
      _syncUserToFirestore();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return FirebaseService.mapAuthError(e);
    } catch (e) {
      return 'Sign in failed: $e';
    }
  }

  /// Sign out from Firebase (or guest session) and reset session-private state
  Future<void> signOut() async {
    await FirebaseService.signOut();
    _isFirebaseAuthenticated = false;
    _donationsSub?.cancel();
    _chatsSub?.cancel();
    _accountRole = AccountRole.user;
    _donationHistory = [];
    _chatThreads = [];
    _hidePhoneNumber = false;
    _wearableVitals = null;
    _wearableStatusMessage = null;
    _wearableNeedsInstall = false;
    _dailyDonationReminderEnabled = true;
    _isEmergencyGuestMode = false;
    _currentUser = UserModel(
      id: 'guest',
      name: 'Guest User',
      email: '',
      phone: '',
      bloodGroup: 'O+',
      latitude: _currentLat,
      longitude: _currentLng,
    );
    notifyListeners();
  }

  /// Create and publish a real community Blood Drive
  void createBloodDrive({
    required String title,
    required String organizer,
    required String location,
    required String date,
    required String time,
    String perk = '',
  }) {
    final drive = BloodDriveModel(
      id: 'drive_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      organizer: organizer.trim().isNotEmpty ? organizer.trim() : _currentUser.name,
      location: location.trim(),
      date: date.trim(),
      time: time.trim(),
      registeredDonors: 1,
      perk: perk.trim(),
    );
    _bloodDrives.insert(0, drive);
    FirebaseService.saveBloodDrive(drive);
    notifyListeners();
  }

  // ===========================================================================
  // DUAL-ROLE REGISTRATION & LOGIN (USER vs BLOOD BANK)
  // ===========================================================================

  /// Register as a regular User / Voluntary Donor (local/test fallback)
  void registerAsUser({
    required String name,
    required String email,
    required String phone,
    required String bloodGroup,
    required bool showOnMapAlways,
  }) {
    _accountRole = AccountRole.user;
    _currentUser = _currentUser.copyWith(
      name: name.isNotEmpty ? name : 'RedDrop User',
      email: email,
      phone: phone,
      bloodGroup: bloodGroup,
      role: AccountRole.user,
      isDonor: showOnMapAlways,
      isAvailable: showOnMapAlways,
      broadcastLiveLocation: showOnMapAlways,
    );
    notifyListeners();
  }

  /// Register as a Blood Bank / Hospital Facility (local/test fallback)
  void registerAsBloodBank({
    required String facilityName,
    required String email,
    required String phone,
    required String address,
    required String licenseId,
  }) {
    _accountRole = AccountRole.bloodBank;
    _bloodBankLicenseId = licenseId;

    final bankName = facilityName.isNotEmpty ? facilityName : 'Blood Bank Facility';
    final normalizedLicense = licenseId.trim();
    final newFacility = HospitalModel(
      id: 'bank_${DateTime.now().millisecondsSinceEpoch}',
      name: bankName,
      address: address,
      phone: phone,
      latitude: _currentLat,
      longitude: _currentLng,
      isBloodBank: true,
      isVerified: normalizedLicense.length >= 6,
      licenseId: normalizedLicense.isNotEmpty ? normalizedLicense : null,
      inventory: {
        'A+': 0, 'A-': 0, 'B+': 0, 'B-': 0,
        'AB+': 0, 'AB-': 0, 'O+': 0, 'O-': 0,
      },
    );

    _hospitals.insert(0, newFacility);
    _managedHospitalId = newFacility.id;

    _currentUser = _currentUser.copyWith(
      name: bankName,
      email: email,
      phone: phone,
      role: AccountRole.bloodBank,
    );

    notifyListeners();
  }

  /// Sign In with selected role (local/test fallback)
  void signInWithRole({
    required String email,
    required AccountRole role,
  }) {
    _accountRole = role;
    if (role == AccountRole.bloodBank) {
      final facility = managedBloodBank;
      _currentUser = _currentUser.copyWith(
        name: facility.name,
        email: email.isNotEmpty ? email : _currentUser.email,
        phone: facility.phone,
        role: AccountRole.bloodBank,
      );
    } else {
      _currentUser = _currentUser.copyWith(
        email: email.isNotEmpty ? email : _currentUser.email,
        role: AccountRole.user,
      );
    }
    notifyListeners();
  }

  /// Quick role switcher for demo/testing
  void switchAccountRole(AccountRole role) {
    signInWithRole(email: _currentUser.email, role: role);
  }

  // ===========================================================================
  // USER DASHBOARD: ALWAYS SHOW ON MAP & PERSONAL DETAILS
  // ===========================================================================

  bool get isShowingOnMapAlways =>
      _currentUser.isDonor && _currentUser.isAvailable && _currentUser.broadcastLiveLocation;

  /// Toggle showing up on the map at all times with blood group & contact info
  void setShowOnMapAlways(bool visible) {
    _currentUser = _currentUser.copyWith(
      isDonor: visible,
      isAvailable: visible,
      broadcastLiveLocation: visible,
    );
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Update user personal details
  void updatePersonalInfo({
    String? name,
    String? email,
    String? phone,
    String? bloodGroup,
  }) {
    _currentUser = _currentUser.copyWith(
      name: (name != null && name.trim().isNotEmpty) ? name.trim() : _currentUser.name,
      email: (email != null && email.trim().isNotEmpty) ? email.trim() : _currentUser.email,
      phone: (phone != null && phone.trim().isNotEmpty) ? phone.trim() : _currentUser.phone,
      bloodGroup: bloodGroup ?? _currentUser.bloodGroup,
    );
    notifyListeners();
    _syncUserToFirestore();
  }

  // ===========================================================================
  // BLOOD BANK DASHBOARD: STOCK INVENTORY & LOCAL DATABASE CONNECTOR
  // ===========================================================================

  HospitalModel get managedBloodBank {
    if (_hospitals.isEmpty) {
      return HospitalModel(
        id: 'bank_${_currentUser.id}',
        name: _currentUser.name.isNotEmpty ? _currentUser.name : 'Blood Bank Facility',
        address: 'Registered Facility',
        phone: _currentUser.phone,
        latitude: _currentLat,
        longitude: _currentLng,
        isBloodBank: true,
        inventory: const {
          'A+': 0, 'A-': 0, 'B+': 0, 'B-': 0,
          'AB+': 0, 'AB-': 0, 'O+': 0, 'O-': 0,
        },
      );
    }
    return _hospitals.firstWhere(
      (h) => h.id == _managedHospitalId,
      orElse: () => _hospitals.first,
    );
  }

  /// Adjust blood stock count for a specific blood group (+/- units)
  void adjustBloodBankStock(String bloodGroup, int delta) {
    final index = _hospitals.indexWhere((h) => h.id == managedBloodBank.id);
    if (index == -1) return;

    final facility = _hospitals[index];
    final updatedInventory = Map<String, int>.from(facility.inventory);
    final currentCount = updatedInventory[bloodGroup] ?? 0;
    updatedInventory[bloodGroup] = math.max(0, currentCount + delta);

    _hospitals[index] = HospitalModel(
      id: facility.id,
      name: facility.name,
      address: facility.address,
      phone: facility.phone,
      latitude: facility.latitude,
      longitude: facility.longitude,
      isBloodBank: facility.isBloodBank,
      inventory: updatedInventory,
    );
    FirebaseService.saveHospital(_hospitals[index]);
    notifyListeners();
  }

  /// Connect to Blood Bank Local Database (e.g. HL7/FHIR, PostgreSQL, MySQL, CSV/SQLite)
  void connectLocalDatabase({
    required String dbType,
    required String endpoint,
    bool autoSync = true,
  }) {
    _isLocalDbConnected = true;
    _localDbType = dbType;
    _localDbEndpoint = endpoint.trim().isNotEmpty ? endpoint.trim() : _localDbEndpoint;
    _autoSyncLocalDb = autoSync;
    _lastLocalDbSync = DateTime.now();
    _syncedDbRecordsCount = managedBloodBank.totalUnitsAvailable;
    notifyListeners();
  }

  /// Trigger manual sync with local database
  void syncLocalDatabaseNow() {
    if (!_isLocalDbConnected) return;
    _lastLocalDbSync = DateTime.now();
    _syncedDbRecordsCount = managedBloodBank.totalUnitsAvailable;
    notifyListeners();
  }

  /// Disconnect local database connector
  void disconnectLocalDatabase() {
    _isLocalDbConnected = false;
    notifyListeners();
  }

  /// Latest donation record containing mini-physical vitals
  DonationRecordModel? get latestVitalsRecord {
    for (final rec in _donationHistory) {
      if (rec.hasVitals) return rec;
    }
    return null;
  }

  /// Log a new blood donation or mini-physical health vitals record
  void logDonationWithVitals({
    required String facilityName,
    String componentType = 'Whole Blood',
    double? hemoglobinGdL,
    String? bloodPressure,
    int? pulseBpm,
    String? screeningNotes,
    bool incrementDonationCount = true,
  }) {
    final now = DateTime.now();
    final record = DonationRecordModel(
      id: 'don_rec_${now.millisecondsSinceEpoch}',
      date: now,
      facilityName: facilityName.trim().isNotEmpty ? facilityName.trim() : 'RedDrop Verified Clinic',
      bloodGroup: _currentUser.bloodGroup,
      componentType: componentType,
      units: 1,
      certificateId: 'CERT-RD-${now.year}-${(now.millisecondsSinceEpoch % 900) + 100}',
      hemoglobinGdL: hemoglobinGdL,
      bloodPressure: (bloodPressure != null && bloodPressure.trim().isNotEmpty)
          ? bloodPressure.trim()
          : null,
      pulseBpm: pulseBpm,
      screeningNotes: screeningNotes,
    );

    _donationHistory.insert(0, record);
    if (incrementDonationCount) {
      _currentUser = _currentUser.copyWith(
        lastDonationDate: now,
        lastScreenedAt: now,
        totalDonations: _currentUser.totalDonations + 1,
        livesSaved: _currentUser.livesSaved + 3,
      );
    }
    if (FirebaseService.isAvailable && _isFirebaseAuthenticated) {
      FirebaseService.saveDonationRecord(_currentUser.id, record);
      _syncUserToFirestore();
    }
    notifyListeners();
  }

  /// Check in an incoming donor appointment, record mini-physical vitals, and add 1 unit to stock
  void completeDonorAppointment(
    String appointmentId,
    String bloodGroup, {
    double? hemoglobinGdL,
    String? bloodPressure,
    int? pulseBpm,
  }) {
    adjustBloodBankStock(bloodGroup, 1);
    final idx = _appointments.indexWhere((a) => a.id == appointmentId);
    if (idx != -1) {
      final apt = _appointments[idx];
      _appointments[idx] = AppointmentModel(
        id: apt.id,
        hospitalId: apt.hospitalId,
        hospitalName: apt.hospitalName,
        hospitalAddress: apt.hospitalAddress,
        date: apt.date,
        timeSlot: apt.timeSlot,
        donorName: apt.donorName,
        bloodGroup: apt.bloodGroup,
        status: 'Completed',
      );
      FirebaseService.saveAppointment(_appointments[idx]);

      // Also store vitals in donation history if donor is current user or for demo visibility
      if (hemoglobinGdL != null || bloodPressure != null || pulseBpm != null) {
        final rec = DonationRecordModel(
          id: 'don_rec_${DateTime.now().millisecondsSinceEpoch}',
          date: DateTime.now(),
          facilityName: apt.hospitalName,
          bloodGroup: bloodGroup,
          componentType: 'Whole Blood',
          units: 1,
          certificateId: 'CERT-RD-${DateTime.now().year}-CHK',
          hemoglobinGdL: hemoglobinGdL,
          bloodPressure: bloodPressure,
          pulseBpm: pulseBpm,
          screeningNotes: 'Verified at ${apt.hospitalName} check-in',
        );
        _donationHistory.insert(0, rec);
        if (FirebaseService.isAvailable && _isFirebaseAuthenticated) {
          FirebaseService.saveDonationRecord(_currentUser.id, rec);
        }
      }
    }
    notifyListeners();
  }

  // ===========================================================================
  // IN-APP CHAT & PRIVACY CONTROLS
  // ===========================================================================

  /// Toggle masking user's phone number so others must message via In-App Chat
  void toggleHidePhoneNumber(bool hide) {
    _hidePhoneNumber = hide;
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Open an existing chat thread with a peer or create a new one
  ChatThreadModel openOrCreateChatThread({
    required String peerId,
    required String peerName,
    required String peerBloodGroup,
    required String peerRoleLabel,
    String peerPhone = '',
    bool isPhoneMasked = false,
    String? requestId,
  }) {
    final useRealThreadId = FirebaseService.isAvailable &&
        _isFirebaseAuthenticated &&
        !peerId.startsWith('req_') &&
        !peerId.startsWith('donor_');

    final targetThreadId = useRealThreadId
        ? FirebaseService.buildDirectThreadId(_currentUser.id, peerId)
        : null;

    final existingIdx = _chatThreads.indexWhere(
      (t) => t.peerId == peerId || (targetThreadId != null && t.id == targetThreadId),
    );
    if (existingIdx != -1) {
      final existing = _chatThreads[existingIdx].copyWith(unreadCount: 0);
      _chatThreads[existingIdx] = existing;
      notifyListeners();
      return existing;
    }

    final newThreadId =
        targetThreadId ?? 'chat_${peerId}_${DateTime.now().millisecondsSinceEpoch}';

    final newThread = ChatThreadModel(
      id: newThreadId,
      peerId: peerId,
      peerName: peerName,
      peerBloodGroup: peerBloodGroup,
      peerRoleLabel: peerRoleLabel,
      peerPhone: peerPhone,
      isPhoneMasked: isPhoneMasked,
      requestId: requestId,
      unreadCount: 0,
      messages: [
        ChatMessageModel(
          id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
          senderId: 'system',
          senderName: 'RedDrop Secure Chat',
          text: 'Connected securely with $peerName ($peerBloodGroup). You can coordinate hospital gate, timing, and GPS here.',
          timestamp: DateTime.now(),
          isFromMe: false,
          isSystemAlert: true,
        ),
      ],
    );

    _chatThreads.insert(0, newThread);

    if (useRealThreadId) {
      FirebaseService.upsertChatThreadMetadata(
        threadId: newThreadId,
        participantIds: [_currentUser.id, peerId],
        myUid: _currentUser.id,
        myName: _currentUser.name,
        myBloodGroup: _currentUser.bloodGroup,
        peerId: peerId,
        peerName: peerName,
        peerBloodGroup: peerBloodGroup,
        peerRoleLabel: peerRoleLabel,
        peerPhone: peerPhone,
        isPhoneMasked: isPhoneMasked,
        requestId: requestId,
      );
    }

    notifyListeners();
    return newThread;
  }

  /// Mark thread as read
  void markThreadAsRead(String threadId) {
    final idx = _chatThreads.indexWhere((t) => t.id == threadId);
    if (idx != -1 && _chatThreads[idx].unreadCount > 0) {
      _chatThreads[idx] = _chatThreads[idx].copyWith(unreadCount: 0);
      notifyListeners();
    }
  }

  /// Send a chat message inside a thread
  void sendChatMessage({
    required String threadId,
    required String text,
    bool isSystemAlert = false,
  }) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;

    final idx = _chatThreads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;

    final thread = _chatThreads[idx];
    final newMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      senderId: _currentUser.id,
      senderName: _currentUser.name,
      text: cleanText,
      timestamp: DateTime.now(),
      isFromMe: true,
      isSystemAlert: isSystemAlert,
    );

    final updatedMessages = List<ChatMessageModel>.from(thread.messages)..add(newMsg);
    _chatThreads.removeAt(idx);
    _chatThreads.insert(0, thread.copyWith(messages: updatedMessages, unreadCount: 0));

    if (FirebaseService.isAvailable && _isFirebaseAuthenticated && threadId.startsWith('direct_')) {
      FirebaseService.sendChatMessageToFirestore(threadId: threadId, msg: newMsg);
    }

    notifyListeners();
  }

  /// Simulate a realistic reply from the peer (called cleanly by UI timer)
  void receiveSimulatedPeerReply({
    required String threadId,
    required String replyText,
  }) {
    final idx = _chatThreads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;

    final thread = _chatThreads[idx];
    final replyMsg = ChatMessageModel(
      id: 'reply_${DateTime.now().millisecondsSinceEpoch}',
      senderId: thread.peerId,
      senderName: thread.peerName,
      text: replyText,
      timestamp: DateTime.now(),
      isFromMe: false,
    );

    final updatedMessages = List<ChatMessageModel>.from(thread.messages)..add(replyMsg);
    _chatThreads[idx] = thread.copyWith(messages: updatedMessages);
    notifyListeners();
  }

  /// Share user's live GPS location inside the active chat thread
  void shareLocationInChat(String threadId) {
    final mapsLink = 'https://maps.google.com/?q=$_currentLat,$_currentLng';
    sendChatMessage(
      threadId: threadId,
      text: '📍 Shared Live GPS Location: $mapsLink',
      isSystemAlert: true,
    );
  }

  // ===========================================================================
  // WEARABLE SYNC (GOOGLE / SAMSUNG HEALTH CONNECT), DAILY REMINDER & READINESS
  // ===========================================================================

  /// Update when the user last donated blood (updates cooldown countdown)
  void updateLastDonationDate(DateTime? date, {DonationType? donationType}) {
    _currentUser = _currentUser.copyWith(
      lastDonationDate: date,
      clearLastDonationDate: date == null,
      lastDonationType: donationType ?? _currentUser.lastDonationType,
    );
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Update the donor's component type (Whole Blood, Power Red, Platelets, Plasma)
  void updateDonationType(DonationType donationType) {
    _currentUser = _currentUser.copyWith(lastDonationType: donationType);
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Enable or disable the daily countdown reminder to the next donation day
  void toggleDailyDonationReminder(bool enabled) {
    _dailyDonationReminderEnabled = enabled;
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Connect to Android Health Connect (Google / Samsung Health) and import live wearable vitals
  Future<WearableSyncOutcome> syncWearableHealthData() async {
    _isSyncingWearable = true;
    _wearableNeedsInstall = false;
    notifyListeners();

    final outcome = await WearableHealthService.syncLatestWearableVitals();

    _isSyncingWearable = false;
    _wearableNeedsInstall = outcome.needsHealthConnectInstall;
    _wearableStatusMessage = outcome.message;
    if (outcome.snapshot != null) {
      _wearableVitals = outcome.snapshot;
      _syncUserToFirestore();
    }
    notifyListeners();
    return outcome;
  }

  /// Prompt user to install/update Google Health Connect on Android 9-13
  Future<void> installHealthConnectProvider() async {
    await WearableHealthService.promptInstallHealthConnect();
  }

  /// Apply a wearable snapshot directly (for testability or manual sensor refresh)
  void setWearableVitalsSnapshot(WearableVitalsSnapshot? snapshot) {
    _wearableVitals = snapshot;
    _wearableStatusMessage = snapshot != null
        ? 'Synced from ${snapshot.sourceApp}'
        : null;
    notifyListeners();
    _syncUserToFirestore();
  }

  /// Combined readiness engine merging:
  /// 1) Last donation 90-day cooldown
  /// 2) Provided medical quiz & recorded Hemoglobin
  /// 3) Live wearable vitals from Google/Samsung Health Connect (Pulse, BP, SpO2)
  DonationReadinessReport get donationReadinessReport {
    final daysRemaining = _currentUser.daysUntilEligible;
    final requiredDays = _currentUser.requiredCooldownDays;
    final donationLabel = _currentUser.lastDonationType.label;
    final nextDate = nextEligibleDonationDate;
    final latestClinic = latestVitalsRecord;
    final wearable = _wearableVitals;

    final checks = <ReadinessCheckItem>[];
    final bn = _isBangla;

    // 1. Cooldown check
    checks.add(
      ReadinessCheckItem(
        title: bn ? '$requiredDays-দিনের বিরতি ($donationLabel)' : '$requiredDays-Day Recovery ($donationLabel)',
        detail: daysRemaining == 0
            ? (_currentUser.lastDonationDate == null
                ? (bn ? 'সাম্প্রতিক রক্তদানের তথ্য নেই — তারিখ অনুযায়ী উপযুক্ত' : 'No recent donation recorded — eligible by date')
                : (bn ? 'সর্বশেষ $donationLabel রক্তদানের পর $requiredDays+ দিন পূর্ণ হয়েছে' : '$requiredDays+ days elapsed since last $donationLabel donation'))
            : (bn ? 'পরবর্তী রক্তদানের জন্য আর $daysRemaining দিন বাকি' : '$daysRemaining days left until eligible date'),
        passed: daysRemaining == 0,
      ),
    );

    // 2. Provided Pre-Donation Health Quiz
    checks.add(
      ReadinessCheckItem(
        title: bn ? 'প্রাথমিক স্বাস্থ্য যাচাই' : 'Pre-Donation Safety Screening',
        detail: _currentUser.isHealthQuizPassed
            ? (bn ? 'ওজন ≥ ৫০ কেজি ও স্বাস্থ্য চেকলিস্ট সম্পন্ন' : 'Weight ≥ 50 kg & health checklist cleared')
            : (bn ? '৩০ সেকেন্ডের স্বাস্থ্য কুইজ সম্পন্ন করুন' : 'Complete the 30-second health screening quiz'),
        passed: _currentUser.isHealthQuizPassed ? true : null,
      ),
    );

    // 3. Recorded Hemoglobin (if available from clinic/vitals log)
    final hb = latestClinic?.hemoglobinGdL;
    checks.add(
      ReadinessCheckItem(
        title: bn ? 'হিমোগ্লোবিন মাত্রা' : 'Hemoglobin Level',
        detail: hb == null
            ? (bn ? 'এখনও পরিমাপ করা হয়নি (ক্লিনিকে ≥ ১২.৫ g/dL প্রয়োজন)' : 'Not measured yet (tested at clinic: ≥ 12.5 g/dL required)')
            : '${hb.toStringAsFixed(1)} g/dL (${hb >= 12.5 ? (bn ? "স্বাভাবিক" : "Healthy") : (bn ? "১২.৫ g/dL এর নিচে" : "Below 12.5 g/dL minimum")})',
        passed: hb == null ? null : hb >= 12.5,
      ),
    );

    // 4. Live Wearable Pulse (Heart Rate)
    final hr = wearable?.heartRateBpm;
    checks.add(
      ReadinessCheckItem(
        title: bn ? 'স্মার্টওয়াচ পালস রেট' : 'Wearable Pulse Rate',
        detail: hr == null
            ? (bn ? 'গুগল / স্যামসাং হেলথ সংযুক্ত করুন (৫০–১০০ bpm)' : 'Connect Google / Samsung Health to check (50–100 bpm)')
            : '$hr bpm (${wearable!.isPulseInDonationRange ? (bn ? "স্বাভাবিক বিশ্রাম পালস" : "Normal resting range") : (bn ? "৫০–১০০ bpm সীমার বাইরে" : "Outside 50–100 bpm range")})',
        passed: hr == null ? null : wearable!.isPulseInDonationRange,
      ),
    );

    // 5. Live Wearable Blood Pressure
    final bp = wearable?.bloodPressureFormatted;
    checks.add(
      ReadinessCheckItem(
        title: bn ? 'স্মার্টওয়াচ রক্তচাপ (BP)' : 'Wearable Blood Pressure',
        detail: bp == null
            ? (bn ? 'সমর্থিত ওয়াচ/কাফ থেকে সিঙ্ক করুন (৯০–১৮০ / ৫০–১০০)' : 'Sync watch/cuff reading if supported (90–180 / 50–100 mmHg)')
            : '$bp mmHg (${wearable!.isBpInDonationRange ? (bn ? "নিরাপদ সীমার মধ্যে" : "Within safe donation range") : (bn ? "নিরাপদ রক্তচাপের বাইরে" : "Outside safe BP threshold")})',
        passed: bp == null ? null : wearable!.isBpInDonationRange,
      ),
    );

    // 6. Live Wearable Oxygen Saturation (SpO2)
    final spo2 = wearable?.oxygenSaturationPct;
    if (spo2 != null) {
      checks.add(
        ReadinessCheckItem(
          title: bn ? 'রক্তে অক্সিজেন (SpO2)' : 'Wearable Blood Oxygen (SpO2)',
          detail: '${spo2.toStringAsFixed(1)}% (${wearable!.isSpo2Healthy ? (bn ? "সুস্থ ≥ ৯৫%" : "Healthy ≥ 95%") : (bn ? "কম অক্সিজেন" : "Low oxygen saturation")})',
          passed: wearable.isSpo2Healthy,
        ),
      );
    }

    // Determine final combined verdict
    final bool hasMedicalFailure =
        (hb != null && hb < 12.5) ||
        (wearable != null && !wearable.allAvailableVitalsHealthy);

    if (daysRemaining > 0) {
      return DonationReadinessReport(
        status: DonationReadinessStatus.cooldownWaiting,
        daysRemaining: daysRemaining,
        nextEligibleDate: nextDate,
        checks: checks,
        headline: bn
            ? 'অপেক্ষার সময়: আর $daysRemaining দিন বাকি'
            : 'WAITING PERIOD: $daysRemaining ${daysRemaining == 1 ? "DAY" : "DAYS"} LEFT',
        summary: bn
            ? '$requiredDays-দিনের সুস্থতার বিরতি পর্যন্ত প্রতিদিন কাউন্টডাউন চলছে। রক্তদানের দিনে স্মার্টওয়াচ দিয়ে লাইভ চেকআপ করুন।'
            : 'Counting down every day until your body completes the $requiredDays-day recovery interval. On Donation Day, run your live wearable checkup.',
      );
    }

    if (hasMedicalFailure) {
      return DonationReadinessReport(
        status: DonationReadinessStatus.cautionDeferred,
        daysRemaining: 0,
        nextEligibleDate: nextDate,
        checks: checks,
        headline: bn ? 'স্বাস্থ্য সতর্কতা — বিশ্রাম প্রয়োজন' : 'HEALTH CHECKUP CAUTION — REST ADVISED',
        summary: bn
            ? 'আপনার এক বা একাধিক স্বাস্থ্য তথ্য (পালস, রক্তচাপ, SpO2 বা হিমোগ্লোবিন) নিরাপদ সীমার বাইরে। বিশ্রাম নিয়ে আবার সিঙ্ক করুন।'
            : 'One or more recorded vitals (Pulse, BP, SpO2, or Hemoglobin) are outside safe blood donation limits. Rest and re-sync your wearable.',
      );
    }

    if (!_currentUser.isHealthQuizPassed || wearable == null || !wearable.hasAnyReadings) {
      return DonationReadinessReport(
        status: DonationReadinessStatus.needsWearableCheckup,
        daysRemaining: 0,
        nextEligibleDate: nextDate,
        checks: checks,
        headline: bn ? 'রক্তদানের দিন — লাইভ চেকআপ করুন' : 'DONATION DAY — RUN LIVE WEARABLE CHECKUP',
        summary: bn
            ? 'আপনার বিরতি সম্পন্ন হয়েছে! চূড়ান্ত "রক্তদানের জন্য প্রস্তুত" ছাড়পত্র পেতে গুগল / স্যামসাং হেলথ সিঙ্ক করুন ও কুইজ দিন।'
            : 'Your recovery interval is complete! Connect Google / Samsung Health and pass the health quiz to receive final "OK to Donate Blood" clearance.',
      );
    }

    return DonationReadinessReport(
      status: DonationReadinessStatus.readyOkToDonate,
      daysRemaining: 0,
      nextEligibleDate: nextDate,
      checks: checks,
      headline: bn ? 'রক্তদানের জন্য প্রস্তুত ✓' : 'OK TO DONATE BLOOD ✓',
      summary: bn
          ? 'বিরতি সম্পন্ন, স্বাস্থ্য যাচাই উত্তীর্ণ এবং ${wearable.sourceApp} থেকে পাওয়া লাইভ তথ্য সম্পূর্ণ স্বাভাবিক!'
          : 'Cooldown complete, health screening passed, and live wearable vitals from ${wearable.sourceApp} are all in healthy ranges!',
    );
  }

  /// Build a formatted health summary for clinic nurses or emergency contacts
  String buildShareableHealthSummaryText() {
    final user = _currentUser;
    final report = donationReadinessReport;
    final wearable = _wearableVitals;
    final clinic = latestVitalsRecord;
    final dateFmt = DateFormat('MMM d, y');

    final buf = StringBuffer()
      ..writeln('RedDrop Donor Health & Readiness Summary')
      ..writeln('----------------------------------------')
      ..writeln('Donor: ${user.name} (${user.donorId})')
      ..writeln('Blood Group: ${user.bloodGroup}')
      ..writeln('Donation Type Interval: ${user.lastDonationType.label} (${user.requiredCooldownDays} days)')
      ..writeln(
        'Last Donation: ${user.lastDonationDate != null ? dateFmt.format(user.lastDonationDate!) : "None recorded"}',
      )
      ..writeln(
        'Next Eligible Date: ${report.nextEligibleDate != null ? dateFmt.format(report.nextEligibleDate!) : "Eligible Now"}',
      )
      ..writeln('Readiness Status: ${report.headline}')
      ..writeln('Pre-Donation Quiz: ${user.isHealthQuizPassed ? "Passed" : "Pending"}')
      ..writeln(
        'Clinic Hemoglobin: ${clinic?.hemoglobinGdL != null ? "${clinic!.hemoglobinGdL!.toStringAsFixed(1)} g/dL" : "Not recorded"}',
      );

    if (wearable != null) {
      buf
        ..writeln('Wearable Source: ${wearable.sourceApp}${wearable.deviceModel != null ? " (${wearable.deviceModel})" : ""}')
        ..writeln('Pulse: ${wearable.heartRateBpm != null ? "${wearable.heartRateBpm} bpm" : "Not synced"}')
        ..writeln('Blood Pressure: ${wearable.bloodPressureFormatted != null ? "${wearable.bloodPressureFormatted} mmHg" : "Not synced"}')
        ..writeln('SpO2: ${wearable.oxygenSaturationPct != null ? "${wearable.oxygenSaturationPct!.toStringAsFixed(1)}%" : "Not synced"}');
    } else {
      buf.writeln('Wearable Vitals: Not connected');
    }

    buf
      ..writeln('')
      ..writeln('Disclaimer: Advisory screening summary only. Final medical eligibility is determined by qualified clinic / blood bank staff.');
    return buf.toString();
  }

  /// Parse and verify a scanned RedDrop Donor Pass QR JSON payload
  QrDonorScanResult parseAndVerifyDonorQr(String rawPayload) {
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map<String, dynamic>) {
        return QrDonorScanResult.invalid('Invalid QR format: expected RedDrop Pass data.');
      }
      if (decoded['app'] != 'RedDrop') {
        return QrDonorScanResult.invalid('Not a recognized RedDrop Donor Pass QR code.');
      }
      final bloodGroup = (decoded['bloodGroup'] ?? '').toString().trim();
      if (!BloodCompatibility.bloodGroups.contains(bloodGroup)) {
        return QrDonorScanResult.invalid('Missing or invalid blood group in QR pass.');
      }
      return QrDonorScanResult(
        isValid: true,
        uid: (decoded['uid'] ?? '').toString(),
        donorId: (decoded['donorId'] ?? 'RD-PASS').toString(),
        name: (decoded['name'] ?? 'RedDrop Donor').toString(),
        bloodGroup: bloodGroup,
        phone: (decoded['phone'] ?? '').toString(),
        isEligible: decoded['isEligible'] as bool? ?? false,
        healthCleared: decoded['healthCleared'] as bool? ?? false,
        readinessHeadline: decoded['readinessHeadline'] as String?,
        wearableSummary: decoded['wearableSummary'] as String?,
      );
    } catch (_) {
      return QrDonorScanResult.invalid('Could not parse QR code. Ask donor to refresh Pass or use manual entry.');
    }
  }

  /// Complete a QR-verified donation from the Blood Bank Dashboard
  Future<void> completeQrVerifiedDonation({
    required QrDonorScanResult donor,
    required DonationType donationType,
    double? hemoglobinGdL,
    String? bloodPressure,
    int? pulseBpm,
    String? screeningNotes,
  }) async {
    final now = DateTime.now();
    final bank = managedBloodBank;
    adjustBloodBankStock(donor.bloodGroup, 1);

    final record = DonationRecordModel(
      id: 'don_qr_${now.millisecondsSinceEpoch}',
      date: now,
      facilityName: bank.name,
      bloodGroup: donor.bloodGroup,
      componentType: donationType.label,
      units: 1,
      certificateId: 'CERT-QR-${now.year}-${(now.millisecondsSinceEpoch % 900) + 100}',
      hemoglobinGdL: hemoglobinGdL,
      bloodPressure: (bloodPressure != null && bloodPressure.trim().isNotEmpty)
          ? bloodPressure.trim()
          : null,
      pulseBpm: pulseBpm,
      screeningNotes: screeningNotes ?? 'Verified via RedDrop Donor Pass QR (${donor.donorId})',
    );

    // If scanning our own pass or active local user, update their cooldown & history directly
    if (donor.uid == _currentUser.id || donor.donorId == _currentUser.donorId) {
      _donationHistory.insert(0, record);
      _currentUser = _currentUser.copyWith(
        lastDonationDate: now,
        lastDonationType: donationType,
        lastScreenedAt: now,
        totalDonations: _currentUser.totalDonations + 1,
        livesSaved: _currentUser.livesSaved + 3,
      );
      _syncUserToFirestore();
    }

    if (FirebaseService.isAvailable && _isFirebaseAuthenticated && donor.uid.isNotEmpty) {
      try {
        await FirebaseService.saveVerifiedScanDonation(
          donorUid: donor.uid,
          record: record,
        );
      } catch (e) {
        debugPrint('Verified scan Firebase write skipped: $e');
      }
    }

    notifyListeners();
  }

  // ===========================================================================
  // AUTH POLISH: PASSWORD RESET & EMAIL VERIFICATION
  // ===========================================================================

  Future<String?> sendPasswordReset(String email) {
    return FirebaseService.sendPasswordResetEmail(email);
  }

  Future<String?> resendVerificationEmail() {
    return FirebaseService.sendEmailVerification();
  }

  Future<bool> refreshEmailVerificationStatus() async {
    final verified = await FirebaseService.reloadAndCheckEmailVerified();
    notifyListeners();
    return verified;
  }

  /// Emergency One-Time Access (Firebase Anonymous Auth or local emergency fallback)
  Future<String?> enterEmergencyOneTimeMode() async {
    _accountRole = AccountRole.user;
    _isEmergencyGuestMode = true;

    if (FirebaseService.isAvailable) {
      try {
        final cred = await FirebaseService.signInAnonymously();
        final uid = cred.user!.uid;
        _isFirebaseAuthenticated = true;
        _currentUser = UserModel(
          id: uid,
          name: 'Emergency Guest',
          email: '',
          phone: '',
          bloodGroup: 'O+',
          role: AccountRole.user,
          isDonor: false,
          isAvailable: false,
          isPrivateMode: true,
          broadcastLiveLocation: false,
          latitude: _currentLat,
          longitude: _currentLng,
        );
        await FirebaseService.saveUserProfile(
          _currentUser,
          hidePhone: true,
          dailyDonationReminder: false,
          language: _isBangla ? 'bn' : 'en',
        );
        notifyListeners();
        return null;
      } catch (e) {
        debugPrint('Anonymous Firebase auth unavailable, continuing in local emergency guest mode: $e');
      }
    }

    _currentUser = UserModel(
      id: 'emergency_${DateTime.now().millisecondsSinceEpoch}',
      name: 'Emergency Guest',
      email: '',
      phone: '',
      bloodGroup: 'O+',
      role: AccountRole.user,
      isDonor: false,
      isAvailable: false,
      isPrivateMode: true,
      broadcastLiveLocation: false,
      latitude: _currentLat,
      longitude: _currentLng,
    );
    notifyListeners();
    return null;
  }

  /// Permanently delete the signed-in user's account and Firestore data
  Future<String?> deleteMyAccount() async {
    if (FirebaseService.isAvailable && _isFirebaseAuthenticated) {
      final err = await FirebaseService.deleteCurrentAccount(
        managedHospitalId: _accountRole == AccountRole.bloodBank ? _managedHospitalId : null,
      );
      if (err != null) return err;
    }

    _isFirebaseAuthenticated = false;
    _isEmergencyGuestMode = false;
    _donationsSub?.cancel();
    _chatsSub?.cancel();
    _accountRole = AccountRole.user;
    _donationHistory = [];
    _chatThreads = [];
    _hidePhoneNumber = false;
    _wearableVitals = null;
    _wearableStatusMessage = null;
    _wearableNeedsInstall = false;
    _dailyDonationReminderEnabled = true;
    _currentUser = UserModel(
      id: 'guest',
      name: 'Guest User',
      email: '',
      phone: '',
      bloodGroup: 'O+',
      latitude: _currentLat,
      longitude: _currentLng,
    );
    notifyListeners();
    return null;
  }
}
