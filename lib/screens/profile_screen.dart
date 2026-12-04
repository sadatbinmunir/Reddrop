import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';
import '../models/donor_badge_model.dart';
import '../models/emergency_contact_model.dart';
import '../models/user_model.dart';
import '../models/wearable_health_model.dart';
import 'auth_screen.dart';
import 'compatibility_calculator_screen.dart';
import 'recovery_care_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showEligibilityQuiz(BuildContext context) {
    bool q1Weight = true;
    bool q2Tattoo = false; // "No" is healthy
    bool q3FeelingWell = true;
    bool q4ThreeMonths = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isEligible = q1Weight && !q2Tattoo && q3FeelingWell && q4ThreeMonths;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: const [
                      Icon(Icons.health_and_safety, color: AppTheme.primaryRed, size: 26),
                      SizedBox(width: 10),
                      Text(
                        'Pre-Donation Health Quiz',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quick 30-second medical safety screening before you donate',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),

                  // Question 1
                  _buildQuizQuestion(
                    context,
                    '1. Is your body weight at least 50 kg (110 lbs)?',
                    q1Weight,
                    (val) => setModalState(() => q1Weight = val),
                  ),
                  const SizedBox(height: 10),

                  // Question 2
                  _buildQuizQuestion(
                    context,
                    '2. Any new tattoo or piercing in the last 6 months?',
                    q2Tattoo,
                    (val) => setModalState(() => q2Tattoo = val),
                    desirableIsYes: false,
                  ),
                  const SizedBox(height: 10),

                  // Question 3
                  _buildQuizQuestion(
                    context,
                    '3. Feeling healthy with no fever or flu symptoms today?',
                    q3FeelingWell,
                    (val) => setModalState(() => q3FeelingWell = val),
                  ),
                  const SizedBox(height: 10),

                  // Question 4
                  _buildQuizQuestion(
                    context,
                    '4. Has it been at least 3 months since your last donation?',
                    q4ThreeMonths,
                    (val) => setModalState(() => q4ThreeMonths = val),
                  ),
                  const SizedBox(height: 20),

                  // Result preview
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isEligible ? Colors.green.shade50 : Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isEligible ? Colors.green.shade300 : Colors.amber.shade300,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isEligible ? Icons.check_circle : Icons.warning_amber_rounded,
                          color: isEligible ? Colors.green.shade700 : Colors.amber.shade900,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isEligible
                                ? 'All checks passed! You are medically cleared to donate.'
                                : 'You are currently in a medical rest/waiting period.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isEligible ? Colors.green.shade900 : Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isEligible ? Colors.green.shade700 : AppTheme.charcoal,
                      ),
                      onPressed: () {
                        final appState = Provider.of<AppState>(context, listen: false);
                        appState.updateHealthQuizStatus(isEligible);
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isEligible
                                ? '✓ Health quiz passed! Verified Donor badge awarded.'
                                : 'Quiz completed. Please rest before donating.'),
                            backgroundColor: isEligible ? Colors.green.shade800 : AppTheme.charcoal,
                          ),
                        );
                      },
                      child: const Text('Save & Update Medical Status'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static Widget _buildQuizQuestion(
    BuildContext context,
    String question,
    bool currentValue,
    ValueChanged<bool> onChanged, {
    bool desirableIsYes = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              question,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Switch(
            value: currentValue,
            activeThumbColor: desirableIsYes ? Colors.green : AppTheme.primaryRed,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  void _showBadgeDialog(BuildContext context, DonorBadgeModel badge) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: badge.badgeColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: badge.badgeColor, width: 2),
              ),
              child: Icon(badge.icon, size: 36, color: badge.badgeColor),
            ),
            const SizedBox(height: 14),
            Text(
              badge.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              badge.description,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: badge.isUnlocked ? Colors.green.shade50 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge.isUnlocked ? '✓ UNLOCKED' : 'LOCKED • Requires: ${badge.requirement}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: badge.isUnlocked ? Colors.green.shade800 : Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showShareHealthSummaryDialog(BuildContext context, AppState appState) async {
    final summaryText = appState.buildShareableHealthSummaryText();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.assignment_ind_outlined, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Share Health & Readiness Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            width: double.maxFinite,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: SelectableText(
              summaryText,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace', height: 1.4),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: summaryText));
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Health summary copied! Ready to paste to your clinic nurse or doctor.'),
                  backgroundColor: AppTheme.charcoal,
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Summary'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLastDonationDate(BuildContext context, AppState appState) async {
    final now = DateTime.now();
    final currentLast = appState.currentUser.lastDonationDate;
    final initial = currentLast != null && !currentLast.isAfter(now) ? currentLast : now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: now,
      helpText: 'Select Your Last Blood Donation Date',
    );
    if (picked == null || !context.mounted) return;

    appState.updateLastDonationDate(picked);
    final report = appState.donationReadinessReport;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          report.daysRemaining > 0
              ? 'Last donation updated. ${report.daysRemaining} days until next eligible date.'
              : 'Last donation updated. You are past the 90-day recovery period!',
        ),
        backgroundColor: AppTheme.charcoal,
      ),
    );
  }

  Future<void> _runLiveWearableCheckup(BuildContext context, AppState appState) async {
    final outcome = await appState.syncWearableHealthData();
    if (!context.mounted) return;

    final report = appState.donationReadinessReport;
    final Color statusColor;
    final IconData statusIcon;
    switch (report.status) {
      case DonationReadinessStatus.readyOkToDonate:
        statusColor = Colors.green.shade700;
        statusIcon = Icons.verified;
        break;
      case DonationReadinessStatus.cautionDeferred:
        statusColor = Colors.red.shade700;
        statusIcon = Icons.warning_amber_rounded;
        break;
      case DonationReadinessStatus.needsWearableCheckup:
        statusColor = Colors.teal.shade700;
        statusIcon = Icons.watch;
        break;
      case DonationReadinessStatus.cooldownWaiting:
        statusColor = Colors.amber.shade800;
        statusIcon = Icons.timer;
        break;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Icon(statusIcon, color: statusColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                report.headline,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: statusColor),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.summary, style: const TextStyle(fontSize: 13)),
              if (!outcome.success) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Text(
                    outcome.message,
                    style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Combined Readiness Breakdown',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...report.checks.map((check) {
                final icon = check.passed == true
                    ? Icons.check_circle
                    : (check.passed == false ? Icons.error : Icons.schedule);
                final color = check.passed == true
                    ? Colors.green
                    : (check.passed == false ? Colors.red : Colors.grey);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 18, color: color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(check.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            Text(check.detail, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          if (outcome.needsHealthConnectInstall)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                appState.installHealthConnectProvider();
              },
              child: const Text('Install Health Connect'),
            ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildWearableMetricTile(BuildContext context, String label, String value, String unit, IconData icon, bool isHealthy) {
    final hasValue = value != '--';
    final accent = !hasValue
        ? Colors.grey
        : (isHealthy ? Colors.green.shade700 : Colors.red.shade700);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: hasValue
              ? accent.withValues(alpha: 0.08)
              : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasValue ? accent.withValues(alpha: 0.35) : Colors.grey.shade300,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: accent),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: hasValue ? accent : Colors.grey.shade500,
              ),
            ),
            if (unit.isNotEmpty)
              Text(
                unit,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWearableHealthSection(BuildContext context, AppState appState) {
    final bn = appState.isBangla;
    final vitals = appState.wearableVitals;
    final dateFmt = DateFormat('MMM d, h:mm a');
    final syncLabel = vitals != null
        ? '${vitals.sourceApp}${vitals.deviceModel != null ? ' • ${vitals.deviceModel}' : ''} • ${AppStrings.tr(bn, "Synced", "সিঙ্ক হয়েছে")} ${dateFmt.format(vitals.syncedAt)}'
        : AppStrings.tr(
            bn,
            'Connect smartwatch data via Google Health Connect / Samsung Health',
            'গুগল হেলথ কানেক্ট / স্যামসাং হেলথ দিয়ে স্মার্টওয়াচ যুক্ত করুন',
          );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: vitals != null ? Colors.teal.shade300 : Colors.grey.shade300,
          width: vitals != null ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.watch_outlined, color: Colors.teal.shade700, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr(bn, 'Google & Samsung Health Sync', 'গুগল ও স্যামসাং হেলথ সিঙ্ক'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      syncLabel,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildWearableMetricTile(
                context,
                AppStrings.tr(bn, 'Pulse', 'পালস'),
                vitals?.heartRateBpm != null ? '${vitals!.heartRateBpm}' : '--',
                'bpm',
                Icons.favorite_outline,
                vitals?.isPulseInDonationRange ?? true,
              ),
              const SizedBox(width: 8),
              _buildWearableMetricTile(
                context,
                AppStrings.tr(bn, 'Blood Pressure', 'রক্তচাপ'),
                vitals?.bloodPressureFormatted ?? '--',
                'mmHg',
                Icons.monitor_heart_outlined,
                vitals?.isBpInDonationRange ?? true,
              ),
              const SizedBox(width: 8),
              _buildWearableMetricTile(
                context,
                AppStrings.tr(bn, 'SpO2', 'অক্সিজেন'),
                vitals?.oxygenSaturationPct != null
                    ? '${vitals!.oxygenSaturationPct!.toStringAsFixed(0)}%'
                    : '--',
                'oxygen',
                Icons.air,
                vitals?.isSpo2Healthy ?? true,
              ),
            ],
          ),
          if (appState.wearableStatusMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              appState.wearableStatusMessage!,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: appState.isSyncingWearable
                      ? null
                      : () async {
                          final outcome = await appState.syncWearableHealthData();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(outcome.message),
                              backgroundColor: AppTheme.charcoal,
                            ),
                          );
                        },
                  icon: appState.isSyncingWearable
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sync, size: 18),
                  label: Text(
                    appState.isSyncingWearable
                        ? 'Syncing...'
                        : (vitals != null ? 'Refresh Watch Vitals' : 'Connect & Sync Wearable'),
                  ),
                ),
              ),
              if (appState.wearableNeedsInstall) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => appState.installHealthConnectProvider(),
                  child: const Text('Install'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showAddEmergencyContactDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedRelationship = 'Family';
    final relationships = ['Family', 'Parent', 'Spouse / Partner', 'Sibling', 'Doctor', 'Friend'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Row(
              children: const [
                Icon(Icons.contact_emergency, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Text('Add Emergency Contact', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This contact will receive instant SMS alerts with your live GPS location during a Code Red emergency.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'Enter contact name',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Mobile Phone',
                      hintText: 'e.g. +1 555-019-2834',
                      prefixIcon: const Icon(Icons.phone),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRelationship,
                    decoration: InputDecoration(
                      labelText: 'Relationship',
                      prefixIcon: const Icon(Icons.people_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: relationships.map((rel) {
                      return DropdownMenuItem(value: rel, child: Text(rel));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedRelationship = val);
                      }
                    },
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
                  final name = nameController.text.trim();
                  final phone = phoneController.text.trim();
                  if (name.isNotEmpty && phone.isNotEmpty) {
                    Provider.of<AppState>(context, listen: false).addEmergencyContact(
                      name: name,
                      phone: phone,
                      relationship: selectedRelationship,
                    );
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✓ Added $name as emergency contact.'),
                        backgroundColor: Colors.green.shade800,
                      ),
                    );
                  }
                },
                child: const Text('Save Contact'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;
    final badges = appState.donorBadges;
    final appointments = appState.myAppointments;

    // Enriched QR Code data payload (verified by Blood Bank Dashboard scanner)
    final report = appState.donationReadinessReport;
    final wearable = appState.wearableVitals;
    final wearableSummary = wearable != null && wearable.hasAnyReadings
        ? 'Pulse ${wearable.heartRateBpm ?? "--"} bpm • BP ${wearable.bloodPressureFormatted ?? "--"} • SpO2 ${wearable.oxygenSaturationPct?.toStringAsFixed(0) ?? "--"}%'
        : null;
    final qrData = jsonEncode({
      'app': 'RedDrop',
      'uid': user.id,
      'donorId': user.donorId,
      'name': user.name,
      'bloodGroup': user.bloodGroup,
      'phone': user.phone,
      'isEligible': user.isEligibleToDonate,
      'healthCleared': user.isHealthQuizPassed,
      'recentlyScreened': user.isRecentlyScreened,
      'donationType': user.lastDonationType.label,
      'readinessHeadline': report.headline,
      'wearableSummary': wearableSummary,
    });

    // Countdown logic based on user's donation component interval
    final daysUntilEligible = user.daysUntilEligible;
    final requiredDays = user.requiredCooldownDays;
    final isEligibleNow = user.isEligibleToDonate;
    final double elapsedProgress = ((requiredDays - daysUntilEligible) / requiredDays).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(appState.isBangla, 'Profile & Donor Hub', 'প্রোফাইল ও ডোনার হাব')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(child: AppStrings.buildLanguagePill(context, appState)),
          ),
          // Dark Mode Toggle Button (Feature 5)
          IconButton(
            tooltip: appState.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(
              appState.isDarkMode ? Icons.light_mode : Icons.dark_mode,
              color: appState.isDarkMode ? Colors.amber : AppTheme.charcoal,
            ),
            onPressed: () => appState.toggleTheme(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (appState.isFirebaseAuthenticated && !appState.isEmailVerified) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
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
                        Icon(Icons.mark_email_unread_outlined, color: Colors.amber.shade900, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Verify your email address (${user.email})',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Check your inbox for the Firebase verification link, then tap Check Status.',
                      style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () async {
                            final err = await appState.resendVerificationEmail();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(err ?? 'Verification email sent to ${user.email}!'),
                                backgroundColor: AppTheme.charcoal,
                              ),
                            );
                          },
                          child: const Text('Resend Email'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final ok = await appState.refreshEmailVerificationStatus();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? '✓ Email verified!'
                                    : 'Not verified yet — click the link in your email first.'),
                                backgroundColor: ok ? Colors.green.shade800 : AppTheme.charcoal,
                              ),
                            );
                          },
                          child: const Text('Check Status', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            // 1. DIGITAL DONOR CARD (RedDrop Pass with QR Code)
            Container(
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
                    color: AppTheme.primaryRed.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card Header: Brand & Pass Label
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.water_drop, color: Colors.white, size: 22),
                          SizedBox(width: 6),
                          Text(
                            'RedDrop',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          user.isDonor ? 'OFFICIAL DONOR PASS' : 'STANDARD PASS',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Middle: QR Code + Blood Group
                  Row(
                    children: [
                      // Real Scannable QR Code
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: QrImageView(
                          data: qrData,
                          version: QrVersions.auto,
                          size: 76.0,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ID: ${user.donorId}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    user.isHealthQuizPassed ? Icons.verified : Icons.help_outline,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    user.isRecentlyScreened
                                        ? AppStrings.tr(appState.isBangla, 'Recently Screened ✓', 'সম্প্রতি যাচাইকৃত ✓')
                                        : (user.isHealthQuizPassed
                                            ? AppStrings.tr(appState.isBangla, 'Verified Eligible', 'যোগ্য ডোনার')
                                            : AppStrings.tr(appState.isBangla, 'Check Required', 'যাচাই প্রয়োজন')),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Big Blood Group Circle
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black26, blurRadius: 6),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            user.bloodGroup,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Bottom: Scan instruction & Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Scan QR at hospital for instant verification',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${user.totalDonations} Donations • ${user.livesSaved} Saved',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. COMBINED DONATION READINESS, DAILY COUNTDOWN & WEARABLE SYNC
            if (!appState.isBloodBankAccount) ...[
              Builder(
                builder: (context) {
                  final report = appState.donationReadinessReport;
                  final Color accentColor;
                  switch (report.status) {
                    case DonationReadinessStatus.readyOkToDonate:
                      accentColor = Colors.green;
                      break;
                    case DonationReadinessStatus.cautionDeferred:
                      accentColor = Colors.red;
                      break;
                    case DonationReadinessStatus.needsWearableCheckup:
                      accentColor = Colors.teal;
                      break;
                    case DonationReadinessStatus.cooldownWaiting:
                      accentColor = Colors.amber.shade800;
                      break;
                  }

                  final nextEligible = report.nextEligibleDate;
                  final nextDateLabel = nextEligible != null
                      ? 'Next eligible: ${DateFormat('MMM d, y').format(nextEligible)}'
                      : (user.lastDonationDate == null
                          ? 'No previous donation recorded'
                          : 'Eligible starting today');

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: 62,
                                      height: 62,
                                      child: CircularProgressIndicator(
                                        value: elapsedProgress,
                                        strokeWidth: 6,
                                        backgroundColor: Colors.grey.shade200,
                                        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                                      ),
                                    ),
                                    Text(
                                      report.daysRemaining == 0 ? '100%' : '${report.daysRemaining}d',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: accentColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: accentColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          report.headline,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: accentColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        report.summary,
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        nextDateLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              secondary: const Icon(Icons.notifications_active_outlined, color: AppTheme.primaryRed),
                              title: Text(
                                AppStrings.tr(
                                  appState.isBangla,
                                  'Daily Countdown Reminder',
                                  'দৈনিক কাউন্টডাউন রিমাইন্ডার',
                                ),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                report.daysRemaining > 0
                                    ? AppStrings.tr(
                                        appState.isBangla,
                                        'Counting down daily: ${report.daysRemaining} days left until next donation',
                                        'প্রতিদিনের কাউন্টডাউন: পরবর্তী রক্তদানে আর ${report.daysRemaining} দিন বাকি',
                                      )
                                    : AppStrings.tr(
                                        appState.isBangla,
                                        'Donation Day active — run wearable checkup to confirm readiness',
                                        'রক্তদানের দিন চালু — নিশ্চিত হতে লাইভ চেকআপ করুন',
                                      ),
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              value: appState.dailyDonationReminderEnabled,
                              onChanged: (val) => appState.toggleDailyDonationReminder(val),
                            ),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            const Text(
                              'Combined Eligibility & Health Inputs',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            ...report.checks.map((item) {
                              final icon = item.passed == true
                                  ? Icons.check_circle
                                  : (item.passed == false ? Icons.error_outline : Icons.radio_button_unchecked);
                              final color = item.passed == true
                                  ? Colors.green.shade700
                                  : (item.passed == false ? Colors.red.shade700 : Colors.grey);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Icon(icon, size: 16, color: color),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          style: DefaultTextStyle.of(context).style.copyWith(fontSize: 11),
                                          children: [
                                            TextSpan(
                                              text: '${item.title}: ',
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            TextSpan(
                                              text: item.detail,
                                              style: TextStyle(color: Colors.grey.shade600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 10),
                            const Text(
                              'Donation Component Interval',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: DonationType.values.map((t) {
                                final isSel = user.lastDonationType == t;
                                return ChoiceChip(
                                  label: Text('${t.label} (${t.cooldownDays}d)'),
                                  selected: isSel,
                                  selectedColor: AppTheme.primaryRed,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isSel ? Colors.white : AppTheme.charcoal,
                                  ),
                                  onSelected: (_) => appState.updateDonationType(t),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _pickLastDonationDate(context, appState),
                                    icon: const Icon(Icons.event_note, size: 17),
                                    label: Text(
                                      AppStrings.tr(appState.isBangla, 'Last Donated', 'শেষ রক্তদান'),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: appState.isSyncingWearable
                                        ? null
                                        : () => _runLiveWearableCheckup(context, appState),
                                    icon: const Icon(Icons.medical_services_outlined, size: 17),
                                    label: Text(
                                      report.daysRemaining == 0
                                          ? AppStrings.tr(appState.isBangla, 'Live Checkup', 'লাইভ চেকআপ')
                                          : AppStrings.tr(appState.isBangla, 'Sync & Check', 'সিঙ্ক ও যাচাই'),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _showShareHealthSummaryDialog(context, appState),
                                icon: const Icon(Icons.share_outlined, size: 17),
                                label: Text(
                                  AppStrings.tr(
                                    appState.isBangla,
                                    'Share / Copy Health Summary for Nurse',
                                    'নার্সের জন্য হেলথ সামারি কপি / শেয়ার করুন',
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildWearableHealthSection(context, appState),
                    ],
                  );
                },
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isEligibleNow ? Colors.green.shade300 : Colors.amber.shade300,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: CircularProgressIndicator(
                            value: elapsedProgress,
                            strokeWidth: 6,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isEligibleNow ? Colors.green : Colors.amber.shade800,
                            ),
                          ),
                        ),
                        Text(
                          isEligibleNow ? '100%' : '${(elapsedProgress * 100).toInt()}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isEligibleNow ? Colors.green.shade800 : Colors.amber.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEligibleNow ? 'Eligible to Donate Today!' : '$daysUntilEligible Days Until Next Donation',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isEligibleNow ? Colors.green.shade800 : Colors.amber.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isEligibleNow
                                ? 'Your body has fully replenished red blood cells.'
                                : 'Medical guidelines require 90 days between donations.',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // POST-DONATION RECOVERY CARE GUIDE BANNER (Feature 2)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.teal.shade300),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.healing_rounded, color: Colors.teal, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Post-Donation Care & Recovery',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '15-min rest timer, hydration tracker, & meal guide',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RecoveryCareScreen(),
                        ),
                      );
                    },
                    child: const Text('Open Guide', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3. "BLOOD HERO" ACHIEVEMENTS & BADGES (Feature 4)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Blood Hero Badges',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${badges.where((b) => b.isUnlocked).length}/${badges.length} Unlocked',
                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: badges.map((badge) {
                  return GestureDetector(
                    onTap: () => _showBadgeDialog(context, badge),
                    child: Container(
                      width: 95,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: badge.isUnlocked ? badge.badgeColor : Colors.grey.shade300,
                          width: badge.isUnlocked ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: badge.isUnlocked
                                  ? badge.badgeColor.withValues(alpha: 0.15)
                                  : Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              badge.icon,
                              color: badge.isUnlocked ? badge.badgeColor : Colors.grey.shade400,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            badge.title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badge.isUnlocked ? null : Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            badge.isUnlocked ? 'Unlocked' : 'Locked',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: badge.isUnlocked ? Colors.green : Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // 4. INTERACTIVE COMPATIBILITY CALCULATOR BANNER (Feature 1)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLightRed,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.calculate_outlined, color: AppTheme.primaryRed, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Blood Compatibility Matrix',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Interactive visual calculator for all 8 blood groups',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CompatibilityCalculatorScreen(initialBloodGroup: user.bloodGroup),
                        ),
                      );
                    },
                    child: const Text('Explore', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // EMERGENCY FAMILY CONTACTS (Next-of-Kin SOS) (Feature 1)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.contact_emergency, color: AppTheme.primaryRed, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Next-of-Kin Contacts',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add'),
                        onPressed: () => _showAddEmergencyContactDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Auto-notified via SMS with your live GPS location when CODE RED is triggered.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 14),
                  if (user.emergencyContacts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No emergency contacts saved. Tap "+ Add" to designate your next-of-kin.',
                              style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...user.emergencyContacts.map((EmergencyContactModel contact) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppTheme.primaryRed.withValues(alpha: 0.12),
                              child: const Icon(Icons.person, color: AppTheme.primaryRed, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        contact.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          contact.relationship,
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    contact.phone,
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove Contact',
                              icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                              onPressed: () {
                                appState.removeEmergencyContact(contact.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Removed ${contact.name}')),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 5. MY BOOKED APPOINTMENTS (Feature 2)
            if (appointments.isNotEmpty) ...[
              const Text(
                'My Scheduled Donation Passes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...appointments.map((apt) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.event, color: Colors.green, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              apt.hospitalName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Date: ${apt.date.month}/${apt.date.day} • Slot: ${apt.timeSlot}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cancel Appointment',
                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                        onPressed: () => appState.cancelAppointment(apt.id),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),
            ],

            // 6. HEALTH QUIZ SCREENING CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: user.isHealthQuizPassed ? Colors.green.shade50 : Colors.amber.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      user.isHealthQuizPassed ? Icons.health_and_safety : Icons.assignment_late_outlined,
                      color: user.isHealthQuizPassed ? Colors.green.shade700 : Colors.amber.shade800,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pre-Donation Medical Screening',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.isHealthQuizPassed
                              ? 'Status: Verified medically cleared'
                              : 'Status: Pending screening check',
                          style: TextStyle(
                            fontSize: 12,
                            color: user.isHealthQuizPassed ? Colors.green.shade800 : Colors.amber.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showEligibilityQuiz(context),
                    child: Text(
                      user.isHealthQuizPassed ? 'Retake' : 'Start',
                      style: const TextStyle(color: AppTheme.primaryRed, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 7. LANGUAGE (ENGLISH / বাংলা) & DONOR MODE SWITCH
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.translate, color: AppTheme.primaryRed),
                title: Text(
                  AppStrings.tr(appState.isBangla, 'Bangla Language (বাংলা)', 'বাংলা ভাষা (Bangla)'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  appState.isBangla
                      ? 'বর্তমানে বাংলা ভাষায় চলছে — ইংরেজিতে ফিরতে বন্ধ করুন'
                      : 'Switch app labels & readiness report between English and বাংলা',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                value: appState.isBangla,
                activeThumbColor: Colors.green,
                onChanged: (val) => appState.setLanguage(val),
              ),
            ),
            const SizedBox(height: 14),

            // 7A-2. PRIVATE MODE (INCOGNITO)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: appState.isPrivateMode ? Colors.indigo.shade300 : Colors.grey.shade300,
                ),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.visibility_off_outlined,
                  color: appState.isPrivateMode ? Colors.indigo : AppTheme.primaryRed,
                ),
                title: Text(
                  AppStrings.tr(appState.isBangla, 'Private Mode', 'প্রাইভেট মোড'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  appState.isBangla
                      ? 'মানচিত্র ও ডোনার তালিকা থেকে আপনার প্রোফাইল ও নম্বর গোপন রাখুন'
                      : 'Hide your profile from the public map & donor directory and mask your phone',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                value: appState.isPrivateMode,
                activeThumbColor: Colors.indigo,
                onChanged: (val) => appState.togglePrivateMode(val),
              ),
            ),
            const SizedBox(height: 20),

            // 7B. DUAL-MODE TOGGLE SWITCH CARD
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: user.isDonor
                    ? (appState.isDarkMode ? const Color(0xFF1B2E1E) : const Color(0xFFF1F8E9))
                    : Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: user.isDonor ? Colors.green.shade300 : Colors.grey.shade300,
                  width: user.isDonor ? 2 : 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      AppStrings.tr(appState.isBangla, 'Donor Mode Switch', 'ডোনার মোড সুইচ'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      user.isDonor
                          ? 'You are visible to people needing blood in emergencies'
                          : 'Turn on to register yourself as an emergency blood donor',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    value: user.isDonor,
                    activeThumbColor: Colors.green,
                    onChanged: (val) {
                      appState.toggleDonorMode(val);
                    },
                  ),

                  if (user.isDonor) ...[
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Available to Donate Now',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Toggle off when you are unwell or traveling',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      value: user.isAvailable,
                      activeThumbColor: AppTheme.primaryRed,
                      onChanged: (val) => appState.toggleDonorAvailability(val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Broadcast Live GPS Location',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Shows your live location pin on the community map within 10km',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      value: user.broadcastLiveLocation,
                      activeThumbColor: Colors.blue,
                      onChanged: (val) => appState.toggleLiveLocationBroadcast(val),
                    ),
                  ],
                ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 8. Blood Group Selector
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      appState.isBangla,
                      'Select Your Blood Group',
                      'আপনার রক্তের গ্রুপ নির্বাচন করুন',
                    ),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BloodCompatibility.bloodGroups.map((bg) {
                      final isSelected = user.bloodGroup == bg;
                      return ChoiceChip(
                        label: Text(bg),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : null,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: Colors.grey.shade100,
                        side: BorderSide.none,
                        onSelected: (val) {
                          appState.updateUserBloodGroup(bg);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 9. ACCOUNT DELETION (PRIVACY & PLAY COMPLIANCE)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.delete_forever_outlined, color: AppTheme.primaryRed, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.tr(appState.isBangla, 'Delete Account', 'অ্যাকাউন্ট মুছে ফেলুন'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                        Text(
                          AppStrings.tr(
                            appState.isBangla,
                            'Permanently remove your profile and saved health data',
                            'আপনার প্রোফাইল ও সংরক্ষিত স্বাস্থ্য তথ্য স্থায়ীভাবে মুছুন',
                          ),
                          style: TextStyle(fontSize: 11, color: Colors.red.shade900),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          title: Text(
                            AppStrings.tr(appState.isBangla, 'Delete My Account?', 'অ্যাকাউন্ট মুছবেন?'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          content: Text(
                            AppStrings.tr(
                              appState.isBangla,
                              'This permanently removes your RedDrop profile, donation records, and wearable snapshot. This cannot be undone.',
                              'এটি আপনার RedDrop প্রোফাইল, রক্তদানের ইতিহাস ও স্বাস্থ্য তথ্য স্থায়ীভাবে মুছে ফেলবে।',
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: Text(AppStrings.tr(appState.isBangla, 'Cancel', 'বাতিল')),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: Text(AppStrings.tr(appState.isBangla, 'Delete', 'মুছুন')),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      final err = await appState.deleteMyAccount();
                      if (!context.mounted) return;
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err), backgroundColor: AppTheme.primaryRed),
                        );
                        return;
                      }
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                        (route) => false,
                      );
                    },
                    child: Text(
                      AppStrings.tr(appState.isBangla, 'Delete', 'মুছুন'),
                      style: const TextStyle(color: AppTheme.primaryRed, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
