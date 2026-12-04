import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/appointment_model.dart';
import '../models/blood_drive_model.dart';
import '../models/blood_request_model.dart';
import '../models/chat_model.dart';
import '../models/donation_record_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/hospital_model.dart';
import '../models/user_model.dart';

/// Encapsulates Firebase Authentication and Cloud Firestore real-time syncing.
/// Safely checks [isAvailable] so unit tests without Firebase still pass cleanly.
class FirebaseService {
  static bool get isAvailable => Firebase.apps.isNotEmpty;

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static User? get currentAuthUser => isAvailable ? _auth.currentUser : null;

  static String buildDirectThreadId(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return 'direct_${sorted[0]}__${sorted[1]}';
  }

  static String mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Try signing in instead.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password should be at least 6 characters long.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'No matching account found or incorrect password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }

  // ===========================================================================
  // AUTHENTICATION & USER/BANK REGISTRATION
  // ===========================================================================

  static Future<UserCredential> signUpWithEmail(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user != null && !cred.user!.emailVerified) {
      try {
        await cred.user!.sendEmailVerification();
      } catch (_) {}
    }
    return cred;
  }

  static Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<String?> sendPasswordResetEmail(String email) async {
    if (!isAvailable) {
      return 'Password reset requires a connected Firebase project.';
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return mapAuthError(e);
    } catch (e) {
      return 'Unable to send reset email: $e';
    }
  }

  static bool get isEmailVerified {
    if (!isAvailable) return true;
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<String?> sendEmailVerification() async {
    if (!isAvailable || _auth.currentUser == null) {
      return 'No active Firebase user signed in.';
    }
    try {
      await _auth.currentUser!.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return mapAuthError(e);
    } catch (e) {
      return 'Unable to send verification email: $e';
    }
  }

  static Future<bool> reloadAndCheckEmailVerified() async {
    if (!isAvailable || _auth.currentUser == null) return true;
    try {
      await _auth.currentUser!.reload();
      return _auth.currentUser?.emailVerified ?? false;
    } catch (_) {
      return _auth.currentUser?.emailVerified ?? false;
    }
  }

  static Future<void> signOut() async {
    if (!isAvailable) return;
    await _auth.signOut();
  }

  static Future<UserCredential> signInAnonymously() async {
    return await _auth.signInAnonymously();
  }

  /// Delete the currently signed-in Firebase account and its Firestore documents.
  /// Returns null on success, or a user-friendly error message on failure.
  static Future<String?> deleteCurrentAccount({String? managedHospitalId}) async {
    if (!isAvailable) return null;
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final uid = user.uid;
      // Delete user's donation subcollection docs first
      final donationsSnap = await _db.collection('users').doc(uid).collection('donations').get();
      for (final doc in donationsSnap.docs) {
        await doc.reference.delete();
      }
      // Delete Blood Bank hospital doc if applicable
      if (managedHospitalId != null && managedHospitalId.isNotEmpty) {
        try {
          await _db.collection('hospitals').doc(managedHospitalId).delete();
        } catch (_) {}
      }
      await _db.collection('users').doc(uid).delete();
      await user.delete();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return 'For security, please sign out and sign back in once before deleting your account.';
      }
      return mapAuthError(e);
    } catch (e) {
      return 'Account deletion failed: $e';
    }
  }

  // ===========================================================================
  // USERS / DONORS COLLECTION
  // ===========================================================================

  static Map<String, dynamic> userToMap(
    UserModel user, {
    bool hidePhone = false,
    bool dailyDonationReminder = true,
    String language = 'en',
    Map<String, dynamic>? wearableVitals,
    String? managedHospitalId,
    String? licenseId,
  }) {
    return {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'phone': user.phone,
      'bloodGroup': user.bloodGroup,
      'role': user.role == AccountRole.bloodBank ? 'bloodBank' : 'user',
      'isDonor': user.isDonor,
      'isAvailable': user.isAvailable,
      'lastDonationDate': user.lastDonationDate?.millisecondsSinceEpoch,
      'lastDonationType': user.lastDonationType.storageKey,
      'lastScreenedAt': user.lastScreenedAt?.millisecondsSinceEpoch,
      'isPrivateMode': user.isPrivateMode,
      'latitude': user.latitude,
      'longitude': user.longitude,
      'broadcastLiveLocation': user.broadcastLiveLocation,
      'isHealthQuizPassed': user.isHealthQuizPassed,
      'totalDonations': user.totalDonations,
      'livesSaved': user.livesSaved,
      'hidePhoneNumber': hidePhone,
      'dailyDonationReminder': dailyDonationReminder,
      'language': language,
      'wearableVitals': ?wearableVitals,
      'managedHospitalId': managedHospitalId,
      'bloodBankLicenseId': licenseId,
      'emergencyContacts': user.emergencyContacts
          .map((c) => {
                'id': c.id,
                'name': c.name,
                'phone': c.phone,
                'relationship': c.relationship,
              })
          .toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static UserModel userFromMap(String docId, Map<String, dynamic> data) {
    final roleStr = data['role'] as String? ?? 'user';
    final contactsRaw = (data['emergencyContacts'] as List<dynamic>?) ?? [];
    final contacts = contactsRaw.map((item) {
      final m = Map<String, dynamic>.from(item as Map);
      return EmergencyContactModel(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        phone: (m['phone'] ?? '').toString(),
        relationship: (m['relationship'] ?? 'Family').toString(),
      );
    }).toList();

    final lastDonationMs = data['lastDonationDate'] as int?;
    final lastScreenedMs = data['lastScreenedAt'] as int?;

    return UserModel(
      id: (data['id'] ?? docId).toString(),
      name: (data['name'] ?? 'RedDrop User').toString(),
      email: (data['email'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      bloodGroup: (data['bloodGroup'] ?? 'O+').toString(),
      role: roleStr == 'bloodBank' ? AccountRole.bloodBank : AccountRole.user,
      isDonor: data['isDonor'] as bool? ?? false,
      isAvailable: data['isAvailable'] as bool? ?? true,
      lastDonationDate: lastDonationMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastDonationMs)
          : null,
      lastDonationType: DonationTypeInfo.fromStorageKey(data['lastDonationType'] as String?),
      lastScreenedAt: lastScreenedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastScreenedMs)
          : null,
      isPrivateMode: data['isPrivateMode'] as bool? ?? false,
      latitude: (data['latitude'] as num?)?.toDouble() ?? 23.8103,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 90.4125,
      broadcastLiveLocation: data['broadcastLiveLocation'] as bool? ?? false,
      isHealthQuizPassed: data['isHealthQuizPassed'] as bool? ?? true,
      totalDonations: (data['totalDonations'] as num?)?.toInt() ?? 0,
      livesSaved: (data['livesSaved'] as num?)?.toInt() ?? 0,
      emergencyContacts: contacts,
    );
  }

  static Future<void> saveUserProfile(
    UserModel user, {
    bool hidePhone = false,
    bool dailyDonationReminder = true,
    String language = 'en',
    Map<String, dynamic>? wearableVitals,
    String? managedHospitalId,
    String? licenseId,
  }) async {
    if (!isAvailable) return;
    await _db.collection('users').doc(user.id).set(
          userToMap(
            user,
            hidePhone: hidePhone,
            dailyDonationReminder: dailyDonationReminder,
            language: language,
            wearableVitals: wearableVitals,
            managedHospitalId: managedHospitalId,
            licenseId: licenseId,
          ),
          SetOptions(merge: true),
        );
  }

  static Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    if (!isAvailable) return null;
    final snap = await _db.collection('users').doc(uid).get();
    return snap.data();
  }

  static Stream<List<UserModel>> activeDonorsStream() {
    return _db
        .collection('users')
        .where('isDonor', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => userFromMap(d.id, d.data())).toList());
  }

  // ===========================================================================
  // HOSPITALS & BLOOD BANKS COLLECTION
  // ===========================================================================

  static Map<String, dynamic> hospitalToMap(HospitalModel h) {
    return {
      'id': h.id,
      'name': h.name,
      'address': h.address,
      'phone': h.phone,
      'latitude': h.latitude,
      'longitude': h.longitude,
      'isBloodBank': h.isBloodBank,
      'isVerified': h.isVerified,
      if (h.licenseId != null && h.licenseId!.isNotEmpty) 'licenseId': h.licenseId,
      'inventory': h.inventory,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static HospitalModel hospitalFromMap(String docId, Map<String, dynamic> data) {
    final invRaw = (data['inventory'] as Map<String, dynamic>?) ?? {};
    final inv = <String, int>{};
    invRaw.forEach((key, value) {
      inv[key] = (value as num?)?.toInt() ?? 0;
    });

    return HospitalModel(
      id: (data['id'] ?? docId).toString(),
      name: (data['name'] ?? 'Blood Bank').toString(),
      address: (data['address'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      latitude: (data['latitude'] as num?)?.toDouble() ?? 23.8103,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 90.4125,
      isBloodBank: data['isBloodBank'] as bool? ?? true,
      isVerified: data['isVerified'] as bool? ?? false,
      licenseId: data['licenseId'] as String?,
      inventory: inv,
    );
  }

  static Future<void> saveHospital(HospitalModel h) async {
    if (!isAvailable) return;
    await _db.collection('hospitals').doc(h.id).set(hospitalToMap(h), SetOptions(merge: true));
  }

  static Stream<List<HospitalModel>> hospitalsStream() {
    return _db
        .collection('hospitals')
        .snapshots()
        .map((snap) => snap.docs.map((d) => hospitalFromMap(d.id, d.data())).toList());
  }

  // ===========================================================================
  // EMERGENCY BLOOD REQUESTS & CODE RED COLLECTION
  // ===========================================================================

  static Map<String, dynamic> requestToMap(BloodRequestModel r) {
    return {
      'id': r.id,
      'requesterId': r.requesterId,
      'patientName': r.patientName,
      'requesterName': r.requesterName,
      'phone': r.phone,
      'bloodGroup': r.bloodGroup,
      'unitsNeeded': r.unitsNeeded,
      'unitsFulfilled': r.unitsFulfilled,
      'hospitalName': r.hospitalName,
      'note': r.note,
      'latitude': r.latitude,
      'longitude': r.longitude,
      'urgency': r.urgency.name,
      'isCodeRed': r.isCodeRed,
      'createdAt': r.createdAt.millisecondsSinceEpoch,
      'expiresAt': r.effectiveExpiresAt.millisecondsSinceEpoch,
      'lastCheckupAt': r.lastCheckupAt?.millisecondsSinceEpoch,
      'isFulfilled': r.isFulfilled,
      'transitStage': r.transitStage.name,
      'estimatedTransitMinutes': r.estimatedTransitMinutes,
    };
  }

  static BloodRequestModel requestFromMap(String docId, Map<String, dynamic> data) {
    final urgencyName = (data['urgency'] ?? 'immediate').toString();
    final urgency = RequestUrgency.values.firstWhere(
      (e) => e.name == urgencyName,
      orElse: () => RequestUrgency.immediate,
    );

    final stageName = (data['transitStage'] ?? 'pledged').toString();
    final stage = TransitStage.values.firstWhere(
      (e) => e.name == stageName,
      orElse: () => TransitStage.pledged,
    );

    final createdMs = (data['createdAt'] as num?)?.toInt();
    final expiresMs = (data['expiresAt'] as num?)?.toInt();
    final checkupMs = (data['lastCheckupAt'] as num?)?.toInt();

    return BloodRequestModel(
      id: (data['id'] ?? docId).toString(),
      requesterId: (data['requesterId'] ?? '').toString(),
      patientName: (data['patientName'] ?? 'Emergency Patient').toString(),
      requesterName: (data['requesterName'] ?? 'Hospital Staff').toString(),
      phone: (data['phone'] ?? '').toString(),
      bloodGroup: (data['bloodGroup'] ?? 'O+').toString(),
      unitsNeeded: (data['unitsNeeded'] as num?)?.toInt() ?? 1,
      unitsFulfilled: (data['unitsFulfilled'] as num?)?.toInt() ?? 0,
      hospitalName: (data['hospitalName'] ?? '').toString(),
      note: (data['note'] ?? '').toString(),
      latitude: (data['latitude'] as num?)?.toDouble() ?? 23.8103,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 90.4125,
      urgency: urgency,
      isCodeRed: data['isCodeRed'] as bool? ?? false,
      createdAt: createdMs != null ? DateTime.fromMillisecondsSinceEpoch(createdMs) : DateTime.now(),
      expiresAt: expiresMs != null ? DateTime.fromMillisecondsSinceEpoch(expiresMs) : null,
      lastCheckupAt: checkupMs != null ? DateTime.fromMillisecondsSinceEpoch(checkupMs) : null,
      isFulfilled: data['isFulfilled'] as bool? ?? false,
      transitStage: stage,
      estimatedTransitMinutes: (data['estimatedTransitMinutes'] as num?)?.toInt() ?? 18,
    );
  }

  static Future<void> saveRequest(BloodRequestModel req) async {
    if (!isAvailable) return;
    await _db.collection('requests').doc(req.id).set(requestToMap(req), SetOptions(merge: true));
  }

  static Future<void> deleteRequest(String requestId) async {
    if (!isAvailable) return;
    await _db.collection('requests').doc(requestId).delete();
  }

  static Stream<List<BloodRequestModel>> requestsStream() {
    return _db
        .collection('requests')
        .snapshots()
        .map((snap) => snap.docs.map((d) => requestFromMap(d.id, d.data())).toList());
  }

  // ===========================================================================
  // COMMUNITY BLOOD DRIVES COLLECTION
  // ===========================================================================

  static Future<void> saveBloodDrive(BloodDriveModel d) async {
    if (!isAvailable) return;
    await _db.collection('blood_drives').doc(d.id).set({
      'id': d.id,
      'title': d.title,
      'organizer': d.organizer,
      'location': d.location,
      'date': d.date,
      'time': d.time,
      'registeredDonors': d.registeredDonors,
      'perk': d.perk,
    }, SetOptions(merge: true));
  }

  static Stream<List<BloodDriveModel>> bloodDrivesStream() {
    return _db.collection('blood_drives').snapshots().map((snap) => snap.docs.map((doc) {
          final m = doc.data();
          return BloodDriveModel(
            id: (m['id'] ?? doc.id).toString(),
            title: (m['title'] ?? 'Blood Drive').toString(),
            organizer: (m['organizer'] ?? '').toString(),
            location: (m['location'] ?? '').toString(),
            date: (m['date'] ?? '').toString(),
            time: (m['time'] ?? '').toString(),
            registeredDonors: (m['registeredDonors'] as num?)?.toInt() ?? 0,
            perk: (m['perk'] ?? '').toString(),
          );
        }).toList());
  }

  // ===========================================================================
  // DONATION HISTORY & MINI-PHYSICAL VITALS SUBCOLLECTION
  // ===========================================================================

  static Map<String, dynamic> donationToMap(DonationRecordModel d) {
    return {
      'id': d.id,
      'date': d.date.millisecondsSinceEpoch,
      'facilityName': d.facilityName,
      'bloodGroup': d.bloodGroup,
      'componentType': d.componentType,
      'units': d.units,
      'certificateId': d.certificateId,
      'hemoglobinGdL': d.hemoglobinGdL,
      'bloodPressure': d.bloodPressure,
      'pulseBpm': d.pulseBpm,
      'screeningNotes': d.screeningNotes,
    };
  }

  static DonationRecordModel donationFromMap(String docId, Map<String, dynamic> data) {
    final dateMs = (data['date'] as num?)?.toInt();
    return DonationRecordModel(
      id: (data['id'] ?? docId).toString(),
      date: dateMs != null ? DateTime.fromMillisecondsSinceEpoch(dateMs) : DateTime.now(),
      facilityName: (data['facilityName'] ?? 'Blood Bank').toString(),
      bloodGroup: (data['bloodGroup'] ?? 'O+').toString(),
      componentType: (data['componentType'] ?? 'Whole Blood').toString(),
      units: (data['units'] as num?)?.toInt() ?? 1,
      certificateId: (data['certificateId'] ?? '').toString(),
      hemoglobinGdL: (data['hemoglobinGdL'] as num?)?.toDouble(),
      bloodPressure: data['bloodPressure'] as String?,
      pulseBpm: (data['pulseBpm'] as num?)?.toInt(),
      screeningNotes: data['screeningNotes'] as String?,
    );
  }

  static Future<void> saveDonationRecord(String uid, DonationRecordModel record) async {
    if (!isAvailable) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('donations')
        .doc(record.id)
        .set(donationToMap(record), SetOptions(merge: true));
  }

  static Stream<List<DonationRecordModel>> userDonationsStream(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('donations')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => donationFromMap(d.id, d.data())).toList());
  }

  // ===========================================================================
  // APPOINTMENTS COLLECTION
  // ===========================================================================

  static Map<String, dynamic> appointmentToMap(AppointmentModel a, {String? donorUid}) {
    return {
      'id': a.id,
      'hospitalId': a.hospitalId,
      'hospitalName': a.hospitalName,
      'hospitalAddress': a.hospitalAddress,
      'date': a.date.millisecondsSinceEpoch,
      'timeSlot': a.timeSlot,
      'donorName': a.donorName,
      'bloodGroup': a.bloodGroup,
      'status': a.status,
      'donorUid': donorUid,
    };
  }

  static AppointmentModel appointmentFromMap(String docId, Map<String, dynamic> data) {
    final dateMs = (data['date'] as num?)?.toInt();
    return AppointmentModel(
      id: (data['id'] ?? docId).toString(),
      hospitalId: (data['hospitalId'] ?? '').toString(),
      hospitalName: (data['hospitalName'] ?? '').toString(),
      hospitalAddress: (data['hospitalAddress'] ?? '').toString(),
      date: dateMs != null ? DateTime.fromMillisecondsSinceEpoch(dateMs) : DateTime.now(),
      timeSlot: (data['timeSlot'] ?? '10:30 AM').toString(),
      donorName: (data['donorName'] ?? 'Donor').toString(),
      bloodGroup: (data['bloodGroup'] ?? 'O+').toString(),
      status: (data['status'] ?? 'Confirmed').toString(),
    );
  }

  static Future<void> saveAppointment(AppointmentModel a, {String? donorUid}) async {
    if (!isAvailable) return;
    await _db
        .collection('appointments')
        .doc(a.id)
        .set(appointmentToMap(a, donorUid: donorUid), SetOptions(merge: true));
  }

  static Future<void> deleteAppointment(String id) async {
    if (!isAvailable) return;
    await _db.collection('appointments').doc(id).delete();
  }

  static Stream<List<AppointmentModel>> appointmentsStream() {
    return _db
        .collection('appointments')
        .snapshots()
        .map((snap) => snap.docs.map((d) => appointmentFromMap(d.id, d.data())).toList());
  }

  // ===========================================================================
  // REAL-TIME IN-APP CHAT COLLECTION
  // ===========================================================================

  static Future<void> upsertChatThreadMetadata({
    required String threadId,
    required List<String> participantIds,
    required String myUid,
    required String myName,
    required String myBloodGroup,
    required String peerId,
    required String peerName,
    required String peerBloodGroup,
    required String peerRoleLabel,
    required String peerPhone,
    required bool isPhoneMasked,
    String? requestId,
  }) async {
    if (!isAvailable) return;
    await _db.collection('chats').doc(threadId).set({
      'id': threadId,
      'participantIds': participantIds,
      'names': {myUid: myName, peerId: peerName},
      'bloodGroups': {myUid: myBloodGroup, peerId: peerBloodGroup},
      'peerRoleLabel': peerRoleLabel,
      'peerPhone': peerPhone,
      'isPhoneMasked': isPhoneMasked,
      'requestId': requestId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> sendChatMessageToFirestore({
    required String threadId,
    required ChatMessageModel msg,
  }) async {
    if (!isAvailable) return;
    await _db.collection('chats').doc(threadId).collection('messages').doc(msg.id).set({
      'id': msg.id,
      'senderId': msg.senderId,
      'senderName': msg.senderName,
      'text': msg.text,
      'timestamp': msg.timestamp.millisecondsSinceEpoch,
      'isSystemAlert': msg.isSystemAlert,
    });
    await _db.collection('chats').doc(threadId).set({
      'lastMessageText': msg.text,
      'lastMessageSenderId': msg.senderId,
      'lastMessageAt': msg.timestamp.millisecondsSinceEpoch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Stream<List<Map<String, dynamic>>> userChatsStream(String uid) {
    return _db
        .collection('chats')
        .where('participantIds', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'docId': d.id, ...d.data()}).toList());
  }

  static Stream<List<ChatMessageModel>> chatMessagesStream(String threadId, String currentUid) {
    return _db
        .collection('chats')
        .doc(threadId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final m = d.data();
              final senderId = (m['senderId'] ?? '').toString();
              final tsMs = (m['timestamp'] as num?)?.toInt();
              return ChatMessageModel(
                id: (m['id'] ?? d.id).toString(),
                senderId: senderId,
                senderName: (m['senderName'] ?? '').toString(),
                text: (m['text'] ?? '').toString(),
                timestamp: tsMs != null ? DateTime.fromMillisecondsSinceEpoch(tsMs) : DateTime.now(),
                isFromMe: senderId == currentUid,
                isSystemAlert: m['isSystemAlert'] as bool? ?? false,
              );
            }).toList());
  }

  /// Record a Blood Bank QR-verified donation check-in in Firebase
  static Future<void> saveVerifiedScanDonation({
    required String donorUid,
    required DonationRecordModel record,
  }) async {
    if (!isAvailable || donorUid.trim().isEmpty || donorUid == 'guest') return;
    await _db
        .collection('users')
        .doc(donorUid)
        .collection('donations')
        .doc(record.id)
        .set({
      'id': record.id,
      'date': record.date.millisecondsSinceEpoch,
      'facilityName': record.facilityName,
      'bloodGroup': record.bloodGroup,
      'componentType': record.componentType,
      'units': record.units,
      'certificateId': record.certificateId,
      'hemoglobinGdL': ?record.hemoglobinGdL,
      'bloodPressure': ?record.bloodPressure,
      'pulseBpm': ?record.pulseBpm,
      'screeningNotes': ?record.screeningNotes,
      'verifiedByBloodBank': true,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
