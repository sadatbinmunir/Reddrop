import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/hospital_model.dart';
import '../providers/app_state.dart';

class AppointmentBookingSheet {
  static void show(BuildContext context, HospitalModel hospital) {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String selectedSlot = '10:30 AM';

    final List<String> timeSlots = [
      '09:00 AM',
      '10:30 AM',
      '11:45 AM',
      '02:00 PM',
      '03:30 PM',
      '05:00 PM',
    ];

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
            final appState = Provider.of<AppState>(context, listen: false);
            final bn = appState.isBangla;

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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLightRed,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.event_available, color: AppTheme.primaryRed, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr(bn, 'Schedule Donation Slot', 'রক্তদানের সময় নির্ধারণ করুন'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.charcoal,
                              ),
                            ),
                            Text(
                              hospital.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Select Date
                  Text(
                    AppStrings.tr(bn, 'Select Date:', 'তারিখ নির্বাচন করুন:'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.charcoal),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [1, 2, 3].map((dayOffset) {
                      final date = DateTime.now().add(Duration(days: dayOffset));
                      final isSelected = selectedDate.day == date.day;
                      final dayLabel = dayOffset == 1 ? 'Tomorrow' : 'Day ${date.day}';

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('$dayLabel (${date.month}/${date.day})'),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.charcoal,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          backgroundColor: Colors.grey.shade100,
                          onSelected: (val) {
                            setModalState(() => selectedDate = date);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // Select Time Slot
                  Text(
                    AppStrings.tr(bn, 'Select Preferred Time Slot:', 'পছন্দের সময় বেছে নিন:'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.charcoal),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: timeSlots.map((slot) {
                      final isSelected = selectedSlot == slot;
                      return ChoiceChip(
                        label: Text(slot),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.charcoal,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (val) {
                          setModalState(() => selectedSlot = slot);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Confirmation Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        appState.bookAppointment(
                          hospitalId: hospital.id,
                          hospitalName: hospital.name,
                          hospitalAddress: hospital.address,
                          date: selectedDate,
                          timeSlot: selectedSlot,
                        );

                        Navigator.of(ctx).pop();

                        showDialog(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check_circle, color: Colors.green, size: 54),
                                const SizedBox(height: 14),
                                Text(
                                  AppStrings.tr(
                                    bn,
                                    'Donation Appointment Confirmed!',
                                    'রক্তদানের অ্যাপয়েন্টমেন্ট নিশ্চিত হয়েছে!',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${hospital.name}\n${selectedDate.month}/${selectedDate.day} at $selectedSlot',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () => Navigator.of(dialogCtx).pop(),
                                    child: Text(
                                      AppStrings.tr(bn, 'View Pass in Profile', 'প্রোফাইলে পাস দেখুন'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(
                        AppStrings.tr(bn, 'Confirm Appointment', 'অ্যাপয়েন্টমেন্ট নিশ্চিত করুন'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
