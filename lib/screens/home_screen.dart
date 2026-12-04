import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';
import '../models/blood_request_model.dart';
import '../models/blood_drive_model.dart';
import '../models/donation_record_model.dart';
import '../models/wearable_health_model.dart';
import 'auth_screen.dart';
import 'chat_list_screen.dart';
import 'code_red_screen.dart';
import 'compatibility_calculator_screen.dart';
import 'recovery_care_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int) onSelectTab;

  const HomeScreen({
    super.key,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final urgentRequests = appState.activeCodeReds;
    final allRequests = appState.nearbyRequests;
    final hospitals = appState.allHospitals;
    final nearbyDonors = appState.nearbyDonors;
    final bloodDrives = appState.bloodDrives;

    // Check if any hospital has critical stock (<3)
    final criticalHospitals = hospitals
        .where((h) => h.criticalShortageGroups.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primaryRed,
          onRefresh: () async {
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. TOP APP BAR & USER PROFILE GREETING
                _buildHeader(context, appState),
                const SizedBox(height: 14),

                if (appState.isEmergencyGuestMode) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.emergency_outlined, color: AppTheme.codeRedEmergency, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.tr(
                              appState.isBangla,
                              'One-Time Emergency Mode — Post Code Red or check hospital stock without signup.',
                              'এককালীন জরুরি মোড — নিবন্ধন ছাড়াই Code Red ও হাসপাতাল স্টক দেখুন।',
                            ),
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.red.shade900),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await appState.signOut();
                            if (!context.mounted) return;
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const AuthScreen()),
                            );
                          },
                          child: Text(AppStrings.tr(appState.isBangla, 'Exit', 'বের হন')),
                        ),
                      ],
                    ),
                  ),
                ],

                if (appState.pendingCheckupRequests.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final req = appState.pendingCheckupRequests.first;
                      final bn = appState.isBangla;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.fact_check_outlined, color: Colors.amber.shade900, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppStrings.tr(
                                      bn,
                                      'Check-Up: Did ${req.patientName} receive ${req.bloodGroup} blood?',
                                      'চেকআপ: ${req.patientName} কি ${req.bloodGroup} রক্ত পেয়েছেন?',
                                    ),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.amber.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade700,
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                    onPressed: () => appState.markRequestAsFulfilled(req.id),
                                    child: Text(
                                      AppStrings.tr(bn, 'Yes, Received', 'হ্যাঁ, পেয়েছি'),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => onSelectTab(2),
                                    child: Text(
                                      AppStrings.tr(bn, 'Need More', 'আরও দরকার'),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () => appState.snoozeRequestCheckup(req.id),
                                  child: Text(
                                    AppStrings.tr(bn, 'Later', 'পরে'),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                // USER MAP VISIBILITY SWITCH (Always Show on Map with Blood Group & Contact Info)
                _buildShowOnMapVisibilityCard(context, appState),
                const SizedBox(height: 14),

                // 2. RECOMMENDATION 4: "WHO CAN I SAVE?" COMPATIBILITY CHIPS
                _buildWhoCanISaveCard(context, appState),
                const SizedBox(height: 14),

                // 3. RECOMMENDATION 1: LIVE EMERGENCY TICKER / BREAKING ALERT BANNER
                if (urgentRequests.isNotEmpty) ...[
                  _buildLiveEmergencyTicker(context, urgentRequests.first),
                  const SizedBox(height: 16),
                ],

                // 4. HERO "CODE RED SOS" EMERGENCY BANNER
                _buildCodeRedHeroBanner(context, appState),
                const SizedBox(height: 22),

                // USER PERSONAL DETAILS & BLOOD PROFILE CARD
                _buildPersonalDetailsCard(context, appState),
                const SizedBox(height: 22),

                // LAST DONATED BLOOD HISTORY LIST
                _buildDonationHistorySection(context, appState),
                const SizedBox(height: 22),

                // 5. LIVE EMERGENCY STATS TICKER
                _buildLiveStatsRow(context, appState, nearbyDonors.length, urgentRequests.length, hospitals.length),
                const SizedBox(height: 24),

                // 6. QUICK ACTION SHORTCUTS (6 TILES)
                Text(
                  AppStrings.tr(appState.isBangla, 'Quick Services', 'দ্রুত সেবা'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                _buildQuickActionsGrid(context, appState),
                const SizedBox(height: 24),

                // 7. URGENT BLOOD REQUESTS FEED
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.flash_on, color: AppTheme.primaryRed, size: 22),
                        const SizedBox(width: 6),
                        Text(
                          AppStrings.tr(appState.isBangla, 'Urgent Blood Requests', 'জরুরি রক্তের অনুরোধ'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => onSelectTab(2), // Switch to Requests Tab
                      child: Text(
                        AppStrings.tr(appState.isBangla, 'View All', 'সব দেখুন'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildUrgentRequestsSection(context, appState, allRequests),
                const SizedBox(height: 24),

                // 8. RECOMMENDATION 2: COMMUNITY IMPACT & MONTHLY GOAL PROGRESS
                _buildCommunityImpactCard(context, appState),
                const SizedBox(height: 24),

                // 9. RECOMMENDATION 3: UPCOMING MOBILE BLOOD CAMPS & DRIVES CAROUSEL
                _buildUpcomingBloodDrives(context, appState, bloodDrives),
                const SizedBox(height: 24),

                // 10. HOSPITAL BLOOD SHORTAGE RADAR SNAPSHOT
                if (criticalHospitals.isNotEmpty) ...[
                  _buildHospitalShortageBanner(context, criticalHospitals.first),
                  const SizedBox(height: 24),
                ],

                // 11. DONOR ELIGIBILITY & NEXT DONATION CARD
                _buildDonorEligibilityCard(context, appState),
                const SizedBox(height: 24),

                // 12. RECOMMENDATION 5: "SPREAD THE WORD / INVITE HEROES" REFERRAL CARD
                _buildSpreadTheWordCard(context),
                const SizedBox(height: 20),

                // 13. EDUCATIONAL DID-YOU-KNOW MICRO-CARD
                _buildAwarenessCard(context),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 1. TOP HEADER
  Widget _buildHeader(BuildContext context, AppState appState) {
    final user = appState.currentUser;
    return Row(
      children: [
        // App Logo Icon
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppTheme.primaryLightRed,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.2)),
          ),
          child: const Center(
            child: Icon(Icons.water_drop, color: AppTheme.primaryRed, size: 28),
          ),
        ),
        const SizedBox(width: 12),
        // Greeting & Location
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${AppStrings.tr(appState.isBangla, "Hello", "হ্যালো")}, ${user.name.trim().isEmpty ? (appState.isBangla ? "ব্যবহারকারী" : "User") : user.name.trim().split(" ").first} 👋',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Dhaka • ${appState.searchRadiusKm.toInt()}km ${AppStrings.tr(appState.isBangla, "Radius", "সীমা")}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
        ),
        AppStrings.buildLanguagePill(context, appState),
        const SizedBox(width: 6),
        // Blood Group Pill Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryRed,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryRed.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite, color: Colors.white, size: 14),
              const SizedBox(width: 4),
              Text(
                user.bloodGroup,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        // In-App Chat Icon with Unread Badge
        Stack(
          children: [
            IconButton(
              tooltip: 'Messages & Chat',
              icon: const Icon(Icons.chat_bubble_outline, size: 22),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ChatListScreen()),
                );
              },
            ),
            if (appState.totalUnreadMessages > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryRed,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${appState.totalUnreadMessages}',
                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
        // Dark Mode Toggle
        IconButton(
          tooltip: appState.isDarkMode ? 'Light Mode' : 'Dark Mode',
          icon: Icon(
            appState.isDarkMode ? Icons.light_mode : Icons.dark_mode_outlined,
            color: appState.isDarkMode ? Colors.amber : AppTheme.charcoal,
          ),
          onPressed: () => appState.toggleTheme(),
        ),
        // Sign Out / Switch Account
        IconButton(
          tooltip: 'Sign Out / Switch Portal',
          icon: const Icon(Icons.logout, size: 20, color: Colors.grey),
          onPressed: () async {
            await appState.signOut();
            if (!context.mounted) return;
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const AuthScreen()),
            );
          },
        ),
      ],
    );
  }

  // 2. RECOMMENDATION 4: "WHO CAN I SAVE?" QUICK COMPATIBILITY CHIPS
  Widget _buildWhoCanISaveCard(BuildContext context, AppState appState) {
    final userBg = appState.currentUser.bloodGroup;
    final compatibleRecipients = BloodCompatibility.getCompatibleRecipients(userBg);
    final isUniversal = BloodCompatibility.isUniversalDonor(userBg);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.primaryRed.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.volunteer_activism, size: 16, color: AppTheme.primaryRed),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Your $userBg Blood Can Save:',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    if (isUniversal) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Universal Donor',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: compatibleRecipients.map((bg) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CompatibilityCalculatorScreen(initialBloodGroup: bg),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          bg,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. RECOMMENDATION 1: LIVE EMERGENCY TICKER / BREAKING ALERT MARQUEE
  Widget _buildLiveEmergencyTicker(BuildContext context, BloodRequestModel urgentReq) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade900,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.shade900.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Flashing Radar Dot
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.white, fontSize: 12),
                children: [
                  const TextSpan(
                    text: '🚨 BREAKING SOS: ',
                    style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.4),
                  ),
                  TextSpan(
                    text: '${urgentReq.bloodGroup} needed at ${urgentReq.hospitalName}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CodeRedScreen()),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'RESPOND',
                style: TextStyle(
                  color: AppTheme.primaryRed,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. HERO "CODE RED SOS" BANNER
  Widget _buildCodeRedHeroBanner(BuildContext context, AppState appState) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFE51A24),
            Color(0xFFC2185B),
            Color(0xFF880E4F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryRed.withValues(alpha: 0.38),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.warning_amber_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'HIGH-URGENCY SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Need Blood Urgently?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Instantly alert verified donors within ${appState.searchRadiusKm.toInt()}km with pulsing GPS radar beacons & emergency Next-of-Kin SMS.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primaryRed,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.emergency_share, color: AppTheme.primaryRed, size: 20),
              label: const Text(
                'TRIGGER CODE RED SOS',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CodeRedScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 5. LIVE STATS TICKER
  Widget _buildLiveStatsRow(
    BuildContext context,
    AppState appState,
    int donorCount,
    int urgentCount,
    int hospitalCount,
  ) {
    return Row(
      children: [
        _buildStatTile(
          context,
          icon: Icons.people_alt,
          label: 'Active Donors',
          value: '$donorCount nearby',
          color: Colors.blue,
          onTap: () => onSelectTab(1), // Map Tab
        ),
        const SizedBox(width: 12),
        _buildStatTile(
          context,
          icon: Icons.notification_important,
          label: 'Critical Requests',
          value: '$urgentCount urgent',
          color: AppTheme.primaryRed,
          onTap: () => onSelectTab(2), // Requests Tab
        ),
        const SizedBox(width: 12),
        _buildStatTile(
          context,
          icon: Icons.local_hospital,
          label: 'Blood Banks',
          value: '$hospitalCount tracked',
          color: Colors.teal,
          onTap: () => onSelectTab(3), // Hospitals Tab
        ),
      ],
    );
  }

  Widget _buildStatTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 6. QUICK ACTIONS GRID
  Widget _buildQuickActionsGrid(BuildContext context, AppState appState) {
    final actions = [
      _ActionItem(
        title: 'Find Donors',
        subtitle: 'Live GPS radar',
        icon: Icons.radar,
        color: AppTheme.primaryRed,
        onTap: () => onSelectTab(1), // Map
      ),
      _ActionItem(
        title: 'Blood Requests',
        subtitle: 'Pledge & track',
        icon: Icons.bloodtype,
        color: Colors.deepOrange,
        onTap: () => onSelectTab(2), // Requests
      ),
      _ActionItem(
        title: 'Hospital Stock',
        subtitle: 'Shortage levels',
        icon: Icons.local_hospital_outlined,
        color: Colors.teal,
        onTap: () => onSelectTab(3), // Hospitals
      ),
      _ActionItem(
        title: 'Compatibility',
        subtitle: '8 blood groups',
        icon: Icons.calculate_outlined,
        color: Colors.indigo,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CompatibilityCalculatorScreen(
                initialBloodGroup: appState.currentUser.bloodGroup,
              ),
            ),
          );
        },
      ),
      _ActionItem(
        title: 'Recovery Care',
        subtitle: '15-min rest timer',
        icon: Icons.healing,
        color: Colors.green,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RecoveryCareScreen()),
          );
        },
      ),
      _ActionItem(
        title: 'Digital Pass',
        subtitle: 'QR verification',
        icon: Icons.qr_code,
        color: Colors.purple,
        onTap: () => onSelectTab(4), // Profile Tab
      ),
    ];

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.95,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final a = actions[index];
        return GestureDetector(
          onTap: a.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: a.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(a.icon, color: a.color, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  a.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  a.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 7. URGENT BLOOD REQUESTS SECTION
  Widget _buildUrgentRequestsSection(
    BuildContext context,
    AppState appState,
    List<BloodRequestModel> allRequests,
  ) {
    final topRequests = allRequests.take(2).toList();
    if (topRequests.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Center(
          child: Text(
            'No active emergency blood requests in your radius.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      children: topRequests.map((req) {
        final isMatchingMyGroup = BloodCompatibility.isCompatible(
          appState.currentUser.bloodGroup,
          req.bloodGroup,
        );

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: req.isCodeRed ? AppTheme.primaryRed.withValues(alpha: 0.4) : Colors.grey.shade200,
              width: req.isCodeRed ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: req.isCodeRed
                    ? AppTheme.primaryRed.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Blood Group Tag
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: req.isCodeRed ? AppTheme.primaryRed : Colors.grey.shade800,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        req.bloodGroup,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                req.patientName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ),
                            if (req.isCodeRed)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: const Text(
                                  'CODE RED',
                                  style: TextStyle(
                                    color: AppTheme.primaryRed,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${req.hospitalName} • ${req.urgency}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Fulfillment Progress Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pledges: ${req.unitsFulfilled} of ${req.unitsNeeded} units fulfilled',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${(req.fulfillmentProgress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: req.isFullyFulfilled ? Colors.green : AppTheme.primaryRed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: req.fulfillmentProgress,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    req.isFullyFulfilled ? Colors.green : AppTheme.primaryRed,
                  ),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 12),

              // Action buttons: Pledge / Match note
              Row(
                children: [
                  if (isMatchingMyGroup)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'You match! (${appState.currentUser.bloodGroup} → ${req.bloodGroup})',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: Text(
                        'Hospital contact: ${req.phone}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      backgroundColor: req.isFullyFulfilled ? Colors.grey : AppTheme.primaryRed,
                    ),
                    onPressed: req.isFullyFulfilled
                        ? null
                        : () {
                            final success = appState.pledgeDonation(req.id);
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('✓ You pledged 1 unit for ${req.patientName}!'),
                                  backgroundColor: Colors.green.shade800,
                                ),
                              );
                            }
                          },
                    child: Text(
                      req.isFullyFulfilled ? 'Fulfilled' : 'Pledge Unit',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // 8. RECOMMENDATION 2: COMMUNITY IMPACT & MONTHLY GOAL PROGRESS
  Widget _buildCommunityImpactCard(BuildContext context, AppState appState) {
    final pledged = appState.communityGoalPledged;
    final total = appState.communityGoalTotal;
    final progress = appState.communityGoalProgress;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.purple.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.military_tech, color: Colors.purple, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Community Blood Impact',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        'Live Pledges & Verified Donations',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${(progress * 100).toInt()}% Done',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.purple.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$pledged of $total units pledged & donated across the live network.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.purple.shade50,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.purple),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.favorite, size: 14, color: AppTheme.primaryRed),
              const SizedBox(width: 4),
              Text(
                '${total - pledged} more pledges needed to meet ICU reserve targets.',
                style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 9. RECOMMENDATION 3: UPCOMING MOBILE BLOOD CAMPS CAROUSEL
  Widget _buildUpcomingBloodDrives(
    BuildContext context,
    AppState appState,
    List<BloodDriveModel> bloodDrives,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.event_available, color: Colors.blue, size: 22),
                SizedBox(width: 6),
                Text(
                  'Upcoming Blood Drives',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            Text(
              '${bloodDrives.length} Active',
              style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (bloodDrives.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: Text(
                'No upcoming blood drives posted yet.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          )
        else
          SizedBox(
            height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: bloodDrives.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final drive = bloodDrives[index];
              return Container(
                width: 280,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: drive.isReminderSet ? Colors.blue.shade300 : Colors.grey.shade200,
                    width: drive.isReminderSet ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                drive.date.split(",").last.trim().split(" ").first,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                              Text(
                                drive.date.split(" ").last,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                drive.title,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                drive.organizer,
                                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 11, color: Colors.grey),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: Text(
                                      drive.location,
                                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${drive.registeredDonors} donors attending',
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            appState.toggleDriveReminder(drive.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(drive.isReminderSet
                                    ? 'Reminder removed for ${drive.title}'
                                    : '✓ Reminder set for ${drive.title} on ${drive.date}!'),
                                backgroundColor: drive.isReminderSet ? AppTheme.charcoal : Colors.blue.shade800,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: drive.isReminderSet ? Colors.blue.shade800 : Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  drive.isReminderSet ? Icons.alarm_on : Icons.alarm_add,
                                  size: 13,
                                  color: drive.isReminderSet ? Colors.white : Colors.blue.shade800,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  drive.isReminderSet ? 'Active' : 'Remind',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: drive.isReminderSet ? Colors.white : Colors.blue.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 10. HOSPITAL SHORTAGE RADAR SNAPSHOT
  Widget _buildHospitalShortageBanner(BuildContext context, dynamic hospital) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hospital Stock Alert',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF5D4037)),
                ),
                const SizedBox(height: 2),
                Text(
                  '${hospital.name} reported critical shortage for emergency blood units.',
                  style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => onSelectTab(3), // Switch to Hospitals Tab
            child: const Text('View Stock', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 11. DONOR ELIGIBILITY & DAILY WEARABLE READINESS METER
  Widget _buildDonorEligibilityCard(BuildContext context, AppState appState) {
    if (appState.isBloodBankAccount) {
      final user = appState.currentUser;
      final isEligible = user.isEligibleToDonate;
      final daysRemaining = user.daysUntilEligible;

      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isEligible ? Colors.green.shade300 : Colors.amber.shade300,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isEligible ? Colors.green.shade50 : Colors.amber.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isEligible ? Icons.verified : Icons.timer,
                color: isEligible ? Colors.green.shade700 : Colors.amber.shade800,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEligible ? 'Eligible to Donate Today!' : '$daysRemaining Days Until Next Donation',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isEligible ? Colors.green.shade800 : Colors.amber.shade900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isEligible
                        ? 'Your body has fully replenished healthy blood cells.'
                        : 'Medical guidelines recommend 90 days between donations.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => onSelectTab(4), // Profile Tab
              child: const Text('My Pass', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    final report = appState.donationReadinessReport;
    final Color accentColor;
    final Color bgTint;
    final IconData statusIcon;

    switch (report.status) {
      case DonationReadinessStatus.readyOkToDonate:
        accentColor = Colors.green.shade700;
        bgTint = Colors.green.shade50;
        statusIcon = Icons.verified;
        break;
      case DonationReadinessStatus.cautionDeferred:
        accentColor = Colors.red.shade700;
        bgTint = Colors.red.shade50;
        statusIcon = Icons.warning_amber_rounded;
        break;
      case DonationReadinessStatus.needsWearableCheckup:
        accentColor = Colors.teal.shade700;
        bgTint = Colors.teal.shade50;
        statusIcon = Icons.watch;
        break;
      case DonationReadinessStatus.cooldownWaiting:
        accentColor = Colors.amber.shade800;
        bgTint = Colors.amber.shade50;
        statusIcon = Icons.timer;
        break;
    }

    final bn = appState.isBangla;
    final reminderBadge = appState.dailyDonationReminderEnabled
        ? (report.daysRemaining > 0
            ? AppStrings.tr(
                bn,
                'Daily Reminder: ${report.daysRemaining} days left',
                'দৈনিক রিমাইন্ডার: আর ${report.daysRemaining} দিন বাকি',
              )
            : AppStrings.tr(
                bn,
                'Donation Day — Run Live Wearable Checkup',
                'রক্তদানের দিন — লাইভ চেকআপ সম্পন্ন করুন',
              ))
        : AppStrings.tr(bn, 'Daily countdown reminders paused', 'দৈনিক রিমাইন্ডার বন্ধ রয়েছে');

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => onSelectTab(4),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: accentColor.withValues(alpha: 0.45), width: 1.4),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: bgTint,
                shape: BoxShape.circle,
              ),
              child: Icon(statusIcon, color: accentColor, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.headline,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    report.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 13, color: accentColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          reminderBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => onSelectTab(4), // Profile Tab
              child: Text(
                report.status == DonationReadinessStatus.needsWearableCheckup ? 'Checkup' : 'Details',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 12. RECOMMENDATION 5: SPREAD THE WORD & INVITE HEROES
  Widget _buildSpreadTheWordCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryRed.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.share, color: AppTheme.primaryRed, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Spread the Word & Save Lives',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                SizedBox(height: 2),
                Text(
                  'Invite 3 friends to join RedDrop. More donors in your area means faster emergency response.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              backgroundColor: AppTheme.primaryRed,
            ),
            onPressed: () {
              const inviteText =
                  '🩸 Join me on RedDrop — the real-time emergency blood donation network! Register as a donor or find emergency blood nearby: https://reddrop.app/invite';
              Clipboard.setData(const ClipboardData(text: inviteText));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('✓ RedDrop invite link copied to clipboard! Share on WhatsApp or Facebook.'),
                  backgroundColor: Colors.green.shade800,
                ),
              );
            },
            child: const Text('Invite', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // 13. EDUCATIONAL AWARENESS MICRO-CARD
  Widget _buildAwarenessCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primaryLightRed,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.lightbulb_outline, color: AppTheme.primaryRed, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Did you know?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 2),
                Text(
                  '1 single blood donation can save up to 3 lives by separating red cells, plasma, and platelets.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // USER MAP VISIBILITY SWITCH CARD (Always Show Up on Map)
  Widget _buildShowOnMapVisibilityCard(BuildContext context, AppState appState) {
    final user = appState.currentUser;
    final isVisible = appState.isShowingOnMapAlways;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isVisible
            ? (appState.isDarkMode ? const Color(0xFF1B2E1E) : const Color(0xFFF1F8E9))
            : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isVisible ? Colors.green.shade400 : Colors.grey.shade300,
          width: isVisible ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isVisible ? Colors.green.shade100 : Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isVisible ? Icons.location_searching : Icons.location_off_outlined,
                  color: isVisible ? Colors.green.shade800 : Colors.grey.shade600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Always Show Me on Map',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      isVisible
                          ? 'Broadcasting your blood group (${user.bloodGroup}) & contact info to nearby users'
                          : 'Turn on to appear on the map for nearby seekers anytime',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isVisible,
                activeThumbColor: Colors.green.shade700,
                onChanged: (val) {
                  appState.setShowOnMapAlways(val);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        val
                            ? '✓ You are now visible on the live map as ${user.bloodGroup} (${user.phone})'
                            : 'Map donor visibility turned off',
                      ),
                      backgroundColor: val ? Colors.green.shade800 : AppTheme.charcoal,
                    ),
                  );
                },
              ),
            ],
          ),
          if (isVisible) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: appState.isDarkMode ? 0.08 : 0.8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.visibility, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Live Pin: ${user.bloodGroup} • ${user.phone}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => onSelectTab(1),
                    child: const Text(
                      'View Map →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // USER PERSONAL INFO & BLOOD DETAILS CARD
  Widget _buildPersonalDetailsCard(BuildContext context, AppState appState) {
    final user = appState.currentUser;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.badge_outlined, color: AppTheme.primaryRed, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Personal Info & Blood Profile',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _showEditPersonalInfoDialog(context, appState),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const Divider(height: 16),
          _buildInfoRow(Icons.person_outline, 'Full Name', user.name),
          _buildInfoRow(Icons.water_drop_outlined, 'Blood Group', '${user.bloodGroup} (${user.donorId})'),
          _buildInfoRow(Icons.phone_outlined, 'Contact Phone', user.phone),
          _buildInfoRow(Icons.mail_outline, 'Email Address', user.email),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLightRed.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${user.totalDonations}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                      const Text('Total Donations', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${user.livesSaved}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Colors.green.shade800,
                        ),
                      ),
                      const Text('Lives Impacted', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditPersonalInfoDialog(BuildContext context, AppState appState) {
    final user = appState.currentUser;
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    final emailController = TextEditingController(text: user.email);
    String selectedBg = user.bloodGroup;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: const Text('Update Personal Info', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Contact Phone', prefixIcon: Icon(Icons.phone_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.mail_outline)),
                  ),
                  const SizedBox(height: 14),
                  const Text('Blood Group', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: BloodCompatibility.bloodGroups.map((bg) {
                      final isSel = selectedBg == bg;
                      return ChoiceChip(
                        label: Text(bg),
                        selected: isSel,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : AppTheme.charcoal,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                        onSelected: (_) => setDialogState(() => selectedBg = bg),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  appState.updatePersonalInfo(
                    name: nameController.text,
                    phone: phoneController.text,
                    email: emailController.text,
                    bloodGroup: selectedBg,
                  );
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('✓ Personal info updated!'),
                      backgroundColor: Colors.green.shade800,
                    ),
                  );
                },
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  // LAST DONATED BLOOD HISTORY LIST & MINI-PHYSICAL VITALS
  Widget _buildDonationHistorySection(BuildContext context, AppState appState) {
    final List<DonationRecordModel> history = appState.donationHistory;
    final latestVitals = appState.latestVitalsRecord;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.monitor_heart_outlined, color: AppTheme.primaryRed, size: 22),
                SizedBox(width: 8),
                Text(
                  'Health Vitals & Donations',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _showLogVitalsDialog(context, appState),
              icon: const Icon(Icons.add_circle_outline, size: 16),
              label: const Text('Log Vitals', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Latest Mini-Physical Vitals Summary Card
        if (latestVitals != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.teal.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medical_information_outlined, size: 16, color: Colors.teal.shade700),
                        const SizedBox(width: 6),
                        const Text(
                          'Latest Mini-Physical Vitals',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    Text(
                      DateFormat('MMM d, yyyy').format(latestVitals.date),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildVitalMetricTile(
                      label: 'Hemoglobin',
                      value: latestVitals.hemoglobinGdL != null
                          ? '${latestVitals.hemoglobinGdL!.toStringAsFixed(1)} g/dL'
                          : '--',
                      icon: Icons.water_drop_outlined,
                      color: AppTheme.primaryRed,
                    ),
                    const SizedBox(width: 8),
                    _buildVitalMetricTile(
                      label: 'Blood Pressure',
                      value: latestVitals.bloodPressure ?? '--',
                      icon: Icons.favorite_border,
                      color: Colors.teal.shade700,
                    ),
                    const SizedBox(width: 8),
                    _buildVitalMetricTile(
                      label: 'Pulse Rate',
                      value: latestVitals.pulseBpm != null
                          ? '${latestVitals.pulseBpm} bpm'
                          : '--',
                      icon: Icons.timeline,
                      color: Colors.indigo.shade700,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: Text('No blood donations recorded yet.', style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...history.map((record) {
            final formattedDate = DateFormat('MMM d, yyyy').format(record.date);
            return GestureDetector(
              onTap: () => _showDonationVitalsDialog(context, record),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLightRed,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              record.bloodGroup,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryRed,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.facilityName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$formattedDate • ${record.componentType} (${record.units} unit)',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              Text(
                                'Certificate: ${record.certificateId}',
                                style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${record.daysAgo}d ago',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (record.hasVitals) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (record.hemoglobinGdL != null)
                            _buildCompactVitalPill(
                              'Hb: ${record.hemoglobinGdL!.toStringAsFixed(1)} g/dL',
                              Colors.red.shade50,
                              AppTheme.primaryRed,
                            ),
                          if (record.bloodPressure != null)
                            _buildCompactVitalPill(
                              'BP: ${record.bloodPressure} mmHg',
                              Colors.teal.shade50,
                              Colors.teal.shade800,
                            ),
                          if (record.pulseBpm != null)
                            _buildCompactVitalPill(
                              'Pulse: ${record.pulseBpm} bpm',
                              Colors.indigo.shade50,
                              Colors.indigo.shade800,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildVitalMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 9, color: Colors.grey.shade700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactVitalPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  void _showDonationVitalsDialog(BuildContext context, DonationRecordModel record) {
    final formattedDate = DateFormat('MMMM d, yyyy').format(record.date);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: const [
            Icon(Icons.medical_services_outlined, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(
              child: Text('Mini-Physical & Certificate', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(record.facilityName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 2),
            Text('$formattedDate • ${record.componentType}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const Divider(height: 20),
            _buildInfoRow(
              Icons.water_drop_outlined,
              'Hemoglobin',
              record.hemoglobinGdL != null ? '${record.hemoglobinGdL!.toStringAsFixed(1)} g/dL' : 'Not recorded',
            ),
            _buildInfoRow(
              Icons.favorite_border,
              'Blood Pressure',
              record.bloodPressure != null ? '${record.bloodPressure} mmHg' : 'Not recorded',
            ),
            _buildInfoRow(
              Icons.timeline,
              'Pulse',
              record.pulseBpm != null ? '${record.pulseBpm} bpm' : 'Not recorded',
            ),
            _buildInfoRow(
              Icons.verified_outlined,
              'Certificate ID',
              record.certificateId,
            ),
            if (record.screeningNotes != null && record.screeningNotes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  record.screeningNotes!,
                  style: TextStyle(fontSize: 11, color: Colors.green.shade900, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLogVitalsDialog(BuildContext context, AppState appState) {
    final facilityController = TextEditingController();
    final hbController = TextEditingController();
    final bpController = TextEditingController();
    final pulseController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.monitor_heart_outlined, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(
              child: Text('Log Mini-Physical Vitals', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: facilityController,
                decoration: const InputDecoration(
                  labelText: 'Clinic / Blood Bank',
                  prefixIcon: Icon(Icons.local_hospital_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hbController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Hemoglobin (g/dL)',
                  hintText: '14.2',
                  prefixIcon: Icon(Icons.water_drop_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bpController,
                decoration: const InputDecoration(
                  labelText: 'Blood Pressure (mmHg)',
                  hintText: '120/78',
                  prefixIcon: Icon(Icons.favorite_border),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pulseController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Pulse Rate (bpm)',
                  hintText: '72',
                  prefixIcon: Icon(Icons.timeline),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Screening Notes',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final hb = double.tryParse(hbController.text.trim());
              final pulse = int.tryParse(pulseController.text.trim());
              appState.logDonationWithVitals(
                facilityName: facilityController.text,
                hemoglobinGdL: hb,
                bloodPressure: bpController.text,
                pulseBpm: pulse,
                screeningNotes: notesController.text.trim(),
              );
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('✓ Mini-physical vitals & donation record saved!'),
                  backgroundColor: Colors.green.shade800,
                ),
              );
            },
            child: const Text('Save Record'),
          ),
        ],
      ),
    );
  }
}

class _ActionItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  _ActionItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
