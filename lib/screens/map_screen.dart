import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../providers/app_state.dart';
import '../models/user_model.dart';
import '../models/hospital_model.dart';
import '../widgets/appointment_booking_sheet.dart';
import 'chat_detail_screen.dart';
import 'code_red_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  bool _showRadiusSlider = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.45).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutQuad),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _callPhone(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final Uri url = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _sendSms(String phone, String message) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final Uri url = Uri.parse('sms:$cleanPhone?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showDonorDetails(UserModel donor, double distance, {bool isMatchingCodeRed = false, String? codeRedPatient}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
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

              // CODE RED MATCH ALERT BANNER
              if (isMatchingCodeRed) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.codeRedEmergency.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.codeRedEmergency, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emergency, color: AppTheme.codeRedEmergency, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '🚨 COMPATIBLE CODE RED DONOR',
                              style: TextStyle(
                                color: AppTheme.codeRedEmergency,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              'Matches emergency need for ${codeRedPatient ?? "patient"}! Immediate contact recommended.',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Donor Avatar, Name, ID & Blood Group
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: isMatchingCodeRed
                          ? AppTheme.codeRedEmergency
                          : AppTheme.primaryLightRed,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isMatchingCodeRed ? AppTheme.codeRedEmergency : AppTheme.primaryRed,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        donor.bloodGroup,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: isMatchingCodeRed ? Colors.white : AppTheme.primaryRed,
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
                          donor.publicDisplayName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              'ID: ${donor.donorId}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                            if (donor.isRecentlyScreened) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.teal.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.teal.shade300),
                                ),
                                child: Text(
                                  'Recently Screened ✓',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Live GPS Active • Available Now',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      '${distance.toStringAsFixed(1)} km',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // PROMINENT DIRECT MOBILE / CONTACT CARD
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLightRed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone_android, color: AppTheme.primaryRed, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mobile / Contact Number',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            donor.phone,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Medical & Donation Stats Row
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text('Eligibility', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        const SizedBox(height: 3),
                        Text(
                          donor.isEligibleToDonate ? '✓ Eligible' : 'Resting',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: donor.isEligibleToDonate ? Colors.green : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    Container(height: 24, width: 1, color: Colors.grey.shade300),
                    Column(
                      children: [
                        const Text('Donations', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        const SizedBox(height: 3),
                        Text(
                          '${donor.totalDonations} Completed',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    Container(height: 24, width: 1, color: Colors.grey.shade300),
                    Column(
                      children: [
                        const Text('Lives Saved', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        const SizedBox(height: 3),
                        Text(
                          '${donor.livesSaved} Lives',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primaryRed),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons: In-App Chat, Send SMS, and Direct Call
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        foregroundColor: Colors.blue.shade800,
                        side: BorderSide(color: Colors.blue.shade300),
                      ),
                      onPressed: () {
                        final appState = Provider.of<AppState>(context, listen: false);
                        final thread = appState.openOrCreateChatThread(
                          peerId: donor.id,
                          peerName: donor.name,
                          peerBloodGroup: donor.bloodGroup,
                          peerRoleLabel: 'Verified Donor • ${distance.toStringAsFixed(1)} km away',
                          peerPhone: donor.phone,
                        );
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatDetailScreen(threadId: thread.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline, size: 17),
                      label: const Text('Chat', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        _sendSms(
                          donor.phone,
                          isMatchingCodeRed
                              ? 'URGENT REDDROP ALERT: Emergency blood needed for patient ${codeRedPatient ?? ""}. Can you help?'
                              : 'Hello ${donor.name}, reaching out via RedDrop regarding blood donation.',
                        );
                      },
                      icon: const Icon(Icons.sms, size: 17),
                      label: const Text('SMS', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isMatchingCodeRed
                            ? AppTheme.codeRedEmergency
                            : AppTheme.primaryRed,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _callPhone(donor.phone),
                      icon: const Icon(Icons.call, size: 17),
                      label: const Text('Call', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showHospitalDetails(HospitalModel hospital, double distance) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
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
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      hospital.isBloodBank ? Icons.bloodtype : Icons.local_hospital,
                      color: Colors.blue.shade700,
                      size: 28,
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
                                hospital.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.charcoal,
                                ),
                              ),
                            ),
                            if (hospital.isVerified) ...[
                              const SizedBox(width: 4),
                              Icon(Icons.verified, size: 17, color: Colors.blue.shade700),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hospital.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${distance.toStringAsFixed(1)} km',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Live Blood Units In Stock',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 10),
              // Grid of inventory stock
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BloodCompatibility.bloodGroups.map((bg) {
                  final count = hospital.getStock(bg);
                  final status = hospital.getStockStatus(bg);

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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          bg,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$count u',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: AppTheme.charcoal,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _callPhone(hospital.phone),
                      icon: const Icon(Icons.phone, size: 15),
                      label: const Text('Call', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final appState = Provider.of<AppState>(context, listen: false);
                        appState.openTurnByTurnDirections(hospital.latitude, hospital.longitude);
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
                        Navigator.of(ctx).pop();
                        AppointmentBookingSheet.show(context, hospital);
                      },
                      icon: const Icon(Icons.calendar_today, size: 14),
                      label: const Text('Book Slot', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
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
    final userCenter = LatLng(appState.currentLat, appState.currentLng);

    final nearbyDonors = appState.nearbyDonors;
    final nearbyHospitals = appState.nearbyHospitals;
    final codeReds = appState.activeCodeReds;

    return Scaffold(
      body: Stack(
        children: [
          // OpenStreetMap View
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: userCenter,
              initialZoom: 12.8,
              minZoom: 5.0,
              maxZoom: 18.0,
            ),
            children: [
              // OpenStreetMap Tile Layer (Free, no API key required)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.course464.reddrop',
              ),

              // Radius Circle Layer (10 km by default)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: userCenter,
                    radius: appState.searchRadiusKm * 1000, // in meters
                    useRadiusInMeter: true,
                    color: AppTheme.primaryRed.withValues(alpha: 0.08),
                    borderColor: AppTheme.primaryRed.withValues(alpha: 0.45),
                    borderStrokeWidth: 2.0,
                  ),
                ],
              ),

              // Markers Layer: User, Donors, Hospitals
              MarkerLayer(
                markers: [
                  // User's own GPS location marker (shows donor badge when broadcasting on map)
                  Marker(
                    point: userCenter,
                    width: appState.isShowingOnMapAlways ? 82 : 50,
                    height: appState.isShowingOnMapAlways ? 70 : 50,
                    child: GestureDetector(
                      onTap: appState.isShowingOnMapAlways
                          ? () => _showDonorDetails(appState.currentUser, 0.0)
                          : null,
                      child: appState.isShowingOnMapAlways
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade700,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black26, blurRadius: 4),
                                    ],
                                  ),
                                  child: Text(
                                    'YOU • ${appState.currentUser.bloodGroup}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade700,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black26, blurRadius: 4),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade700,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black26, blurRadius: 4),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),

                  // Nearby Available Donors (Red Droplets with Code Red Pulsing Radar)
                  ...nearbyDonors.map((donor) {
                    final dist = appState.calculateDistance(
                      appState.currentLat,
                      appState.currentLng,
                      donor.latitude,
                      donor.longitude,
                    );

                    final hasCodeRed = codeReds.isNotEmpty;
                    final codeRedReq = hasCodeRed ? codeReds.first : null;
                    final isMatchingCodeRed = hasCodeRed &&
                        BloodCompatibility.isCompatible(donor.bloodGroup, codeRedReq!.bloodGroup);

                    return Marker(
                      point: LatLng(donor.latitude, donor.longitude),
                      width: isMatchingCodeRed ? 68 : 48,
                      height: isMatchingCodeRed ? 74 : 56,
                      child: GestureDetector(
                        onTap: () => _showDonorDetails(
                          donor,
                          dist,
                          isMatchingCodeRed: isMatchingCodeRed,
                          codeRedPatient: codeRedReq?.patientName,
                        ),
                        child: AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                // Pulsing Radar Beacon for Matching Code Red Donors
                                if (isMatchingCodeRed)
                                  Container(
                                    width: 52 * _pulseAnimation.value,
                                    height: 52 * _pulseAnimation.value,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.codeRedEmergency.withValues(
                                        alpha: (0.45 * (1.45 - _pulseAnimation.value)).clamp(0.0, 0.45),
                                      ),
                                      border: Border.all(
                                        color: AppTheme.codeRedEmergency.withValues(
                                          alpha: (0.85 * (1.45 - _pulseAnimation.value)).clamp(0.0, 0.85),
                                        ),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isMatchingCodeRed
                                            ? AppTheme.codeRedEmergency
                                            : AppTheme.primaryRed,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: isMatchingCodeRed
                                                ? AppTheme.codeRedEmergency.withValues(alpha: 0.5)
                                                : Colors.black26,
                                            blurRadius: isMatchingCodeRed ? 8 : 4,
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isMatchingCodeRed) ...[
                                            const Icon(Icons.flash_on, color: Colors.yellow, size: 10),
                                            const SizedBox(width: 2),
                                          ],
                                          Text(
                                            donor.bloodGroup,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.location_on,
                                      color: isMatchingCodeRed
                                          ? AppTheme.codeRedEmergency
                                          : AppTheme.primaryRed,
                                      size: isMatchingCodeRed ? 36 : 32,
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    );
                  }),

                  // Nearby Hospitals & Blood Banks (Medical Pin)
                  ...nearbyHospitals.map((hosp) {
                    final dist = appState.calculateDistance(
                      appState.currentLat,
                      appState.currentLng,
                      hosp.latitude,
                      hosp.longitude,
                    );
                    return Marker(
                      point: LatLng(hosp.latitude, hosp.longitude),
                      width: 48,
                      height: 48,
                      child: GestureDetector(
                        onTap: () => _showHospitalDetails(hosp, dist),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.blue.shade700, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 4),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              hosp.isBloodBank ? Icons.bloodtype : Icons.local_hospital,
                              color: Colors.blue.shade700,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),

          // Top Overlays: Active Code Red Banner + Filter Bar
          SafeArea(
            child: Column(
              children: [
                // Flashing Code Red Banner if active emergency exists
                if (codeReds.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CodeRedScreen()),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.codeRedEmergency,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.codeRedEmergency.withValues(alpha: 0.4),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.white, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.tr(
                                    bn,
                                    '🚨 ACTIVE CODE RED ALERT IN YOUR AREA!',
                                    '🚨 আপনার এলাকায় জরুরি CODE RED সতর্কতা!',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${codeReds.first.bloodGroup} ${AppStrings.tr(bn, "needed at", "প্রয়োজন:")} ${codeReds.first.hospitalName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                        ],
                      ),
                    ),
                  ),

                // Search & Filter controls
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.filter_list, size: 20, color: AppTheme.primaryRed),
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.tr(bn, 'Blood Group:', 'গ্রুপ:'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ChoiceChip(
                                    label: Text(AppStrings.tr(bn, 'All', 'সব')),
                                    selected: appState.selectedFilterBloodGroup == null,
                                    selectedColor: AppTheme.primaryRed,
                                    labelStyle: TextStyle(
                                      color: appState.selectedFilterBloodGroup == null
                                          ? Colors.white
                                          : AppTheme.charcoal,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                    onSelected: (val) {
                                      appState.setFilterBloodGroup(null);
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  ...BloodCompatibility.bloodGroups.map((bg) {
                                    final isSelected = appState.selectedFilterBloodGroup == bg;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(bg),
                                        selected: isSelected,
                                        selectedColor: AppTheme.primaryRed,
                                        labelStyle: TextStyle(
                                          color: isSelected ? Colors.white : AppTheme.charcoal,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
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
                          ),
                        ],
                      ),

                      // Radius toggle button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.tr(
                              bn,
                              'Radius: ${appState.searchRadiusKm.toStringAsFixed(0)} km zone',
                              'ব্যাসার্ধ: ${appState.searchRadiusKm.toStringAsFixed(0)} কি.মি. এলাকা',
                            ),
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(50, 24),
                            ),
                            onPressed: () {
                              setState(() => _showRadiusSlider = !_showRadiusSlider);
                            },
                            child: Text(
                              _showRadiusSlider
                                  ? AppStrings.tr(bn, 'Hide Slider', 'স্লাইডার লুকান')
                                  : AppStrings.tr(bn, 'Adjust Radius', 'সীমা পরিবর্তন'),
                              style: const TextStyle(fontSize: 12, color: AppTheme.primaryRed),
                            ),
                          ),
                        ],
                      ),

                      if (_showRadiusSlider)
                        Row(
                          children: [
                            const Text('2km', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Expanded(
                              child: Slider(
                                value: appState.searchRadiusKm,
                                min: 2.0,
                                max: 25.0,
                                divisions: 23,
                                activeColor: AppTheme.primaryRed,
                                label: '${appState.searchRadiusKm.toStringAsFixed(0)} km',
                                onChanged: (val) => appState.setSearchRadius(val),
                              ),
                            ),
                            const Text('25km', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Floating Controls (Recenter & Emergency Broadcast)
          Positioned(
            right: 16,
            bottom: 24,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'recenter_btn',
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.charcoal,
                  onPressed: () {
                    _mapController.move(userCenter, 13.0);
                  },
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'code_red_fab',
                  backgroundColor: AppTheme.codeRedEmergency,
                  icon: const Icon(Icons.warning, color: Colors.white),
                  label: const Text(
                    'CODE RED',
                    style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CodeRedScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
