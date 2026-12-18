import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'home_screen.dart';
import 'admin_screen.dart';
import 'welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.apiService});

  final LostlyApiService? apiService;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _splashController;

  @override
  void initState() {
    super.initState();
    _splashController =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 2500),
          )
          ..addStatusListener(_handleSplashStatus)
          ..forward();
  }

  void _handleSplashStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    unawaited(_openNextScreen());
  }

  Future<void> _openNextScreen() async {
    final api = widget.apiService ?? LostlyApiService.shared;
    final user = await api.restoreSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => user == null
            ? const WelcomeScreen()
            : user.isAdmin
            ? AdminScreen(user: user, api: api)
            : HomeScreen(user: user, apiService: api),
      ),
    );
  }

  @override
  void dispose() {
    _splashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LostlyColors.graphite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = math.min(
              1.0,
              math.min(constraints.maxWidth / 393, constraints.maxHeight / 832),
            );
            const tagHeight = 238.0;
            final tagTop = constraints.maxHeight * 0.258;

            return Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: 0,
                  child: Container(
                    width: 2,
                    height: tagTop + tagHeight * 0.06,
                    color: const Color(0xFF3B3E41),
                  ),
                ),
                Positioned(
                  top: tagTop,
                  child: Transform.scale(
                    scale: scale,
                    child: const LostlyTag(),
                  ),
                ),
                Positioned(
                  top: constraints.maxHeight * 0.65,
                  child: Column(
                    children: [
                      Text(
                        'Lostly',
                        style: TextStyle(
                          color: LostlyColors.white,
                          fontSize: 54 * scale,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.5 * scale,
                          height: 1,
                          fontFamily: 'Barlow Condensed',
                        ),
                      ),
                      SizedBox(height: 10 * scale),
                      Text(
                        'Izgubljeno i pronađeno, za cijeli grad.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFFADB2B5),
                          fontSize: 16 * scale,
                          height: 1.2,
                          fontFamily: 'Barlow',
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: constraints.maxHeight * 0.91,
                  child: _LoadingIndicator(
                    scale: scale,
                    progress: _splashController,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class LostlyTag extends StatelessWidget {
  const LostlyTag({super.key});

  @override
  Widget build(BuildContext context) {
    const width = 190.0;
    const height = 238.0;
    return Transform.rotate(
      angle: -0.16,
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.fromLTRB(
          width * 0.17,
          height * 0.14,
          width * 0.17,
          height * 0.12,
        ),
        decoration: BoxDecoration(
          color: LostlyColors.signal,
          borderRadius: BorderRadius.circular(width * 0.17),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: LostlyColors.graphite,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: Color(0xFF111315),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 83,
              left: 0,
              right: 0,
              child: Text(
                'LF',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: LostlyColors.graphite,
                  fontSize: 68,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  fontFamily: 'Barlow Condensed',
                ),
              ),
            ),
            Positioned(
              top: 170,
              left: 38,
              right: 38,
              child: SizedBox(
                height: 4,
                child: CustomPaint(
                  painter: _DashedLinePainter(
                    color: const Color(0x996E581E),
                    dashWidth: 5,
                    dashGap: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashGap,
  });

  final Color color;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.square;
    for (var x = 0.0; x < size.width; x += dashWidth + dashGap) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + dashWidth, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dashWidth != dashWidth ||
      oldDelegate.dashGap != dashGap;
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator({required this.scale, required this.progress});

  final double scale;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80 * scale,
      height: 4 * scale,
      decoration: BoxDecoration(
        color: const Color(0xFF35393C),
        borderRadius: BorderRadius.circular(4 * scale),
      ),
      alignment: Alignment.centerLeft,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) => Container(
          key: const ValueKey('splash-loader-fill'),
          width: 80 * scale * progress.value,
          height: 4 * scale,
          decoration: BoxDecoration(
            color: LostlyColors.signal,
            borderRadius: BorderRadius.circular(4 * scale),
          ),
        ),
      ),
    );
  }
}
