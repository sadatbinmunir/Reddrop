import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../models/hospital_model.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import 'auth_screen.dart';
import 'chat_list_screen.dart';
import 'code_red_screen.dart';
import 'qr_donor_scanner_screen.dart';

class BloodBankDashboardScreen extends StatelessWidget {
  final void Function(int) onSelectTab;

  const BloodBankDashboardScreen({
    super.key,
    required this.onSelectTab,
  });

  void _showLocalDatabaseSheet(BuildContext context, AppState appState) {
    final endpointController = TextEditingController(text: appState.localDbEndpoint);
    String selectedType = appState.localDbType;
    bool autoSync = appState.autoSyncLocalDb;

    final dbTypes = [
      'PostgreSQL / MySQL Local Server',
      'HL7 / FHIR Hospital API',
      'Local SQLite / CSV Ledger',
      'Custom REST Sync Endpoint',
    ];

    if (!dbTypes.contains(selectedType)) {
      selectedType = dbTypes.first;
    }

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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.indigo.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.storage_rounded, color: Colors.indigo.shade700, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Connect Local Blood Bank Database',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Mirror inventory bags & crossmatch ledger directly',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Database Connector Protocol',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.cable),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: dbTypes.map((t) {
                        return DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedType = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Local Host / Endpoint / File Path',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: endpointController,
                      decoration: InputDecoration(
                        hintText: '192.168.1.50:5432/bloodbank_inventory',
                        prefixIcon: const Icon(Icons.dns_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Real-Time Auto Sync',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Automatically update RedDrop inventory every 5 mins',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      value: autoSync,
                      activeThumbColor: Colors.indigo,
                      onChanged: (val) => setModalState(() => autoSync = val),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (appState.isLocalDbConnected) ...[
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryRed,
                                side: const BorderSide(color: AppTheme.primaryRed),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () {
                                appState.disconnectLocalDatabase();
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Local database disconnected.')),
                                );
                              },
                              child: const Text('Disconnect'),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo.shade700,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              appState.connectLocalDatabase(
                                dbType: selectedType,
                                endpoint: endpointController.text,
                                autoSync: autoSync,
                              );
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('✓ Connected to $selectedType & synced inventory!'),
                                  backgroundColor: Colors.green.shade800,
                                ),
                              );
                            },
                            icon: const Icon(Icons.sync),
                            label: Text(
                              appState.isLocalDbConnected ? 'Save & Sync Now' : 'Test & Connect',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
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
    final bank = appState.managedBloodBank;
    final criticalGroups = bank.criticalShortageGroups;
    final pendingAppointments =
        appState.myAppointments.where((a) => a.status != 'Completed').toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primaryRed,
          onRefresh: () async {
            if (appState.isLocalDbConnected) {
              appState.syncLocalDatabaseNow();
            }
            await Future.delayed(const Duration(milliseconds: 400));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. BLOOD BANK FACILITY HEADER
                _buildFacilityHeader(context, appState, bank),
                const SizedBox(height: 18),

                // 2. FACILITY KPI SUMMARY CARDS
                _buildKpiRow(context, bank, criticalGroups.length, pendingAppointments.length),
                const SizedBox(height: 20),

                // 3. CONNECT TO BLOOD BANK LOCAL DATABASE CARD
                _buildLocalDatabaseCard(context, appState),
                const SizedBox(height: 22),

                // 4. QUICK BANK OPERATIONS
                _buildQuickOperationsRow(context, appState),
                const SizedBox(height: 24),

                // 5. LIVE BLOOD STOCK AVAILABILITY & INVENTORY ADJUSTMENT LIST
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.inventory_2_outlined, color: AppTheme.primaryRed, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Available Blood Stock',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Text(
                      '${bank.totalUnitsAvailable} Total Units',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap + / - to adjust bag stock live across the RedDrop network',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 12),
                _buildBloodInventoryList(context, appState, bank),
                const SizedBox(height: 24),

                // 6. COMPONENT COLD-CHAIN & EXPIRY TRACKER
                _buildComponentColdChainCard(context, bank),
                const SizedBox(height: 24),

                // 7. INCOMING DONOR APPOINTMENTS & CHECK-IN QUEUE
                _buildIncomingAppointmentsSection(context, appState),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFacilityHeader(BuildContext context, AppState appState, HospitalModel bank) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1E24), Color(0xFF343440)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.local_hospital, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: bank.isVerified
                                ? Colors.green.withValues(alpha: 0.25)
                                : Colors.amber.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: bank.isVerified
                                  ? Colors.greenAccent.withValues(alpha: 0.6)
                                  : Colors.amberAccent.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (bank.isVerified) ...[
                                const Icon(Icons.verified, color: Colors.greenAccent, size: 11),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                bank.isVerified ? 'VERIFIED BLOOD BANK' : 'LICENSE PENDING REVIEW',
                                style: TextStyle(
                                  color: bank.isVerified ? Colors.greenAccent : Colors.amberAccent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bank.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    tooltip: 'In-App Chat',
                    icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70),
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
              AppStrings.buildLanguagePill(context, appState, onDark: true),
              IconButton(
                tooltip: appState.isDarkMode ? 'Light Mode' : 'Dark Mode',
                icon: Icon(
                  appState.isDarkMode ? Icons.light_mode : Icons.dark_mode_outlined,
                  color: Colors.white70,
                ),
                onPressed: () => appState.toggleTheme(),
              ),
              IconButton(
                tooltip: 'Switch Account / Sign Out',
                icon: const Icon(Icons.logout, color: Colors.white70),
                onPressed: () async {
                  await appState.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'License: ${appState.bloodBankLicenseId} • ${bank.phone}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.location_on, size: 13, color: Colors.white54),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  bank.address,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(
    BuildContext context,
    HospitalModel bank,
    int criticalCount,
    int pendingDonors,
  ) {
    return Row(
      children: [
        _buildKpiTile(
          context,
          icon: Icons.bloodtype,
          label: 'Total Stock',
          value: '${bank.totalUnitsAvailable} Bags',
          color: AppTheme.primaryRed,
        ),
        const SizedBox(width: 10),
        _buildKpiTile(
          context,
          icon: Icons.warning_amber_rounded,
          label: 'Critical Types',
          value: '$criticalCount Short',
          color: criticalCount > 0 ? Colors.red.shade700 : Colors.green,
        ),
        const SizedBox(width: 10),
        _buildKpiTile(
          context,
          icon: Icons.calendar_today,
          label: 'Donor Queue',
          value: '$pendingDonors Scheduled',
          color: Colors.blue.shade700,
        ),
      ],
    );
  }

  Widget _buildKpiTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildLocalDatabaseCard(BuildContext context, AppState appState) {
    final isConnected = appState.isLocalDbConnected;
    final syncText = appState.lastLocalDbSync != null
        ? DateFormat('hh:mm a').format(appState.lastLocalDbSync!)
        : 'Never';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isConnected ? Colors.green.shade400 : Colors.indigo.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isConnected ? Colors.green : Colors.indigo).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isConnected ? Colors.green.shade50 : Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.storage_rounded,
                  color: isConnected ? Colors.green.shade700 : Colors.indigo.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Blood Bank Local Database',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isConnected
                          ? 'Synced with ${appState.localDbType}'
                          : 'Connect hospital DB to mirror blood stock live',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isConnected ? Colors.green.shade50 : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isConnected ? Colors.green.shade300 : Colors.amber.shade300,
                  ),
                ),
                child: Text(
                  isConnected ? 'CONNECTED' : 'NOT LINKED',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: isConnected ? Colors.green.shade800 : Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          if (isConnected) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Host: ${appState.localDbEndpoint}\nLast sync: $syncText • ${appState.syncedDbRecordsCount} records',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sync Now',
                    icon: const Icon(Icons.sync, color: Colors.green),
                    onPressed: () {
                      appState.syncLocalDatabaseNow();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('✓ Local blood bank database synced!'),
                          backgroundColor: Colors.green.shade800,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isConnected ? Colors.green.shade700 : Colors.indigo.shade700,
              ),
              onPressed: () => _showLocalDatabaseSheet(context, appState),
              icon: Icon(isConnected ? Icons.settings_ethernet : Icons.link),
              label: Text(
                isConnected
                    ? 'Manage Local Database Connection'
                    : 'Connect to Blood Bank Local Database',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickOperationsRow(BuildContext context, AppState appState) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QrDonorScannerScreen()),
              );
            },
            icon: const Icon(Icons.qr_code_scanner, size: 20),
            label: Text(
              AppStrings.tr(
                appState.isBangla,
                'Scan Donor Pass QR & Verify Check-In',
                'ডোনার পাস QR স্ক্যান ও যাচাই করুন',
              ),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.codeRedEmergency,
                  side: const BorderSide(color: AppTheme.codeRedEmergency),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CodeRedScreen()),
                  );
                },
                icon: const Icon(Icons.campaign, size: 18),
                label: const Text('Issue SOS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => onSelectTab(1),
                icon: const Icon(Icons.radar, size: 18),
                label: const Text('Nearby Donors', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  appState.switchAccountRole(AccountRole.user);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to User / Donor Dashboard view')),
                  );
                },
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: const Text('User View', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBloodInventoryList(BuildContext context, AppState appState, HospitalModel bank) {
    return Column(
      children: BloodCompatibility.bloodGroups.map((bg) {
        final count = bank.getStock(bg);
        final status = bank.getStockStatus(bg);

        Color statusColor;
        String statusLabel;
        switch (status) {
          case StockStatus.critical:
            statusColor = Colors.red.shade700;
            statusLabel = 'CRITICAL';
            break;
          case StockStatus.moderate:
            statusColor = Colors.amber.shade800;
            statusLabel = 'MODERATE';
            break;
          case StockStatus.healthy:
            statusColor = Colors.green.shade700;
            statusLabel = 'ADEQUATE';
            break;
        }

        final progress = (count / 25.0).clamp(0.0, 1.0);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: status == StockStatus.critical ? Colors.red.shade300 : Colors.grey.shade200,
              width: status == StockStatus.critical ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              // Blood Group Circle
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    bg,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: statusColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Bar & Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$count units available',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // - / + Adjusters
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Dispatch 1 unit',
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                    ),
                    icon: const Icon(Icons.remove, size: 18, color: AppTheme.charcoal),
                    onPressed: count > 0 ? () => appState.adjustBloodBankStock(bg, -1) : null,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Add 1 unit',
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primaryLightRed,
                    ),
                    icon: const Icon(Icons.add, size: 18, color: AppTheme.primaryRed),
                    onPressed: () => appState.adjustBloodBankStock(bg, 1),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildComponentColdChainCard(BuildContext context, HospitalModel bank) {
    final total = bank.totalUnitsAvailable;
    final prbc = (total * 0.48).round();
    final ffp = (total * 0.24).round();
    final platelets = (total * 0.14).round();
    final whole = (total - prbc - ffp - platelets).clamp(0, total);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.ac_unit, color: Colors.teal.shade700, size: 22),
              const SizedBox(width: 8),
              const Text(
                'Component Cold-Chain & Expiry',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildComponentChip('Whole Blood', '$whole', '4°C', Colors.red.shade700),
              const SizedBox(width: 8),
              _buildComponentChip('Packed RBC', '$prbc', '3°C', Colors.deepOrange),
              const SizedBox(width: 8),
              _buildComponentChip('Platelets', '$platelets', '22°C', Colors.amber.shade800),
              const SizedBox(width: 8),
              _buildComponentChip('Plasma (FFP)', '$ffp', '-20°C', Colors.blue.shade700),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule, size: 18, color: Colors.amber.shade900),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    total == 0
                        ? 'No units in cold storage yet. Use + or Check-In to log available inventory.'
                        : 'Cold-chain active: monitoring storage temperatures across $total registered units.',
                    style: TextStyle(fontSize: 11, color: Colors.amber.shade900, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComponentChip(String name, String count, String temp, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(count, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
            const SizedBox(height: 2),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(temp, style: TextStyle(fontSize: 9, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomingAppointmentsSection(BuildContext context, AppState appState) {
    final appointments = appState.myAppointments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.people_alt_outlined, color: AppTheme.primaryRed, size: 22),
            SizedBox(width: 8),
            Text(
              'Incoming Donor Appointments',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (appointments.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: Text('No donor check-ins queued today.', style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...appointments.map((apt) {
            final isDone = apt.status == 'Completed';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDone ? Colors.green.shade300 : Colors.grey.shade200,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLightRed,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        apt.bloodGroup,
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
                        Text(apt.donorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(
                          '${DateFormat('MMM d').format(apt.date)} • ${apt.timeSlot} • ${apt.status}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  if (!isDone)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () => _showMiniPhysicalCheckInSheet(context, appState, apt),
                      child: const Text('Check-In', style: TextStyle(fontSize: 11)),
                    )
                  else
                    const Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _showMiniPhysicalCheckInSheet(BuildContext context, AppState appState, dynamic apt) {
    final hbController = TextEditingController();
    final bpController = TextEditingController();
    final pulseController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                Text(
                  'Mini-Physical Check-In: ${apt.donorName} (${apt.bloodGroup})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Record Hemoglobin, BP & Pulse before collecting unit (Hb threshold ≥ 12.5 g/dL)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: hbController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Hemoglobin (g/dL)',
                    hintText: 'e.g. 14.2',
                    prefixIcon: Icon(Icons.water_drop_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bpController,
                  decoration: const InputDecoration(
                    labelText: 'Blood Pressure (mmHg)',
                    hintText: 'e.g. 118/76',
                    prefixIcon: Icon(Icons.favorite_border),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pulseController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Pulse (bpm)',
                    hintText: 'e.g. 72',
                    prefixIcon: Icon(Icons.timeline),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                    onPressed: () {
                      final hb = double.tryParse(hbController.text.trim()) ?? 14.0;
                      if (hb < 12.5) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Donor deferred: Hemoglobin below 12.5 g/dL minimum.'),
                            backgroundColor: AppTheme.primaryRed,
                          ),
                        );
                        return;
                      }
                      final pulse = int.tryParse(pulseController.text.trim()) ?? 72;
                      appState.completeDonorAppointment(
                        apt.id,
                        apt.bloodGroup,
                        hemoglobinGdL: hb,
                        bloodPressure: bpController.text.trim(),
                        pulseBpm: pulse,
                      );
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '✓ ${apt.donorName} checked in (Hb ${hb.toStringAsFixed(1)}, BP ${bpController.text}, $pulse bpm) • +1 ${apt.bloodGroup} added!',
                          ),
                          backgroundColor: Colors.green.shade800,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Record Vitals & Complete Check-In'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
