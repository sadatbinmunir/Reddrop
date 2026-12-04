import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reddrop/main.dart';
import 'package:reddrop/providers/app_state.dart';
import 'package:reddrop/core/constants/blood_compatibility.dart';
import 'package:reddrop/models/blood_request_model.dart';
import 'package:reddrop/models/user_model.dart';
import 'package:reddrop/models/wearable_health_model.dart';
import 'package:reddrop/screens/auth_screen.dart';
import 'package:reddrop/screens/blood_bank_dashboard_screen.dart';
import 'package:reddrop/screens/chat_list_screen.dart';
import 'package:reddrop/screens/chat_detail_screen.dart';
import 'package:reddrop/screens/main_navigation_screen.dart';
import 'package:reddrop/screens/home_screen.dart';
import 'package:reddrop/screens/profile_screen.dart';
import 'package:reddrop/screens/requests_screen.dart';
import 'package:reddrop/screens/code_red_screen.dart';
import 'package:reddrop/screens/recovery_care_screen.dart';
import 'package:reddrop/screens/compatibility_calculator_screen.dart';

void main() {
  testWidgets('RedDropApp builds and displays splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState()),
        ],
        child: const RedDropApp(),
      ),
    );

    expect(find.text('Red'), findsOneWidget);
    expect(find.text('Dr'), findsOneWidget);
    expect(find.text('p'), findsOneWidget);
  });

  testWidgets('MainNavigationScreen builds with HomeScreen as default tab', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState()),
        ],
        child: const MaterialApp(home: MainNavigationScreen()),
      ),
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('TRIGGER CODE RED SOS'), findsOneWidget);
    expect(find.text('Quick Services'), findsOneWidget);
    expect(find.text('Find Donors'), findsOneWidget);
  });

  test('BloodCompatibility clinical rules verify O- is universal donor and AB+ is universal recipient', () {
    // O- can donate to all 8 blood groups
    final oNegRecipients = BloodCompatibility.getCompatibleRecipients('O-');
    expect(oNegRecipients.length, 8);

    // AB+ can receive from all 8 blood groups
    final abPosDonors = BloodCompatibility.getCompatibleDonors('AB+');
    expect(abPosDonors.length, 8);

    // B+ can receive from B+, B-, O+, O-
    final bPosDonors = BloodCompatibility.getCompatibleDonors('B+');
    expect(bPosDonors, containsAll(['B+', 'B-', 'O+', 'O-']));
  });

  test('AppState manages emergency next-of-kin contacts', () {
    final state = AppState();
    final initialCount = state.currentUser.emergencyContacts.length;

    state.addEmergencyContact(
      name: 'Jane Doe',
      phone: '+1 555 987 6543',
      relationship: 'Mother',
    );

    expect(state.currentUser.emergencyContacts.length, initialCount + 1);
    final added = state.currentUser.emergencyContacts.firstWhere((c) => c.name == 'Jane Doe');
    expect(added.relationship, 'Mother');

    state.removeEmergencyContact(added.id);
    expect(state.currentUser.emergencyContacts.length, initialCount);
  });

  test('AppState starts clean without placeholder data and advances dispatch stages', () {
    final state = AppState();
    expect(state.allDonors, isEmpty);
    expect(state.allHospitals, isEmpty);
    expect(state.allRequests, isEmpty);
    expect(state.donationHistory, isEmpty);
    expect(state.chatThreads, isEmpty);

    state.createBloodRequest(
      patientName: 'Test Patient',
      bloodGroup: 'O-',
      unitsNeeded: 2,
      hospitalName: 'Dhaka Medical',
      note: 'Urgent',
      contactPhone: '+880 1700-000001',
      urgency: RequestUrgency.immediate,
    );

    final firstReq = state.allRequests.first;
    expect(firstReq.transitStage, TransitStage.pledged);

    state.advanceTransitStage(firstReq.id);
    final updatedReq = state.allRequests.firstWhere((r) => r.id == firstReq.id);
    expect(updatedReq.transitStage, TransitStage.testing);

    state.advanceTransitStage(firstReq.id);
    final transitReq = state.allRequests.firstWhere((r) => r.id == firstReq.id);
    expect(transitReq.transitStage, TransitStage.inTransit);
  });

  testWidgets('AuthScreen displays User and Blood Bank registration & login options', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState()),
        ],
        child: const MaterialApp(home: AuthScreen()),
      ),
    );

    expect(find.text('User Portal'), findsOneWidget);
    expect(find.text('Blood Bank'), findsOneWidget);
    expect(find.text('Demo as User'), findsOneWidget);
    expect(find.text('Demo as Blood Bank'), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Register as User'), findsAtLeastNWidgets(1));
    expect(find.text('Register as Bank'), findsOneWidget);
  });

  testWidgets('MainNavigationScreen renders BloodBankDashboardScreen for blood bank accounts', (WidgetTester tester) async {
    final appState = AppState();
    appState.registerAsBloodBank(
      facilityName: 'Dhaka Central Blood Bank',
      email: 'bank@dhaka.org',
      phone: '+880 1711-900111',
      address: 'Dhaka Medical Hub',
      licenseId: 'DGHS-BB-9999',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: appState),
        ],
        child: const MaterialApp(home: MainNavigationScreen()),
      ),
    );

    expect(find.byType(BloodBankDashboardScreen), findsOneWidget);
    expect(find.text('Connect to Blood Bank Local Database'), findsOneWidget);
    expect(find.text('Available Blood Stock'), findsOneWidget);
  });

  test('AppState supports User visibility toggle, donation history, and Blood Bank stock & local DB sync', () {
    final state = AppState();

    // User registration & map visibility
    state.registerAsUser(
      name: 'Nadia Islam',
      email: 'nadia@example.com',
      phone: '+880 1712-345678',
      bloodGroup: 'A-',
      showOnMapAlways: true,
    );
    expect(state.accountRole, AccountRole.user);
    expect(state.isShowingOnMapAlways, true);
    expect(state.donationHistory, isEmpty);

    state.setShowOnMapAlways(false);
    expect(state.isShowingOnMapAlways, false);

    // Blood Bank registration, stock adjustment, and local DB connection
    state.registerAsBloodBank(
      facilityName: 'Metro Blood Bank',
      email: 'metro@bank.org',
      phone: '+880 1711-112233',
      address: 'Gulshan Ave',
      licenseId: 'LIC-101',
    );
    expect(state.accountRole, AccountRole.bloodBank);

    final initialOPlus = state.managedBloodBank.getStock('O+');
    state.adjustBloodBankStock('O+', 2);
    expect(state.managedBloodBank.getStock('O+'), initialOPlus + 2);

    expect(state.isLocalDbConnected, false);
    state.connectLocalDatabase(
      dbType: 'PostgreSQL / MySQL Local Server',
      endpoint: '192.168.1.50:5432/bank_db',
    );
    expect(state.isLocalDbConnected, true);
    expect(state.syncedDbRecordsCount, greaterThan(0));

    state.disconnectLocalDatabase();
    expect(state.isLocalDbConnected, false);
  });

  test('AppState creates chat threads, sends messages, shares GPS, and toggles phone privacy', () {
    final state = AppState();
    expect(state.totalUnreadMessages, 0);

    final thread = state.openOrCreateChatThread(
      peerId: 'donor_test_1',
      peerName: 'Tariq Ahmed',
      peerBloodGroup: 'B+',
      peerRoleLabel: 'Verified Donor • 2.0 km away',
      peerPhone: '+880 1711-223344',
    );
    expect(thread.messages.length, 1);

    state.sendChatMessage(threadId: thread.id, text: 'Can you come to DMC?');
    state.shareLocationInChat(thread.id);

    final updated = state.chatThreads.firstWhere((t) => t.id == thread.id);
    expect(updated.messages.length, 3);
    expect(updated.lastMessage!.text, contains('maps.google.com'));

    state.toggleHidePhoneNumber(true);
    expect(state.hidePhoneNumber, true);
  });

  testWidgets('ChatListScreen opens ChatDetailScreen and sends quick reply', (WidgetTester tester) async {
    final appState = AppState();
    appState.openOrCreateChatThread(
      peerId: 'peer_1',
      peerName: 'Emergency Coordinator',
      peerBloodGroup: 'O-',
      peerRoleLabel: 'City Hospital',
      peerPhone: '+880 1711-000111',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: appState),
        ],
        child: const MaterialApp(home: ChatListScreen()),
      ),
    );

    expect(find.text('In-App Emergency Chat'), findsOneWidget);
    expect(find.text('Mask My Phone Number'), findsOneWidget);
    expect(find.text('Emergency Coordinator'), findsOneWidget);

    await tester.tap(find.text('Emergency Coordinator'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatDetailScreen), findsOneWidget);
    expect(find.text('On my way now'), findsOneWidget);
  });

  test('AppState logs and retrieves mini-physical health vitals (Hemoglobin, BP, Pulse)', () {
    final state = AppState();
    expect(state.latestVitalsRecord, isNull);

    final initialDonations = state.currentUser.totalDonations;
    state.logDonationWithVitals(
      facilityName: 'Dhaka Medical Blood Bank',
      hemoglobinGdL: 14.8,
      bloodPressure: '115/75',
      pulseBpm: 68,
      screeningNotes: 'Optimal vitals',
    );

    final updatedLatest = state.latestVitalsRecord!;
    expect(updatedLatest.facilityName, 'Dhaka Medical Blood Bank');
    expect(updatedLatest.hemoglobinGdL, 14.8);
    expect(updatedLatest.bloodPressure, '115/75');
    expect(updatedLatest.pulseBpm, 68);
    expect(state.currentUser.totalDonations, initialDonations + 1);
  });

  test('Combined donation readiness evaluates cooldown, wearable vitals, and health data', () {
    final state = AppState();

    // Recent donation -> cooldownWaiting with positive daysRemaining
    state.updateLastDonationDate(DateTime.now().subtract(const Duration(days: 30)));
    final cooldownReport = state.donationReadinessReport;
    expect(cooldownReport.status, DonationReadinessStatus.cooldownWaiting);
    expect(cooldownReport.daysRemaining, greaterThan(0));
    expect(cooldownReport.isOkToDonate, isFalse);

    // Past 90 days without wearable data -> needsWearableCheckup
    state.updateLastDonationDate(DateTime.now().subtract(const Duration(days: 100)));
    state.updateHealthQuizStatus(true);
    expect(state.donationReadinessReport.status, DonationReadinessStatus.needsWearableCheckup);

    // Out-of-range wearable vitals (high pulse) -> cautionDeferred
    state.setWearableVitalsSnapshot(
      WearableVitalsSnapshot(
        heartRateBpm: 118,
        systolicMmHg: 120,
        diastolicMmHg: 80,
        oxygenSaturationPct: 98.0,
        sourceApp: 'Samsung Health (Health Connect)',
        syncedAt: DateTime.now(),
      ),
    );
    expect(state.donationReadinessReport.status, DonationReadinessStatus.cautionDeferred);

    // Healthy wearable vitals + cleared quiz + past cooldown -> readyOkToDonate
    state.setWearableVitalsSnapshot(
      WearableVitalsSnapshot(
        heartRateBpm: 72,
        systolicMmHg: 118,
        diastolicMmHg: 76,
        oxygenSaturationPct: 99.0,
        sourceApp: 'Google Health / Fit',
        syncedAt: DateTime.now(),
      ),
    );
    final readyReport = state.donationReadinessReport;
    expect(readyReport.status, DonationReadinessStatus.readyOkToDonate);
    expect(readyReport.isOkToDonate, isTrue);

    // Daily reminder toggle works
    expect(state.dailyDonationReminderEnabled, isTrue);
    state.toggleDailyDonationReminder(false);
    expect(state.dailyDonationReminderEnabled, isFalse);
  });

  testWidgets('ProfileScreen renders Google & Samsung Health wearable card and Daily Countdown', (WidgetTester tester) async {
    final appState = AppState();
    appState.updateLastDonationDate(DateTime.now().subtract(const Duration(days: 95)));
    appState.updateHealthQuizStatus(true);
    appState.setWearableVitalsSnapshot(
      WearableVitalsSnapshot(
        heartRateBpm: 70,
        systolicMmHg: 120,
        diastolicMmHg: 78,
        oxygenSaturationPct: 98.0,
        sourceApp: 'Samsung Health (Health Connect)',
        syncedAt: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: appState),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );

    expect(find.text('Google & Samsung Health Sync'), findsOneWidget);
    expect(find.text('Daily Countdown Reminder'), findsOneWidget);
    expect(find.text('70'), findsOneWidget);
    expect(find.text('120/78'), findsOneWidget);
    expect(find.text('Share / Copy Health Summary for Nurse'), findsOneWidget);
  });

  test('Donation types, QR pass verification, and shareable summary work together', () async {
    final state = AppState();
    state.registerAsBloodBank(
      facilityName: 'City Central Blood Bank',
      email: 'bank@city.org',
      phone: '+880 1711-000111',
      address: 'Dhaka',
      licenseId: 'DGHS-BB-2026',
    );
    expect(state.managedBloodBank.isVerified, isTrue);

    // 10 days after Whole Blood -> cooldown; switch to Platelets (7d) -> eligible!
    state.updateLastDonationDate(DateTime.now().subtract(const Duration(days: 10)));
    expect(state.currentUser.isEligibleToDonate, isFalse);
    state.updateDonationType(DonationType.platelets);
    expect(state.currentUser.requiredCooldownDays, 7);
    expect(state.currentUser.isEligibleToDonate, isTrue);

    final summary = state.buildShareableHealthSummaryText();
    expect(summary, contains('Platelets (7 days)'));
    expect(summary, contains('Disclaimer:'));

    // QR parsing & Blood Bank verified check-in
    final validQr = state.parseAndVerifyDonorQr(
      '{"app":"RedDrop","uid":"donor_1","donorId":"RD-DONOR1","name":"Amina","bloodGroup":"A+","isEligible":true,"healthCleared":true}',
    );
    expect(validQr.isValid, isTrue);
    expect(validQr.bloodGroup, 'A+');

    final invalidQr = state.parseAndVerifyDonorQr('not-json');
    expect(invalidQr.isValid, isFalse);

    final beforeUnits = state.managedBloodBank.getStock('A+');
    await state.completeQrVerifiedDonation(
      donor: validQr,
      donationType: DonationType.wholeBlood,
      hemoglobinGdL: 13.8,
      pulseBpm: 72,
    );
    expect(state.managedBloodBank.getStock('A+'), beforeUnits + 1);
  });

  testWidgets('AuthScreen shows Forgot Password and RequestsScreen shows compatibility filters', (WidgetTester tester) async {
    final appState = AppState();

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    expect(find.text('Forgot Password?'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: RequestsScreen()),
      ),
    );
    expect(find.text('All Requests'), findsOneWidget);
    expect(find.text('Compatible (O+)'), findsOneWidget);
    expect(find.text('Ready & Eligible Now'), findsOneWidget);
  });

  testWidgets('Bangla (বাংলা) language toggle updates navigation, auth, and readiness report', (WidgetTester tester) async {
    final appState = AppState();
    appState.updateHealthQuizStatus(true);
    appState.setWearableVitalsSnapshot(
      WearableVitalsSnapshot(
        heartRateBpm: 72,
        systolicMmHg: 118,
        diastolicMmHg: 76,
        oxygenSaturationPct: 99.0,
        sourceApp: 'Google Health / Fit',
        syncedAt: DateTime.now(),
      ),
    );

    expect(appState.isBangla, isFalse);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: AuthScreen()),
      ),
    );

    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(appState.isBangla, isTrue);
    expect(find.text('বাংলা'), findsOneWidget);
    expect(find.text('সাইন ইন'), findsOneWidget);
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsOneWidget);
    expect(appState.donationReadinessReport.headline, 'রক্তদানের জন্য প্রস্তুত ✓');

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );

    expect(find.text('প্রোফাইল ও ডোনার হাব'), findsOneWidget);
    expect(find.text('গুগল ও স্যামসাং হেলথ সিঙ্ক'), findsOneWidget);

    appState.toggleLanguage();
    expect(appState.isBangla, isFalse);
  });

  testWidgets('Secondary screens render Bangla labels when isBangla is true', (WidgetTester tester) async {
    final appState = AppState();
    appState.setLanguage(true);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: CodeRedScreen()),
      ),
    );
    expect(find.text('জরুরি সতর্কতা প্রচার'), findsOneWidget);
    expect(find.text('এখনই CODE RED পাঠান'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: RecoveryCareScreen()),
      ),
    );
    expect(find.text('রক্তদানের পরবর্তী যত্ন'), findsOneWidget);
    expect(find.text('১৫ মিনিটের বিশ্রাম টাইমার'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: CompatibilityCalculatorScreen()),
      ),
    );
    expect(find.text('রক্তের সামঞ্জস্য তথ্য কেন্দ্র'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: ChatListScreen()),
      ),
    );
    expect(find.text('ইন-অ্যাপ জরুরি চ্যাট'), findsOneWidget);
    expect(find.text('আমার ফোন নম্বর গোপন রাখুন'), findsOneWidget);
  });

  testWidgets('Stale blood requests auto-expire and can be renewed for 24h', (WidgetTester tester) async {
    final appState = AppState();

    appState.createBloodRequest(
      patientName: 'Active Patient',
      bloodGroup: 'O+',
      unitsNeeded: 1,
      hospitalName: 'Dhaka Medical',
      note: 'Active',
      contactPhone: '+880 1711-111111',
      urgency: RequestUrgency.immediate,
    );

    appState.createBloodRequest(
      patientName: 'Stale Patient',
      bloodGroup: 'A+',
      unitsNeeded: 1,
      hospitalName: 'City Clinic',
      note: 'Old',
      contactPhone: '+880 1711-222222',
      urgency: RequestUrgency.immediate,
      expiresAt: DateTime.now().subtract(const Duration(hours: 2)),
    );

    expect(appState.nearbyRequests.length, 1);
    expect(appState.nearbyRequests.first.patientName, 'Active Patient');
    expect(appState.expiredNearbyRequests.length, 1);
    expect(appState.expiredNearbyRequests.first.patientName, 'Stale Patient');

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: RequestsScreen()),
      ),
    );

    expect(find.text('Expired (1)'), findsOneWidget);
    await tester.ensureVisible(find.text('Expired (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expired (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Renew +24h'), findsOneWidget);
    await tester.tap(find.text('Renew +24h'));
    await tester.pumpAndSettle();

    expect(appState.nearbyRequests.length, 2);
    expect(appState.expiredNearbyRequests, isEmpty);
  });

  testWidgets('Owner can mark posted request as fulfilled or cancel it', (WidgetTester tester) async {
    final appState = AppState();
    appState.createBloodRequest(
      patientName: 'Owner Patient',
      bloodGroup: 'B+',
      unitsNeeded: 2,
      hospitalName: 'Square Hospital',
      note: 'My own post',
      contactPhone: '+880 1711-000999',
      urgency: RequestUrgency.immediate,
    );

    expect(appState.myPostedRequests.length, 1);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: RequestsScreen()),
      ),
    );

    expect(find.text('My Requests (1)'), findsOneWidget);
    expect(find.text('Mark Fulfilled'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);

    await tester.ensureVisible(find.text('Mark Fulfilled'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Fulfilled'));
    await tester.pumpAndSettle();

    expect(appState.myPostedRequests.first.isFullyFulfilled, isTrue);

    await tester.ensureVisible(find.text('Cancel Request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel Request'));
    await tester.pumpAndSettle();

    expect(appState.myPostedRequests, isEmpty);
    expect(appState.nearbyRequests, isEmpty);
  });

  testWidgets('Private Mode, Recently Screened badge, Account Delete, and Emergency Guest work cleanly', (WidgetTester tester) async {
    final appState = AppState();

    // Emergency One-Time Mode on AuthScreen
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    expect(find.text('Emergency One-Time Access (No Signup)'), findsOneWidget);
    await appState.enterEmergencyOneTimeMode();
    expect(appState.isEmergencyGuestMode, isTrue);
    expect(appState.isPrivateMode, isTrue);

    // Toggle Private Mode off -> become donor + pass quiz -> Recently Screened ✓
    appState.togglePrivateMode(false);
    appState.toggleDonorMode(true);
    appState.toggleDonorAvailability(true);
    appState.toggleLiveLocationBroadcast(true);
    appState.updateHealthQuizStatus(true);
    expect(appState.currentUser.isRecentlyScreened, isTrue);
    expect(appState.isPrivateMode, isFalse);
    expect(appState.currentUser.isAvailable, isTrue);

    // Enable Private Mode -> hides donor availability, GPS broadcast & masks phone
    appState.togglePrivateMode(true);
    expect(appState.isPrivateMode, isTrue);
    expect(appState.currentUser.isAvailable, isFalse);
    expect(appState.currentUser.broadcastLiveLocation, isFalse);
    expect(appState.hidePhoneNumber, isTrue);
    expect(appState.currentUser.publicDisplayName, 'Private Donor');

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider.value(value: appState)],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    expect(find.text('Private Mode'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);
    expect(find.text('Recently Screened ✓'), findsOneWidget);

    await appState.deleteMyAccount();
    expect(appState.currentUser.id, 'guest');
    expect(appState.isEmergencyGuestMode, isFalse);
  });

  test('Delivery check-up prompt and backup donor scan prioritize ready donors', () {
    final appState = AppState();
    appState.createBloodRequest(
      patientName: 'Checkup Patient',
      bloodGroup: 'O+',
      unitsNeeded: 1,
      hospitalName: 'Apollo Dhaka',
      note: 'Need blood',
      contactPhone: '+880 1711-000111',
      urgency: RequestUrgency.immediate,
    );

    // Newly created request does not immediately nag
    expect(appState.pendingCheckupRequests, isEmpty);

    // Snoozing updates lastCheckupAt cleanly
    final req = appState.myPostedRequests.first;
    appState.snoozeRequestCheckup(req.id);
    expect(appState.myPostedRequests.first.lastCheckupAt, isNotNull);

    // Backup donor scan runs cleanly without throwing
    final matches = appState.scanBackupDonorsForRequest(req, maxRadiusKm: 25);
    expect(matches, isEmpty);
  });
}
