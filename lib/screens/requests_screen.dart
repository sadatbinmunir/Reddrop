import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';
import '../models/blood_request_model.dart';
import 'chat_detail_screen.dart';
import 'chat_list_screen.dart';
import 'code_red_screen.dart';
import 'recovery_care_screen.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  bool _onlyCompatible = false;
  bool _onlyReadyNow = false;
  bool _showExpired = false;
  bool _onlyMine = false;

  void _showBackupDonorScanSheet(
    BuildContext context,
    AppState appState,
    BloodRequestModel req,
  ) {
    final bn = appState.isBangla;
    double scanRadiusKm = 10.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final matches = appState.scanBackupDonorsForRequest(
            req,
            maxRadiusKm: scanRadiusKm,
          );

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.radar, color: AppTheme.primaryRed, size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tr(
                              bn,
                              'Backup Donor Scan (${req.bloodGroup})',
                              'অতিরিক্ত রক্তদাতা খুঁজুন (${req.bloodGroup})',
                            ),
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            AppStrings.tr(
                              bn,
                              'Prioritizing eligible & recently screened donors within ${scanRadiusKm.toInt()} km',
                              '${scanRadiusKm.toInt()} কি.মি. এর মধ্যে প্রস্তুত ও যাচাইকৃত ডোনার',
                            ),
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [10.0, 25.0, 50.0].map((r) {
                    final sel = scanRadiusKm == r;
                    return ChoiceChip(
                      label: Text('${r.toInt()} km'),
                      selected: sel,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : AppTheme.charcoal,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setModalState(() => scanRadiusKm = r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (matches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        AppStrings.tr(
                          bn,
                          'No additional compatible donors found within ${scanRadiusKm.toInt()} km. Try expanding to 50 km or broadcasting Code Red.',
                          '${scanRadiusKm.toInt()} কি.মি. এর মধ্যে নতুন উপযোগী ডোনার পাওয়া যায়নি। ৫০ কি.মি. বা Code Red চেষ্টা করুন।',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: matches.length,
                      itemBuilder: (_, idx) {
                        final m = matches[idx];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primaryLightRed,
                            child: Text(
                              m.donor.bloodGroup,
                              style: const TextStyle(
                                color: AppTheme.primaryRed,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.donor.publicDisplayName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ),
                              if (m.isRecentlyScreened) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.verified, size: 15, color: Colors.teal),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            '${m.distanceKm.toStringAsFixed(1)} km • ${m.isEligibleNow ? AppStrings.tr(bn, "Ready now", "প্রস্তুত") : AppStrings.tr(bn, "Cooldown", "বিরতিতে")}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            ),
                            onPressed: () {
                              final thread = appState.openOrCreateChatThread(
                                peerId: m.donor.id,
                                peerName: m.donor.publicDisplayName,
                                peerBloodGroup: m.donor.bloodGroup,
                                peerRoleLabel: 'Backup Donor (${m.donor.bloodGroup})',
                                peerPhone: m.donor.phone,
                                requestId: req.id,
                              );
                              Navigator.of(ctx).pop();
                              Navigator.of(this.context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatDetailScreen(threadId: thread.id),
                                ),
                              );
                            },
                            child: Text(AppStrings.tr(bn, 'Contact', 'যোগাযোগ'), style: const TextStyle(fontSize: 11)),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _callPhone(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final Uri url = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showNewRequestDialog(BuildContext context) {
    final patientController = TextEditingController();
    final hospitalController = TextEditingController();
    final phoneController = TextEditingController();
    final noteController = TextEditingController();
    String selectedBg = 'A+';
    int units = 2;
    RequestUrgency urgency = RequestUrgency.immediate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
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
                    const Text(
                      'Post Blood Request',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.charcoal,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: patientController,
                      decoration: const InputDecoration(
                        labelText: 'Patient Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hospitalController,
                      decoration: const InputDecoration(
                        labelText: 'Hospital / Clinic',
                        prefixIcon: Icon(Icons.local_hospital_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Blood Group Needed:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: BloodCompatibility.bloodGroups.map((bg) {
                        final isSel = selectedBg == bg;
                        return ChoiceChip(
                          label: Text(bg),
                          selected: isSel,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: isSel ? Colors.white : AppTheme.charcoal,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (val) => setModalState(() => selectedBg = bg),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Condition / Reason (Optional)',
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          if (patientController.text.isEmpty || hospitalController.text.isEmpty) {
                            return;
                          }
                          final appState = Provider.of<AppState>(context, listen: false);
                          appState.createBloodRequest(
                            patientName: patientController.text.trim(),
                            bloodGroup: selectedBg,
                            unitsNeeded: units,
                            hospitalName: hospitalController.text.trim(),
                            note: noteController.text.trim(),
                            contactPhone: phoneController.text.trim(),
                            urgency: urgency,
                          );
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Post Request'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;
    final userBlood = appState.currentUser.bloodGroup;
    final canDonateByCooldown = appState.currentUser.isEligibleToDonate;
    final expiredCount = appState.expiredNearbyRequests.length;
    final myCount = appState.myPostedRequests.length;
    final baseList = _onlyMine
        ? appState.myPostedRequests
        : (_showExpired ? appState.expiredNearbyRequests : appState.nearbyRequests);
    final requests = baseList.where((req) {
      if (_onlyCompatible && !BloodCompatibility.isCompatible(userBlood, req.bloodGroup)) {
        return false;
      }
      if (_onlyReadyNow) {
        if (!canDonateByCooldown ||
            !BloodCompatibility.isCompatible(userBlood, req.bloodGroup) ||
            req.isFullyFulfilled) {
          return false;
        }
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'Emergency Blood Requests', 'জরুরি রক্তের অনুরোধ')),
        actions: [
          IconButton(
            tooltip: 'Messages & Chat',
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChatListScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Emergency CODE RED',
            icon: const Icon(Icons.warning, color: AppTheme.codeRedEmergency),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CodeRedScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          AppStrings.tr(bn, 'New Request', 'নতুন অনুরোধ'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: () => _showNewRequestDialog(context),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Theme.of(context).cardTheme.color,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: Text(AppStrings.tr(bn, 'All Requests', 'সব অনুরোধ')),
                    selected: !_onlyCompatible && !_onlyReadyNow && !_showExpired && !_onlyMine,
                    selectedColor: AppTheme.primaryLightRed,
                    checkmarkColor: AppTheme.primaryRed,
                    onSelected: (_) => setState(() {
                      _onlyCompatible = false;
                      _onlyReadyNow = false;
                      _showExpired = false;
                      _onlyMine = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(AppStrings.tr(bn, 'Compatible ($userBlood)', 'উপযোগী ($userBlood)')),
                    selected: _onlyCompatible && !_onlyReadyNow && !_showExpired && !_onlyMine,
                    selectedColor: AppTheme.primaryLightRed,
                    checkmarkColor: AppTheme.primaryRed,
                    onSelected: (val) => setState(() {
                      _onlyCompatible = val;
                      if (val) {
                        _onlyReadyNow = false;
                        _showExpired = false;
                        _onlyMine = false;
                      }
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(AppStrings.tr(bn, 'Ready & Eligible Now', 'এখনই রক্তদানে প্রস্তুত')),
                    selected: _onlyReadyNow && !_showExpired && !_onlyMine,
                    selectedColor: Colors.green.shade50,
                    checkmarkColor: Colors.green.shade700,
                    onSelected: (val) => setState(() {
                      _onlyReadyNow = val;
                      if (val) {
                        _onlyCompatible = false;
                        _showExpired = false;
                        _onlyMine = false;
                      }
                    }),
                  ),
                  if (myCount > 0 || _onlyMine) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(
                        AppStrings.tr(bn, 'My Requests ($myCount)', 'আমার অনুরোধ ($myCount)'),
                      ),
                      selected: _onlyMine,
                      selectedColor: Colors.blue.shade50,
                      checkmarkColor: Colors.blue.shade700,
                      onSelected: (val) => setState(() {
                        _onlyMine = val;
                        if (val) {
                          _onlyCompatible = false;
                          _onlyReadyNow = false;
                          _showExpired = false;
                        }
                      }),
                    ),
                  ],
                  if (expiredCount > 0 || _showExpired) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(
                        AppStrings.tr(bn, 'Expired ($expiredCount)', 'মেয়াদোত্তীর্ণ ($expiredCount)'),
                      ),
                      selected: _showExpired,
                      selectedColor: Colors.grey.shade200,
                      onSelected: (val) => setState(() {
                        _showExpired = val;
                        if (val) {
                          _onlyCompatible = false;
                          _onlyReadyNow = false;
                          _onlyMine = false;
                        }
                      }),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (appState.pendingCheckupRequests.isNotEmpty)
            Builder(
              builder: (context) {
                final checkReq = appState.pendingCheckupRequests.first;
                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.tr(
                          bn,
                          'Did ${checkReq.patientName} receive ${checkReq.bloodGroup} blood?',
                          '${checkReq.patientName} কি ${checkReq.bloodGroup} রক্ত পেয়েছেন?',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                            onPressed: () => appState.markRequestAsFulfilled(checkReq.id),
                            child: Text(
                              AppStrings.tr(bn, 'Yes, Received', 'হ্যাঁ, পেয়েছি'),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () => _showBackupDonorScanSheet(context, appState, checkReq),
                            child: Text(
                              AppStrings.tr(bn, 'Need More Donors', 'আরও ডোনার খুঁজুন'),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => appState.snoozeRequestCheckup(checkReq.id),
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
          Expanded(
            child: requests.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 14),
                          Text(
                            _onlyReadyNow && !canDonateByCooldown
                                ? 'You are in a ${appState.currentUser.daysUntilEligible}-day recovery cooldown before your next donation.'
                                : (_onlyCompatible || _onlyReadyNow)
                                    ? 'No open requests matching your blood group ($userBlood) right now.'
                                    : 'No requests within ${appState.searchRadiusKm.toStringAsFixed(0)} km',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 80),
                    itemCount: requests.length,
              itemBuilder: (context, index) {
                final req = requests[index];
                final dist = appState.calculateDistance(
                  appState.currentLat,
                  appState.currentLng,
                  req.latitude,
                  req.longitude,
                );

                final isCompatible = BloodCompatibility.isCompatible(userBlood, req.bloodGroup);
                final isFulfilled = req.isFullyFulfilled;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: req.isCodeRed
                          ? AppTheme.codeRedEmergency
                          : (isFulfilled
                              ? Colors.green.shade400
                              : (isCompatible ? Colors.red.shade300 : Colors.grey.shade200)),
                      width: req.isCodeRed ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: req.isCodeRed
                            ? AppTheme.codeRedEmergency.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top row: Blood Group pill + Urgent/Code Red badge + Distance
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isFulfilled
                                    ? Colors.green.shade700
                                    : (req.isCodeRed
                                        ? AppTheme.codeRedEmergency
                                        : AppTheme.primaryRed),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                req.bloodGroup,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (req.isCodeRed)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLightRed,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.warning, size: 14, color: AppTheme.codeRedEmergency),
                                    SizedBox(width: 4),
                                    Text(
                                      'CODE RED',
                                      style: TextStyle(
                                        color: AppTheme.codeRedEmergency,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (isFulfilled)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, size: 14, color: Colors.green.shade700),
                                    const SizedBox(width: 4),
                                    Text(
                                      'FULFILLED',
                                      style: TextStyle(
                                        color: Colors.green.shade800,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const Spacer(),
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: req.isExpired ? Colors.grey.shade200 : Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                req.expiryLabel(isBangla: bn),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: req.isExpired ? Colors.grey.shade700 : Colors.amber.shade900,
                                ),
                              ),
                            ),
                            Text(
                              '${dist.toStringAsFixed(1)} km away',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (req.isExpired) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                appState.renewBloodRequest(req.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppStrings.tr(
                                        bn,
                                        'Request renewed for 24 more hours.',
                                        'অনুরোধটি আরও ২৪ ঘণ্টার জন্য বাড়ানো হয়েছে।',
                                      ),
                                    ),
                                    backgroundColor: AppTheme.charcoal,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.refresh, size: 15),
                              label: Text(
                                AppStrings.tr(bn, 'Renew +24h', '২৪ ঘণ্টা বাড়ান'),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Patient & Hospital Info
                        Text(
                          'Patient: ${req.patientName}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.charcoal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.local_hospital, size: 16, color: Colors.grey),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                req.hospitalName,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                              ),
                            ),
                          ],
                        ),

                        if (req.note.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            '"${req.note}"',
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // FULFILLMENT PROGRESS TRACKER
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Pledged: ${req.unitsFulfilled} of ${req.unitsNeeded} Units',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isFulfilled ? Colors.green.shade800 : AppTheme.charcoal,
                                    ),
                                  ),
                                  Text(
                                    '${(req.fulfillmentProgress * 100).toInt()}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: isFulfilled ? Colors.green.shade800 : AppTheme.primaryRed,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: req.fulfillmentProgress,
                                  minHeight: 6,
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isFulfilled ? Colors.green : AppTheme.primaryRed,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // LIVE BLOOD DISPATCH & ETA TRANSIT TRACKER (Feature 5)
                        if (req.unitsFulfilled > 0) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          req.transitStage == TransitStage.delivered
                                              ? Icons.check_circle
                                              : (req.transitStage == TransitStage.inTransit
                                                  ? Icons.local_shipping
                                                  : Icons.sync),
                                          size: 16,
                                          color: Colors.blue.shade800,
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          'Blood Dispatch & ETA Tracker:',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    InkWell(
                                      onTap: () => appState.advanceTransitStage(req.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade100,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'Next Stage (Demo)',
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  req.transitStageTitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // 4-Step Stepper
                                Row(
                                  children: [
                                    _buildTransitStep('Pledged', req.transitStepIndex >= 0),
                                    _buildTransitDivider(req.transitStepIndex >= 1),
                                    _buildTransitStep('Testing', req.transitStepIndex >= 1),
                                    _buildTransitDivider(req.transitStepIndex >= 2),
                                    _buildTransitStep('In Transit', req.transitStepIndex >= 2),
                                    _buildTransitDivider(req.transitStepIndex >= 3),
                                    _buildTransitStep('Delivered', req.transitStepIndex >= 3),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        // Action Buttons: Directions, Call, and Pledge Unit
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Get Directions',
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.grey.shade100,
                              ),
                              icon: const Icon(Icons.directions, color: AppTheme.charcoal),
                              onPressed: () {
                                appState.openTurnByTurnDirections(req.latitude, req.longitude);
                              },
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'In-App Chat',
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.blue.shade50,
                              ),
                              icon: Icon(Icons.chat_bubble_outline, color: Colors.blue.shade800),
                              onPressed: () {
                                final thread = appState.openOrCreateChatThread(
                                  peerId: req.id,
                                  peerName: req.requesterName,
                                  peerBloodGroup: req.bloodGroup,
                                  peerRoleLabel: '${req.isCodeRed ? "Code Red" : "Request"} • ${req.hospitalName}',
                                  peerPhone: req.phone,
                                  requestId: req.id,
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatDetailScreen(threadId: thread.id),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _callPhone(req.phone),
                                icon: const Icon(Icons.phone, size: 16),
                                label: const Text('Call', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!isFulfilled)
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: req.isCodeRed
                                        ? AppTheme.codeRedEmergency
                                        : AppTheme.primaryRed,
                                  ),
                                  onPressed: () {
                                    final success = appState.pledgeDonation(req.id);
                                    if (success) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Thank you! You pledged 1 unit for ${req.patientName}!'),
                                          backgroundColor: Colors.green.shade800,
                                          action: SnackBarAction(
                                            label: 'Care Guide',
                                            textColor: Colors.white,
                                            onPressed: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(builder: (_) => const RecoveryCareScreen()),
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.volunteer_activism, size: 16),
                                  label: const Text('Pledge 1 Unit', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                          ],
                        ),
                        if (!isFulfilled && !req.isExpired) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _showBackupDonorScanSheet(context, appState, req),
                              icon: const Icon(Icons.radar, size: 16),
                              label: Text(
                                AppStrings.tr(
                                  bn,
                                  'Scan More Ready Donors',
                                  'আরও প্রস্তুত রক্তদাতা খুঁজুন',
                                ),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                        if (req.requesterId == appState.currentUser.id) ...[
                          const SizedBox(height: 10),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (!isFulfilled) ...[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.green.shade800,
                                      side: BorderSide(color: Colors.green.shade400),
                                    ),
                                    onPressed: () {
                                      appState.markRequestAsFulfilled(req.id);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            AppStrings.tr(
                                              bn,
                                              'Request marked as fulfilled.',
                                              'অনুরোধটি সম্পন্ন হিসেবে চিহ্নিত হয়েছে।',
                                            ),
                                          ),
                                          backgroundColor: Colors.green.shade800,
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: Text(
                                      AppStrings.tr(bn, 'Mark Fulfilled', 'সম্পন্ন হয়েছে'),
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primaryRed,
                                    side: const BorderSide(color: AppTheme.primaryRed),
                                  ),
                                  onPressed: () async {
                                    await appState.cancelBloodRequest(req.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          AppStrings.tr(
                                            bn,
                                            'Request cancelled and removed.',
                                            'অনুরোধটি বাতিল ও অপসারণ করা হয়েছে।',
                                          ),
                                        ),
                                        backgroundColor: AppTheme.charcoal,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: Text(
                                    AppStrings.tr(bn, 'Cancel Request', 'বাতিল করুন'),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransitStep(String label, bool isReached) {
    return Column(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: isReached ? Colors.blue.shade700 : Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
          child: isReached
              ? const Icon(Icons.check, size: 11, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: isReached ? FontWeight.bold : FontWeight.normal,
            color: isReached ? Colors.blue.shade900 : Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildTransitDivider(bool isReached) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 12),
        color: isReached ? Colors.blue.shade700 : Colors.grey.shade300,
      ),
    );
  }
}
