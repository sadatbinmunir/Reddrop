import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';

class QrDonorScannerScreen extends StatefulWidget {
  const QrDonorScannerScreen({super.key});

  @override
  State<QrDonorScannerScreen> createState() => _QrDonorScannerScreenState();
}

class _QrDonorScannerScreenState extends State<QrDonorScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _isHandlingScan = false;
  bool _torchEnabled = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _handleQrPayload(String rawValue) {
    if (_isHandlingScan) return;
    _isHandlingScan = true;
    final appState = Provider.of<AppState>(context, listen: false);
    final result = appState.parseAndVerifyDonorQr(rawValue);

    if (!result.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Unrecognized QR code.'),
          backgroundColor: AppTheme.primaryRed,
        ),
      );
      _isHandlingScan = false;
      return;
    }

    _showVerifiedDonorSheet(result);
  }

  void _showManualEntryDialog() {
    final payloadController = TextEditingController();
    final nameController = TextEditingController();
    String selectedBg = 'O+';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: const Row(
              children: [
                Icon(Icons.qr_code_2, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Text('Manual Donor Check-In', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Paste a RedDrop Donor Pass JSON payload or enter Donor ID / Name manually.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: payloadController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Donor ID or QR Payload',
                      hintText: 'e.g. RD-GUEST or {"app":"RedDrop",...}',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Donor Name (if manual ID)',
                      hintText: 'Walk-in Donor',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Blood Group', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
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
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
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
                  final raw = payloadController.text.trim();
                  Navigator.of(ctx).pop();
                  if (raw.startsWith('{')) {
                    _handleQrPayload(raw);
                  } else {
                    final manualId = raw.isNotEmpty
                        ? raw.toUpperCase()
                        : 'RD-WALKIN';
                    final manualName = nameController.text.trim().isNotEmpty
                        ? nameController.text.trim()
                        : 'Walk-in Donor';
                    _showVerifiedDonorSheet(
                      QrDonorScanResult.manual(
                        donorId: manualId,
                        name: manualName,
                        bloodGroup: selectedBg,
                      ),
                    );
                  }
                },
                child: const Text('Verify Donor'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showVerifiedDonorSheet(QrDonorScanResult donor) {
    DonationType selectedType = DonationType.wholeBlood;
    final hbController = TextEditingController();
    final bpController = TextEditingController();
    final pulseController = TextEditingController();
    final notesController = TextEditingController();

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
            final isCleared = donor.isEligible && donor.healthCleared;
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
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLightRed,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              donor.bloodGroup,
                              style: const TextStyle(
                                color: AppTheme.primaryRed,
                                fontWeight: FontWeight.w900,
                                fontSize: 19,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                donor.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Donor ID: ${donor.donorId}',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isCleared ? Colors.green.shade50 : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isCleared ? Colors.green.shade300 : Colors.amber.shade300,
                            ),
                          ),
                          child: Text(
                            isCleared ? 'CLEARED ✓' : 'REVIEW VITALS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: isCleared ? Colors.green.shade800 : Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (donor.readinessHeadline != null || donor.wearableSummary != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.teal.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (donor.readinessHeadline != null)
                              Text(
                                'Pass Status: ${donor.readinessHeadline}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal.shade900,
                                ),
                              ),
                            if (donor.wearableSummary != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Wearable Data: ${donor.wearableSummary}',
                                style: TextStyle(fontSize: 11, color: Colors.teal.shade800),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Donation Component Type',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: DonationType.values.map((t) {
                        final isSel = selectedType == t;
                        return ChoiceChip(
                          label: Text('${t.label} (${t.cooldownDays}d)'),
                          selected: isSel,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: isSel ? Colors.white : AppTheme.charcoal,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setModalState(() => selectedType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Clinic Mini-Physical Vitals (Optional)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hbController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Hb (g/dL)',
                              hintText: '14.2',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: bpController,
                            decoration: InputDecoration(
                              labelText: 'BP (mmHg)',
                              hintText: '120/80',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: pulseController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Pulse',
                              hintText: '72',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: 'Clinic Screening Notes',
                        hintText: 'Verified Donor Pass at reception',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                        onPressed: () async {
                          final appState = Provider.of<AppState>(context, listen: false);
                          await appState.completeQrVerifiedDonation(
                            donor: donor,
                            donationType: selectedType,
                            hemoglobinGdL: double.tryParse(hbController.text.trim()),
                            bloodPressure: bpController.text.trim().isNotEmpty
                                ? bpController.text.trim()
                                : null,
                            pulseBpm: int.tryParse(pulseController.text.trim()),
                            screeningNotes: notesController.text.trim().isNotEmpty
                                ? notesController.text.trim()
                                : null,
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          Navigator.of(this.context).pop();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '✓ Verified ${donor.name} (${donor.bloodGroup}) & added 1 ${selectedType.label} unit to stock!',
                              ),
                              backgroundColor: Colors.green.shade800,
                            ),
                          );
                        },
                        icon: const Icon(Icons.verified),
                        label: const Text(
                          'Verify & Complete Donation (+1 Stock)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() => _isHandlingScan = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bn = Provider.of<AppState>(context).isBangla;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'Scan Donor Pass QR', 'ডোনার পাস QR স্ক্যান করুন')),
        actions: [
          IconButton(
            tooltip: 'Toggle Flashlight',
            icon: Icon(_torchEnabled ? Icons.flash_on : Icons.flash_off),
            onPressed: () {
              setState(() => _torchEnabled = !_torchEnabled);
              _scannerController.toggleTorch();
            },
          ),
          IconButton(
            tooltip: 'Manual Entry',
            icon: const Icon(Icons.keyboard_alt_outlined),
            onPressed: _showManualEntryDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (BarcodeCapture capture) {
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue;
                      if (raw != null && raw.trim().isNotEmpty) {
                        _handleQrPayload(raw);
                        break;
                      }
                    }
                  },
                ),
                Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.primaryRed, width: 3),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Theme.of(context).cardTheme.color,
            child: Column(
              children: [
                Text(
                  AppStrings.tr(
                    bn,
                    'Point camera at the donor’s RedDrop Pass QR code',
                    'ডোনারের RedDrop পাস QR কোডের দিকে ক্যামেরা ধরুন',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.tr(
                    bn,
                    'Instantly verifies Blood Group, 90-day recovery interval, and wearable readiness before check-in.',
                    'রক্তের গ্রুপ, বিরতির সময় এবং স্মার্টওয়াচ প্রস্তুতি তাৎক্ষণিক যাচাই করে।',
                  ),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _showManualEntryDialog,
                    icon: const Icon(Icons.edit_note),
                    label: Text(
                      AppStrings.tr(
                        bn,
                        'Enter Donor ID / Paste QR Manually',
                        'ডোনার আইডি / QR তথ্য হাতে লিখুন',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
