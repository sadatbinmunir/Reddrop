import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';
import '../models/hospital_model.dart';
import '../widgets/appointment_booking_sheet.dart';

class HospitalsScreen extends StatefulWidget {
  const HospitalsScreen({super.key});

  @override
  State<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends State<HospitalsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _callPhone(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final Uri url = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;
    final hospitals = appState.nearbyHospitals.where((h) {
      if (_searchQuery.isEmpty) return true;
      return h.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          h.address.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'Blood Banks & Hospitals', 'ব্লাড ব্যাংক ও হাসপাতাল')),
      ),
      body: Column(
        children: [
          // Search & Filter header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: AppStrings.tr(bn, 'Search hospital or blood bank...', 'হাসপাতাল বা ব্লাড ব্যাংক খুঁজুন...'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                // Filter by Blood Group chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text(AppStrings.tr(bn, 'All Stock', 'সব স্টক')),
                        selected: appState.selectedFilterBloodGroup == null,
                        selectedColor: AppTheme.primaryLightRed,
                        checkmarkColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: appState.selectedFilterBloodGroup == null
                              ? AppTheme.primaryRed
                              : AppTheme.charcoal,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (val) => appState.setFilterBloodGroup(null),
                      ),
                      const SizedBox(width: 8),
                      ...BloodCompatibility.bloodGroups.map((bg) {
                        final isSelected = appState.selectedFilterBloodGroup == bg;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text('$bg In Stock'),
                            selected: isSelected,
                            selectedColor: AppTheme.primaryLightRed,
                            checkmarkColor: AppTheme.primaryRed,
                            labelStyle: TextStyle(
                              color: isSelected ? AppTheme.primaryRed : AppTheme.charcoal,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            onSelected: (val) {
                              appState.setFilterBloodGroup(isSelected ? null : bg);
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Legend for Reserve health
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendItem(Colors.red.shade700, 'Critical (<3)'),
                    const SizedBox(width: 14),
                    _buildLegendItem(Colors.amber.shade800, 'Moderate (3-6)'),
                    const SizedBox(width: 14),
                    _buildLegendItem(Colors.green.shade700, 'Adequate (>6)'),
                  ],
                ),
              ],
            ),
          ),

          // Facilities List
          Expanded(
            child: hospitals.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_hospital_outlined, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 14),
                        Text(
                          'No blood banks found with this criteria',
                          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try increasing your radius slider or clearing filter',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: hospitals.length,
                    itemBuilder: (context, index) {
                      final hosp = hospitals[index];
                      final dist = appState.calculateDistance(
                        appState.currentLat,
                        appState.currentLng,
                        hosp.latitude,
                        hosp.longitude,
                      );
                      final criticalGroups = hosp.criticalShortageGroups;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: hosp.isBloodBank
                                          ? AppTheme.primaryLightRed
                                          : Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      hosp.isBloodBank ? Icons.bloodtype : Icons.local_hospital,
                                      color: hosp.isBloodBank
                                          ? AppTheme.primaryRed
                                          : Colors.blue.shade700,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                hosp.name,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.charcoal,
                                                ),
                                              ),
                                            ),
                                            if (hosp.isVerified) ...[
                                              const SizedBox(width: 4),
                                              Icon(Icons.verified, size: 17, color: Colors.blue.shade700),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          hosp.address,
                                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${dist.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.charcoal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Critical shortage warning banner if needed
                              if (criticalGroups.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.red.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, size: 16, color: AppTheme.primaryRed),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Critical Shortage: ${criticalGroups.join(", ")} urgently needed!',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red.shade900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 14),

                              // Inventory Units Table / Chips with Reserve Meters
                              const Text(
                                'Live Blood Reserves (Units in Stock):',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.charcoal,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: BloodCompatibility.bloodGroups.map((bg) {
                                  final units = hosp.getStock(bg);
                                  final status = hosp.getStockStatus(bg);
                                  final isFiltered = appState.selectedFilterBloodGroup == bg;

                                  Color statusColor;
                                  Color statusBg;
                                  switch (status) {
                                    case StockStatus.critical:
                                      statusColor = Colors.red.shade700;
                                      statusBg = Colors.red.shade50;
                                      break;
                                    case StockStatus.moderate:
                                      statusColor = Colors.amber.shade900;
                                      statusBg = Colors.amber.shade50;
                                      break;
                                    case StockStatus.healthy:
                                      statusColor = Colors.green.shade800;
                                      statusBg = Colors.green.shade50;
                                      break;
                                  }

                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isFiltered ? AppTheme.primaryRed : statusBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isFiltered ? AppTheme.primaryRed : statusColor.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          bg,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                            color: isFiltered ? Colors.white : statusColor,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$units',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11,
                                            color: isFiltered ? Colors.white : AppTheme.charcoal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),

                              // Action Buttons: Call + GPS Directions + Book Slot
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _callPhone(hosp.phone),
                                      icon: const Icon(Icons.call, size: 15),
                                      label: const Text('Call', style: TextStyle(fontSize: 12)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        appState.openTurnByTurnDirections(hosp.latitude, hosp.longitude);
                                      },
                                      icon: const Icon(Icons.directions, size: 15),
                                      label: const Text('Directions', style: TextStyle(fontSize: 12)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryRed,
                                      ),
                                      onPressed: () {
                                        AppointmentBookingSheet.show(context, hosp);
                                      },
                                      icon: const Icon(Icons.calendar_today, size: 14),
                                      label: const Text('Book Slot', style: TextStyle(fontSize: 12)),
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

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
