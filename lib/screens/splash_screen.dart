import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fillAnimation;
  int _progressPercent = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _fillAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.addListener(() {
      setState(() {
        _progressPercent = (_controller.value * 100).toInt();
      });
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) => const AuthScreen(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
                transitionDuration: const Duration(milliseconds: 600),
              ),
            );
          }
        });
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo Image Asset or Animated Branding
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Red',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryRed,
                    letterSpacing: -1.0,
                  ),
                ),
                const Text(
                  'Dr',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoal,
                    letterSpacing: -1.0,
                  ),
                ),
                // Liquid Filling Droplet
                AnimatedBuilder(
                  animation: _fillAnimation,
                  builder: (context, child) {
                    return CustomPaint(
                      size: const Size(28, 42),
                      painter: _BloodDropletPainter(fillLevel: _fillAnimation.value),
                    );
                  },
                ),
                const Text(
                  'p',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoal,
                    letterSpacing: -1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            // Percentage counter from video
            Text(
              '$_progressPercent%',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            // Subtle progress indicator
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _fillAnimation.value,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                  minHeight: 3.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the droplet that fills with red liquid
class _BloodDropletPainter extends CustomPainter {
  final double fillLevel;

  _BloodDropletPainter({required this.fillLevel});

  @override
  void paint(Canvas canvas, Size size) {
    final Path dropletPath = Path();
    final double w = size.width;
    final double h = size.height;

    // Droplet shape: Top sharp tip, bottom rounded bulb
    dropletPath.moveTo(w * 0.5, h * 0.05);
    dropletPath.cubicTo(
      w * 0.85, h * 0.45,
      w, h * 0.70,
      w * 0.5, h * 0.98,
    );
    dropletPath.cubicTo(
      0, h * 0.70,
      w * 0.15, h * 0.45,
      w * 0.5, h * 0.05,
    );
    dropletPath.close();

    // 1. Draw droplet outline / background
    final Paint outlinePaint = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(dropletPath, outlinePaint);

    // 2. Clip canvas to the droplet path to fill liquid from bottom up
    canvas.save();
    canvas.clipPath(dropletPath);

    final double liquidTop = h * (1.0 - fillLevel);
    final Rect liquidRect = Rect.fromLTRB(0, liquidTop, w, h);

    final Paint liquidPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF5252), AppTheme.primaryRed, AppTheme.primaryDarkRed],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawRect(liquidRect, liquidPaint);

    // Subtle 3D glossy highlight on the left
    if (fillLevel > 0.3) {
      final Paint highlightPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.38, h * 0.65),
          width: w * 0.22,
          height: h * 0.25,
        ),
        highlightPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BloodDropletPainter oldDelegate) {
    return oldDelegate.fillLevel != fillLevel;
  }
}
