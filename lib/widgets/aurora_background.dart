import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

class AuroraBackground extends StatefulWidget {
  final Widget child;

  const AuroraBackground({super.key, required this.child});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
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
        // Solid base color
        Container(color: const Color(0xFF0A0A10)),
        
        // Animated Aurora gradients (kept subtle/dark as requested)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _AuroraPainter(_controller.value),
              size: Size.infinite,
            );
          },
        ),
        
        // Heavy blur to create the aurora effect
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
          child: Container(color: Colors.transparent),
        ),
        
        // Foreground content
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double progress;
  _AuroraPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Center offsets that move in circles/figure-8s
    final Offset center1 = Offset(
      w * 0.5 + w * 0.3 * cos(progress * 2 * pi),
      h * 0.3 + h * 0.2 * sin(progress * 2 * pi),
    );
    
    final Offset center2 = Offset(
      w * 0.5 + w * 0.4 * sin(progress * 2 * pi + pi),
      h * 0.7 + h * 0.2 * cos(progress * 2 * pi + pi),
    );
    
    final Offset center3 = Offset(
      w * 0.2 + w * 0.2 * cos(progress * 4 * pi),
      h * 0.5 + h * 0.3 * sin(progress * 4 * pi),
    );

    // Deep, dark premium colors to prevent it from being too bright
    _drawGradientBall(canvas, center1, w * 0.8, const Color(0xFF2E1A47).withValues(alpha: 0.6)); // Deep Purple
    _drawGradientBall(canvas, center2, w * 0.9, const Color(0xFF132A3B).withValues(alpha: 0.5)); // Deep Teal
    _drawGradientBall(canvas, center3, w * 0.7, const Color(0xFF0F1B29).withValues(alpha: 0.7)); // Dark Navy
  }

  void _drawGradientBall(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
