import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_state.dart';

class RecoveryCareScreen extends StatefulWidget {
  const RecoveryCareScreen({super.key});

  @override
  State<RecoveryCareScreen> createState() => _RecoveryCareScreenState();
}

class _RecoveryCareScreenState extends State<RecoveryCareScreen> {
  static const int _totalSeconds = 15 * 60; // 15 minutes
  int _secondsRemaining = _totalSeconds;
  Timer? _timer;
  bool _isRunning = false;
  int _glassesDrunk = 1; // Hydration tracker (out of 3)

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        setState(() => _isRunning = false);
        _showTimerCompleteDialog();
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = _totalSeconds;
      _isRunning = false;
    });
  }

  void _showTimerCompleteDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_circle, color: Colors.green, size: 54),
            SizedBox(height: 14),
            Text(
              '15-Minute Rest Period Complete!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Your initial blood pressure has stabilized. You may now stand up slowly and resume light daily routines.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final bn = Provider.of<AppState>(context).isBangla;
    final progress = 1.0 - (_secondsRemaining / _totalSeconds);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(bn, 'Post-Donation Recovery Care', 'রক্তদানের পরবর্তী যত্ন')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Care Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.25),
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
                    child: const Icon(Icons.favorite, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.tr(bn, 'Thank You, Lifesaver!', 'ধন্যবাদ, জীবনদাতা!'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppStrings.tr(
                            bn,
                            'Your body gave a precious gift. Follow this clinical recovery guide to replenish your energy safely.',
                            'আপনার রক্তদান একটি মহৎ উপহার। দ্রুত ও নিরাপদে সুস্থ থাকতে এই নির্দেশনাগুলো অনুসরণ করুন।',
                          ),
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 1. 15-MINUTE MANDATORY REST TIMER
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: AppTheme.primaryRed, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.tr(bn, '15-Minute Rest Timer', '১৫ মিনিটের বিশ্রাম টাইমার'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.tr(
                      bn,
                      'Clinical guidelines require sitting or reclining for 15 minutes before leaving the donation center.',
                      'কেন্দ্র ত্যাগের আগে অন্তত ১৫ মিনিট বসে বা বিশ্রামে থাকা জরুরি।',
                    ),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),

                  // Timer Display & Ring
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 130,
                        height: 130,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(_secondsRemaining),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                          Text(
                            _isRunning
                                ? AppStrings.tr(bn, 'Resting...', 'বিশ্রাম চলছে...')
                                : AppStrings.tr(bn, 'Paused', 'বিরতি'),
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Timer Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isRunning ? Colors.amber.shade900 : AppTheme.primaryRed,
                        ),
                        onPressed: _isRunning ? _pauseTimer : _startTimer,
                        icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(
                          _isRunning
                              ? AppStrings.tr(bn, 'Pause', 'বিরতি')
                              : AppStrings.tr(bn, 'Start Timer', 'শুরু করুন'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _resetTimer,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(AppStrings.tr(bn, 'Reset', 'রিসেট')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. HYDRATION TRACKER (3 GLASSES)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.water_drop, color: Colors.blue, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Hydration Tracker',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      Text(
                        '$_glassesDrunk/3 Glasses',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Drink at least 3 glasses of water or fruit juice over the next 2 hours to replenish plasma volume.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),

                  // Interactive Glasses
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [1, 2, 3].map((glassIndex) {
                      final isFilled = glassIndex <= _glassesDrunk;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (_glassesDrunk == glassIndex) {
                              _glassesDrunk = glassIndex - 1;
                            } else {
                              _glassesDrunk = glassIndex;
                            }
                          });
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: isFilled ? Colors.blue.shade100 : Colors.grey.shade100,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isFilled ? Colors.blue : Colors.grey.shade300,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.local_drink,
                                color: isFilled ? Colors.blue.shade800 : Colors.grey.shade400,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Glass $glassIndex',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isFilled ? Colors.blue.shade900 : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3. NUTRITION & POST-DONATION MEAL RECOMMENDATIONS
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.restaurant, color: Colors.orange, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Iron & Nutrient Replenishment',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildCareTip(
                    Icons.eco,
                    'Iron-Rich Foods',
                    'Spinach, lentils, dates, beans, and eggs to help rebuild hemoglobin rapidly.',
                  ),
                  const SizedBox(height: 10),
                  _buildCareTip(
                    Icons.lunch_dining,
                    'Complex Carbohydrates',
                    'Whole grains, oats, and bananas to maintain steady blood glucose levels.',
                  ),
                  const SizedBox(height: 10),
                  _buildCareTip(
                    Icons.medical_services_outlined,
                    'Vitamin C Boost',
                    'Oranges, citrus juices, and tomatoes increase iron absorption efficiency.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4. 24-HOUR SAFETY CHECKLIST
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    '24-Hour Safety Precautions:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 10),
                  Text('• Keep arm bandage clean and dry for at least 4-5 hours.'),
                  SizedBox(height: 6),
                  Text('• Do not do heavy lifting or vigorous gym workouts today.'),
                  SizedBox(height: 6),
                  Text('• If you feel dizzy or lightheaded, lie down with feet elevated immediately.'),
                  SizedBox(height: 6),
                  Text('• Avoid alcohol or hot baths for the remainder of the day.'),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildCareTip(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.orange.shade800),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ],
    );
  }
}
