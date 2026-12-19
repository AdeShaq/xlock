import 'dart:math';
import 'package:flutter/material.dart';

class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double rotation;
  double vr;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.vr,
  });
}

class ConfettiOverlay extends StatefulWidget {
  final Widget child;
  final bool isTriggered;

  const ConfettiOverlay({
    Key? key,
    required this.child,
    this.isTriggered = false,
  }) : super(key: key);

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<ConfettiParticle> _particles = [];
  final Random _rnd = Random();

  final List<Color> _colors = const [
    Color(0xFFFF2D55),
    Color(0xFFFF9500),
    Color(0xFFFFCC00),
    Color(0xFF34C759),
    Color(0xFF007AFF),
    Color(0xFF5856D6),
    Color(0xFFAF52DE),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500))
      ..addListener(_updateParticles);

    if (widget.isTriggered) {
      _spawnConfetti();
    }
  }

  @override
  void didUpdateWidget(ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTriggered && !oldWidget.isTriggered) {
      _spawnConfetti();
    }
  }

  void _spawnConfetti() {
    _particles.clear();
    for (int i = 0; i < 70; i++) {
      _particles.add(
        ConfettiParticle(
          x: 0.5 + (_rnd.nextDouble() * 0.4 - 0.2),
          y: 0.2,
          vx: (_rnd.nextDouble() * 2.4 - 1.2) * 400,
          vy: (-_rnd.nextDouble() * 1.5 - 0.8) * 350,
          size: _rnd.nextDouble() * 8 + 6,
          color: _colors[_rnd.nextInt(_colors.length)],
          rotation: _rnd.nextDouble() * 2 * pi,
          vr: (_rnd.nextDouble() * 4 - 2),
        ),
      );
    }
    _controller.forward(from: 0);
  }

  void _updateParticles() {
    if (!mounted) return;
    final dt = 0.016;
    setState(() {
      for (var p in _particles) {
        p.x += (p.vx * dt) / MediaQuery.of(context).size.width;
        p.y += (p.vy * dt) / MediaQuery.of(context).size.height;
        p.vy += 450 * dt; // Gravity
        p.rotation += p.vr * dt;
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_controller.isAnimating)
          IgnorePointer(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ConfettiPainter(particles: _particles),
            ),
          ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  _ConfettiPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()..color = p.color;
      final px = p.x * size.width;
      final py = p.y * size.height;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.rotation);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => true;
}
