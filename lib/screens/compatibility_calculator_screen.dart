import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';

class CompatibilityCalculatorScreen extends StatefulWidget {
  final String initialBloodGroup;

  const CompatibilityCalculatorScreen({super.key, this.initialBloodGroup = 'O+'});

  @override
  State<CompatibilityCalculatorScreen> createState() => _CompatibilityCalculatorScreenState();
}

class _CompatibilityCalculatorScreenState extends State<CompatibilityCalculatorScreen> {
  late String _selectedGroup;

  final Map<String, double> _bloodDemographics = {
    'O+': 38.7,
    'A+': 31.8,
    'B+': 9.4,
    'O-': 6.6,
    'A-': 6.3,
    'AB+': 3.4,
    'B-': 1.5,
    'AB-': 0.6,
  };

  @override
  void initState() {
    super.initState();
    _selectedGroup = widget.initialBloodGroup;
  }

  @override
  Widget build(BuildContext context) {
    final bn = Provider.of<AppState>(context).isBangla;
    final canReceiveFrom = BloodCompatibility.getCompatibleDonors(_selectedGroup);
    final canDonateTo = BloodCompatibility.getCompatibleRecipients(_selectedGroup);
    final isUniversalDonor = BloodCompatibility.isUniversalDonor(_selectedGroup);
    final isUniversalRecipient = BloodCompatibility.isUniversalRecipient(_selectedGroup);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppStrings.tr(bn, 'Blood Intelligence Hub', 'রক্তের সামঞ্জস্য তথ্য কেন্দ্র')),
          bottom: TabBar(
            indicatorColor: AppTheme.primaryRed,
            labelColor: AppTheme.primaryRed,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(
                icon: const Icon(Icons.compare_arrows),
                text: AppStrings.tr(bn, 'Compatibility Matrix', 'সামঞ্জস্য ম্যাট্রিক্স'),
              ),
              Tab(
                icon: const Icon(Icons.pie_chart_outline),
                text: AppStrings.tr(bn, 'Population Rarity', 'গ্রুপের হার'),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: COMPATIBILITY MATRIX
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      bn,
                      'Select a blood group to see clinical transfusion compatibility:',
                      'রক্ত গ্রহণের সামঞ্জস্য জানতে একটি রক্তের গ্রুপ নির্বাচন করুন:',
                    ),
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),

                  // Blood Group Selector Chips
                  Center(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BloodCompatibility.bloodGroups.map((bg) {
                        final isSelected = _selectedGroup == bg;
                        return ChoiceChip(
                          label: Text(bg),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.charcoal,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                          backgroundColor: Theme.of(context).cardTheme.color ?? Colors.grey.shade100,
                          side: BorderSide(
                            color: isSelected ? AppTheme.primaryRed : Colors.grey.shade300,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onSelected: (val) {
                            setState(() => _selectedGroup = bg);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Main Blood Card Highlight
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryRed.withValues(alpha: 0.08),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLightRed,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.primaryRed, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              _selectedGroup,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryRed,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Blood Group $_selectedGroup',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (isUniversalDonor)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    '⭐ Universal Red Cell Donor',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFE65100),
                                    ),
                                  ),
                                )
                              else if (isUniversalRecipient)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    '⭐ Universal Red Cell Recipient',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0D47A1),
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  'Rh-${_selectedGroup.contains('+') ? 'Positive' : 'Negative'} Blood Type',
                                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // TWO COMPATIBILITY PANELS: Receive & Donate
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Panel 1: Can Receive From
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.call_received, size: 18, color: Colors.green),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      AppStrings.tr(bn, 'Can Receive From', 'রক্ত নিতে পারবেন'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: canReceiveFrom.map((bg) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.green.shade300),
                                    ),
                                    child: Text(
                                      bg,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.green.shade900,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Panel 2: Can Donate To
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.call_made, size: 18, color: AppTheme.primaryRed),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      AppStrings.tr(bn, 'Can Donate To', 'রক্ত দিতে পারবেন'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppTheme.primaryRed,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: canDonateTo.map((bg) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryLightRed,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.red.shade300),
                                    ),
                                    child: Text(
                                      bg,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppTheme.primaryRed,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Clinical Rules Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Transfusion Principles:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        SizedBox(height: 10),
                        Text('• Antigens & Antibodies: Blood type A has A antigens on red cells and produce B antibodies.'),
                        SizedBox(height: 6),
                        Text('• Rh Factor (+/-): Rh-negative individuals should receive Rh-negative blood to prevent developing anti-D antibodies.'),
                        SizedBox(height: 6),
                        Text('• O- Negative: Has neither A, B, nor Rh antigens, making it safe for immediate emergency trauma resuscitation.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),

            // TAB 2: POPULATION RARITY & DEMOGRAPHICS (Feature 4)
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rarity Header Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withValues(alpha: 0.25),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.analytics, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Global Blood Demographics',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Your blood group ($_selectedGroup) represents ${_bloodDemographics[_selectedGroup]}% of the global population.',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  const Text(
                    'Population Distribution & Rarity Index:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 14),

                  // List of Rarity Bars
                  ..._bloodDemographics.entries.map((entry) {
                    final bg = entry.key;
                    final pct = entry.value;
                    final isSelected = _selectedGroup == bg;

                    String rarityLabel;
                    Color rarityColor;
                    if (pct >= 30.0) {
                      rarityLabel = 'Very Common';
                      rarityColor = Colors.blue;
                    } else if (pct >= 8.0) {
                      rarityLabel = 'Common';
                      rarityColor = Colors.teal;
                    } else if (pct >= 5.0) {
                      rarityLabel = 'In High Demand';
                      rarityColor = Colors.orange;
                    } else if (pct >= 1.0) {
                      rarityLabel = 'Rare';
                      rarityColor = Colors.deepOrange;
                    } else {
                      rarityLabel = 'Extremely Rare (<1%)';
                      rarityColor = Colors.purple;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppTheme.primaryRed : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: isSelected ? AppTheme.primaryRed : AppTheme.primaryLightRed,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    bg,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: isSelected ? Colors.white : AppTheme.primaryRed,
                                      fontSize: 15,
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
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          rarityLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: rarityColor,
                                          ),
                                        ),
                                        Text(
                                          '$pct%',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: pct / 45.0, // scale relative to 45%
                                        minHeight: 7,
                                        backgroundColor: Colors.grey.shade200,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          isSelected ? AppTheme.primaryRed : rarityColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 24),

                  // Insight Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Why Rarity Matters in Emergency Care:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Patients with rare blood groups like AB- or B- cannot safely receive common blood types like A+ or B+. RedDrop’s community network allows regional hospitals to reach rare donors immediately without waiting days for national blood bank transfers.',
                          style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
