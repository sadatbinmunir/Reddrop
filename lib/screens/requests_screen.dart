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
    final allNearby = appState.nearbyRequests;
    final requests = allNearby.where((req) {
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
                    selected: !_onlyCompatible && !_onlyReadyNow,
                    selectedColor: AppTheme.primaryLightRed,
                    checkmarkColor: AppTheme.primaryRed,
                    onSelected: (_) => setState(() {
                      _onlyCompatible = false;
                      _onlyReadyNow = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(AppStrings.tr(bn, 'Compatible ($userBlood)', 'উপযোগী ($userBlood)')),
                    selected: _onlyCompatible && !_onlyReadyNow,
                    selectedColor: AppTheme.primaryLightRed,
                    checkmarkColor: AppTheme.primaryRed,
                    onSelected: (val) => setState(() {
                      _onlyCompatible = val;
                      if (val) _onlyReadyNow = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(AppStrings.tr(bn, 'Ready & Eligible Now', 'এখনই রক্তদানে প্রস্তুত')),
                    selected: _onlyReadyNow,
                    selectedColor: Colors.green.shade50,
                    checkmarkColor: Colors.green.shade700,
                    onSelected: (val) => setState(() {
                      _onlyReadyNow = val;
                      if (val) _onlyCompatible = false;
                    }),
                  ),
                ],
              ),
            ),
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
