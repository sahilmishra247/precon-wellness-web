import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

/// Shown under the sign-in button while a sign-in is taking a while, which
/// almost always means the server is waking up from sleep. A breathing logo,
/// a message that changes as time passes, and a bar that keeps creeping
/// forward so the wait never looks frozen.
class ServerWakeCard extends StatefulWidget {
  /// Seconds since the sign-in started.
  final int elapsed;

  const ServerWakeCard({super.key, required this.elapsed});

  @override
  State<ServerWakeCard> createState() => _ServerWakeCardState();
}

class _ServerWakeCardState extends State<ServerWakeCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  (String, String) get _message {
    final t = widget.elapsed;
    if (t < 12) {
      return (
        'Waking up the server…',
        'It rests when nobody is using it, so the first sign-in can take up to a minute.',
      );
    }
    if (t < 30) {
      return ('Getting everything ready…', "This only happens after a quiet spell. Once it's awake, sign-in is quick.");
    }
    if (t < 55) {
      return ('Almost there…', 'Thanks for waiting. Your dashboard is on its way.');
    }
    return ('Still working on it…', "Taking longer than usual. We'll keep trying for a few more seconds.");
  }

  /// Eases toward 95% so it always moves but never claims to be done.
  double get _progress => 0.95 * (1 - math.exp(-widget.elapsed / 22));

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = _message;
    final brand = AppColors.brand();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppColors.space16),
      decoration: BoxDecoration(
        color: AppColors.surface(),
        borderRadius: BorderRadius.circular(AppColors.radiusMedium),
        border: Border.all(color: AppColors.border()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _BreathingLogo(animation: _pulse, color: brand),
              const SizedBox(width: AppColors.space16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.slow,
                  switchInCurve: Motion.curve,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(title),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.textSecondary()),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppColors.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _progress),
              duration: const Duration(milliseconds: 950),
              curve: Curves.easeOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                backgroundColor: AppColors.brandMuted(),
                valueColor: AlwaysStoppedAnimation(brand),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The logo gently breathing, with a soft ring rippling out from it.
class _BreathingLogo extends StatelessWidget {
  final Animation<double> animation;
  final Color color;

  const _BreathingLogo({required this.animation, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value;
          final breath = 0.5 - 0.5 * math.cos(t * 2 * math.pi); // 0 → 1 → 0
          return Stack(
            alignment: Alignment.center,
            children: [
              // Ripple
              Transform.scale(
                scale: 0.75 + 0.55 * t,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: 0.45 * (1 - t)), width: 2),
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.92 + 0.08 * breath,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.18 + 0.17 * breath),
                        blurRadius: 6 + 8 * breath,
                      ),
                    ],
                    image: const DecorationImage(
                      image: AssetImage('assets/images/logo.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
