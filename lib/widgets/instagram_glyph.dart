import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Instagram glyph in the brand gradient: rounded square, lens and
/// flash dot. Drawn by hand, without a brand icon package or SVG.
class InstagramGlyph extends StatelessWidget {
  const InstagramGlyph({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _InstagramPainter(),
      );
}

class _InstagramPainter extends CustomPainter {
  const _InstagramPainter();

  /// Brand gradient: yellow bottom-left → purple top-right.
  static const _colors = [
    Color(0xFFFEDA75),
    Color(0xFFFA7E1E),
    Color(0xFFD62976),
    Color(0xFF962FBF),
    Color(0xFF4F5BD5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final shader = const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: _colors,
    ).createShader(Offset.zero & size);
    final line = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1;
    final inset = s * 0.08;
    final box = Rect.fromLTWH(inset, inset, s - inset * 2, s - inset * 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(s * 0.26)), line);
    canvas.drawCircle(box.center, s * 0.19, line);
    canvas.drawCircle(Offset(box.right - s * 0.2, box.top + s * 0.2), s * 0.06,
        Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_InstagramPainter old) => false;
}

/// Blue verified-account checkmark, like next to a handle in Instagram itself:
/// a "wavy" circle and a white tick. Shown only next to the handle
/// of a verified account.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.size = 14});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _VerifiedPainter(),
      );
}

class _VerifiedPainter extends CustomPainter {
  const _VerifiedPainter();

  static const _blue = Color(0xFF0095F6);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(s / 2, s / 2);
    // Wavy edge: 16 points alternating between the outer and inner radius,
    // joined by smooth curves.
    const points = 16;
    final outer = s / 2;
    final inner = s / 2 * 0.86;
    final path = Path();
    for (var i = 0; i <= points; i++) {
      final angle = i * 2 * math.pi / points - math.pi / 2;
      final r = i.isEven ? outer : inner;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * r;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        final mid = (i - 0.5) * 2 * math.pi / points - math.pi / 2;
        final c = center +
            Offset(math.cos(mid), math.sin(mid)) * (i.isEven ? inner : outer);
        path.quadraticBezierTo(c.dx, c.dy, p.dx, p.dy);
      }
    }
    canvas.drawPath(path, Paint()..color = _blue);
    final check = Path()
      ..moveTo(s * 0.30, s * 0.52)
      ..lineTo(s * 0.44, s * 0.65)
      ..lineTo(s * 0.70, s * 0.37);
    canvas.drawPath(
        check,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.11
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_VerifiedPainter old) => false;
}
