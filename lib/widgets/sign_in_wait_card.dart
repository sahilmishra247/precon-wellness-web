import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

/// Shown under the sign-in button when signing in takes more than a moment.
/// Instead of a spinner, it leads a short guided breath: a flower of petals
/// opens as you breathe in and folds as you breathe out, with a small
/// wellness tip underneath that changes every few seconds.
class SignInWaitCard extends StatefulWidget {
  /// Seconds since the sign-in started.
  final int elapsed;

  const SignInWaitCard({super.key, required this.elapsed});

  @override
  State<SignInWaitCard> createState() => _SignInWaitCardState();
}

/// One breath: 4s in, 2s hold, 6s out. A long out-breath is the calming part.
const double _inSecs = 4, _holdSecs = 2, _outSecs = 6;
const double _cycleSecs = _inSecs + _holdSecs + _outSecs;

const List<String> _tips = [
  'A glass of water first thing in the morning is an easy win.',
  'A 10-minute walk after a meal is great for digestion.',
  'Protein at breakfast helps you stay full for longer.',
  'Most adults feel their best on 7 to 9 hours of sleep.',
  'Add a colour: aim for half your plate to be vegetables.',
  'Small, steady habits beat big, short-lived changes.',
  'Stand up and stretch for a minute every hour.',
  'Eating slowly gives your body time to notice it is full.',
];

class _SignInWaitCardState extends State<SignInWaitCard> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_cycleSecs * 1000).round()),
  );

  // Start on a different tip each time so repeat visitors see something new.
  late final int _tipOffset = DateTime.now().millisecondsSinceEpoch ~/ 1000 % _tips.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _breath.value = _inSecs / _cycleSecs; // rest fully open
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  String get _tip => _tips[(_tipOffset + widget.elapsed ~/ 7) % _tips.length];

  /// How open the flower is (0 closed, 1 open) and the cue for this moment.
  static (double, String) _phase(double t) {
    final s = t * _cycleSecs;
    if (s < _inSecs) {
      return (Curves.easeInOutSine.transform(s / _inSecs), 'Breathe in');
    }
    if (s < _inSecs + _holdSecs) return (1, 'Hold');
    final out = (s - _inSecs - _holdSecs) / _outSecs;
    return (1 - Curves.easeInOutSine.transform(out), 'Breathe out');
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brand();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppColors.space16,
        AppColors.space20,
        AppColors.space16,
        AppColors.space16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(),
        borderRadius: BorderRadius.circular(AppColors.radiusMedium),
        border: Border.all(color: AppColors.border()),
      ),
      child: Column(
        children: [
          Text(
            'Take a slow breath with us',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary()),
          ),
          const SizedBox(height: AppColors.space12),
          AnimatedBuilder(
            animation: _breath,
            builder: (context, _) {
              final (open, cue) = _phase(_breath.value);
              return Column(
                children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: CustomPaint(
                      painter: _BloomPainter(
                        open: open,
                        spin: _breath.value,
                        leaf: AppColors.leaf,
                        ink: brand,
                        teal: AppColors.info,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppColors.space12),
                  AnimatedSwitcher(
                    duration: Motion.slow,
                    child: Text(
                      cue,
                      key: ValueKey(cue),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: AppColors.textPrimary(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppColors.space16),
          Divider(height: 1, color: AppColors.border()),
          const SizedBox(height: AppColors.space12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.eco_rounded, size: 16, color: AppColors.leaf),
              const SizedBox(width: AppColors.space8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.slow,
                  switchInCurve: Motion.curve,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topLeft,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    _tip,
                    key: ValueKey(_tip),
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A flower of soft, overlapping petals that opens and closes with the breath
/// and turns very slowly, with a faint halo behind it.
class _BloomPainter extends CustomPainter {
  final double open; // 0..1
  final double spin; // turns
  final Color leaf, ink, teal;

  _BloomPainter({
    required this.open,
    required this.spin,
    required this.leaf,
    required this.ink,
    required this.teal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;

    // Halo that swells with the breath.
    canvas.drawCircle(
      c,
      r * (0.55 + 0.45 * open),
      Paint()..color = leaf.withValues(alpha: 0.07 + 0.06 * open),
    );
    canvas.drawCircle(
      c,
      r * (0.55 + 0.45 * open),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = leaf.withValues(alpha: 0.25),
    );

    // Two rings of petals: an outer teal-green ring and an inner green ring,
    // offset so they interleave.
    _ring(canvas, c, r, count: 8, length: 0.32 + 0.38 * open, width: 0.30,
        angle: spin * math.pi / 4, colors: [teal, leaf], alpha: 0.32);
    _ring(canvas, c, r, count: 8, length: 0.24 + 0.26 * open, width: 0.26,
        angle: spin * math.pi / 4 + math.pi / 8, colors: [leaf, ink], alpha: 0.45);

    // Centre.
    canvas.drawCircle(c, r * (0.10 + 0.04 * open), Paint()..color = Colors.white);
    canvas.drawCircle(c, r * (0.07 + 0.03 * open), Paint()..color = ink.withValues(alpha: 0.85));
  }

  void _ring(
    Canvas canvas,
    Offset c,
    double r, {
    required int count,
    required double length,
    required double width,
    required double angle,
    required List<Color> colors,
    required double alpha,
  }) {
    final petal = Rect.fromLTWH(-r * width / 2, -r * length, r * width, r * length);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [for (final col in colors) col.withValues(alpha: alpha)],
      ).createShader(petal)
      ..blendMode = BlendMode.multiply;
    for (var i = 0; i < count; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle + i * 2 * math.pi / count);
      canvas.drawOval(petal, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BloomPainter old) => old.open != open || old.spin != spin;
}
