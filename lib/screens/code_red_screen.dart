import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';

class CodeRedScreen extends StatefulWidget {
  const CodeRedScreen({super.key});

  @override
  State<CodeRedScreen> createState() => _CodeRedScreenState();
}

class _CodeRedScreenState extends State<CodeRedScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  final _patientNameController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedBloodGroup = 'O-';
  int _unitsNeeded = 2;
  bool _notifyFamilyContacts = true;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _patientNameController.dispose();
    _hospitalController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _broadcastCodeRed() {
    if (_patientNameController.text.trim().isEmpty ||
        _hospitalController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter patient and hospital name!'),
          backgroundColor: AppTheme.charcoal,
        ),
      );
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);
    appState.triggerCodeRed(
      patientName: _patientNameController.text.trim(),
      bloodGroup: _selectedBloodGroup,
      unitsNeeded: _unitsNeeded,
      hospitalName: _hospitalController.text.trim(),
      note: _notesController.text.trim(),
      contactPhone: _phoneController.text.trim(),
    );

    if (_notifyFamilyContacts) {
      appState.sendSosToFamilyContacts(
        patientName: _patientNameController.text.trim(),
        hospitalName: _hospitalController.text.trim(),
        bloodGroup: _selectedBloodGroup,
      );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLightRed,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emergency, color: AppTheme.codeRedEmergency, size: 40),
              ),
              const SizedBox(height: 18),
              const Text(
                'CODE RED BROADCASTED!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.codeRedEmergency,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'High-urgency alert sent to all $_selectedBloodGroup compatible donors and hospitals within your ${appState.searchRadiusKm.toStringAsFixed(0)} km radius.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.codeRedEmergency,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  child: const Text('View Active Alerts'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'Emergency Broadcast', 'জরুরি সতর্কতা প্রচার')),
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Code Red Pulsing Banner
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.codeRedEmergency,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.codeRedEmergency.withValues(alpha: 0.4),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'CODE RED SOS MODE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.tr(
                bn,
                'Instantly alert all donors and blood banks in your area',
                'আপনার এলাকার সকল রক্তদাতা ও ব্লাড ব্যাংকে তাৎক্ষণিক সতর্কবার্তা পাঠান',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),

            // Form Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.red.shade200, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.shade50,
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Blood Group Selection
                  Text(
                    AppStrings.tr(bn, 'Blood Group Needed *', 'প্রয়োজনীয় রক্তের গ্রুপ *'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BloodCompatibility.bloodGroups.map((bg) {
                      final isSelected = _selectedBloodGroup == bg;
                      return ChoiceChip(
                        label: Text(bg),
                        selected: isSelected,
                        selectedColor: AppTheme.codeRedEmergency,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.charcoal,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                        backgroundColor: Colors.grey.shade100,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (val) {
                          setState(() => _selectedBloodGroup = bg);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // Units Needed Counter
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Units Required *',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 18),
                              onPressed: () {
                                if (_unitsNeeded > 1) {
                                  setState(() => _unitsNeeded--);
                                }
                              },
                            ),
                            Text(
                              '$_unitsNeeded Bag${_unitsNeeded > 1 ? 's' : ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.charcoal,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add, size: 18),
                              onPressed: () {
                                if (_unitsNeeded < 10) {
                                  setState(() => _unitsNeeded++);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Patient Name
                  const Text(
                    'Patient Name *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _patientNameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. John Doe',
                      prefixIcon: Icon(Icons.person_outline, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Hospital Name
                  const Text(
                    'Hospital / Clinic Name & Room *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _hospitalController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. City General Hospital, ICU Room 3',
                      prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Contact Phone
                  const Text(
                    'Emergency Contact Phone',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: appState.currentUser.phone,
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Emergency Notes
                  const Text(
                    'Urgency Details / Notes',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Immediate surgery underway, urgent blood needed within 1 hour.',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Family Next-of-Kin SOS Alert
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Auto-SMS Next-of-Kin Family SOS',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      subtitle: Text(
                        'Instantly text your live GPS location & patient emergency to your saved family contacts (${appState.currentUser.emergencyContacts.length} saved)',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                      activeThumbColor: AppTheme.codeRedEmergency,
                      value: _notifyFamilyContacts,
                      onChanged: (val) => setState(() => _notifyFamilyContacts = val),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Live GPS indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.my_location, size: 16, color: AppTheme.primaryRed),
                const SizedBox(width: 6),
                Text(
                  'Your current GPS coordinates will be attached',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Big CODE RED Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.codeRedEmergency,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 6,
                  shadowColor: AppTheme.codeRedEmergency.withValues(alpha: 0.5),
                ),
                onPressed: _broadcastCodeRed,
                icon: const Icon(Icons.warning_rounded, color: Colors.white, size: 24),
                label: Text(
                  AppStrings.tr(bn, 'BROADCAST CODE RED NOW', 'এখনই CODE RED পাঠান'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
