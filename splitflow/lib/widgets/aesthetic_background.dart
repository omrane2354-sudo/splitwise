import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class AestheticBackground extends StatefulWidget {
  final Widget child;
  const AestheticBackground({super.key, required this.child});

  @override
  State<AestheticBackground> createState() => _AestheticBackgroundState();
}

class _AestheticBackgroundState extends State<AestheticBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final wave = math.sin(t * math.pi * 2);
        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF050811), Color(0xFF0A1020), Color(0xFF070B14)],
                ),
              ),
            ),
            Positioned(
              top: -90 + (wave * 40),
              left: -80 + (math.cos(t * math.pi * 2) * 30),
              child: _GlowOrb(
                size: 330,
                color: const Color(0xFF10B981).withOpacity(0.26),
              ),
            ),
            Positioned(
              top: 150 - (wave * 35),
              right: -95 + (math.sin(t * math.pi * 2 + 1) * 28),
              child: _GlowOrb(
                size: 300,
                color: const Color(0xFF8B5CF6).withOpacity(0.24),
              ),
            ),
            Positioned(
              bottom: -100 + (wave * 25),
              left: 55,
              child: _GlowOrb(
                size: 270,
                color: const Color(0xFF14B8A6).withOpacity(0.18),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _AuroraParticlePainter(progress: t),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _AuroraParticlePainter extends CustomPainter {
  final double progress;
  _AuroraParticlePainter({required this.progress});

  static final List<_Particle> _particles = List.generate(28, (i) {
    final rng = math.Random(i * 97 + 13);
    return _Particle(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      speedX: (rng.nextDouble() - 0.5) * 0.18,
      speedY: (rng.nextDouble() - 0.5) * 0.18,
      radius: 1.5 + rng.nextDouble() * 2.2,
      color: i % 3 == 0
          ? const Color(0xFF10B981)
          : (i % 3 == 1 ? const Color(0xFF8B5CF6) : const Color(0xFF14B8A6)),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[];
    final linePaint = Paint()..strokeWidth = 0.8;

    for (var i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      final dx = ((p.x + p.speedX * progress) % 1.0 + 1.0) % 1.0;
      final dy = ((p.y + p.speedY * progress) % 1.0 + 1.0) % 1.0;
      final pos = Offset(dx * size.width, dy * size.height);
      points.add(pos);

      final pulse = 0.35 + 0.3 * math.sin(progress * math.pi * 2 + i);
      canvas.drawCircle(
        pos,
        p.radius,
        Paint()..color = p.color.withOpacity(pulse.clamp(0.1, 0.7)),
      );
    }

    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final dist = (points[i] - points[j]).distance;
        if (dist < 110) {
          final alpha = (1 - dist / 110) * 0.14;
          linePaint.color = Colors.white.withOpacity(alpha);
          canvas.drawLine(points[i], points[j], linePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraParticlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _Particle {
  final double x;
  final double y;
  final double speedX;
  final double speedY;
  final double radius;
  final Color color;

  const _Particle({
    required this.x,
    required this.y,
    required this.speedX,
    required this.speedY,
    required this.radius,
    required this.color,
  });
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color, blurRadius: 110, spreadRadius: 40)],
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF111827).withOpacity(0.65),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: card,
      ),
    );
  }
}

class ScrollRevealItem extends StatelessWidget {
  final int index;
  final Widget child;

  const ScrollRevealItem({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 360 + (index.clamp(0, 6) * 55)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 20),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
