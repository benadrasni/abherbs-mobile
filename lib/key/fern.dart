import 'package:abherbs_flutter/generated/l10n.dart';
import 'package:abherbs_flutter/shell/guide_theme.dart';
import 'package:flutter/material.dart';

String guideFrondName(S strings, String id) {
  switch (id) {
    case '1':
      return strings.guide_frond_divided;
    case '2':
      return strings.guide_frond_simple;
    case '3':
      return strings.guide_frond_jointed;
    case '4':
      return strings.guide_frond_scale;
    case '5':
      return strings.guide_frond_quill;
    default:
      return '';
  }
}

String guideFrondExample(S strings, String id) {
  switch (id) {
    case '1':
      return strings.guide_frond_divided_ex;
    case '2':
      return strings.guide_frond_simple_ex;
    case '3':
      return strings.guide_frond_jointed_ex;
    case '4':
      return strings.guide_frond_scale_ex;
    case '5':
      return strings.guide_frond_quill_ex;
    default:
      return '';
  }
}

String guideSorusName(S strings, String id) {
  switch (id) {
    case '1':
      return strings.guide_sorus_dots;
    case '2':
      return strings.guide_sorus_edge;
    case '3':
      return strings.guide_sorus_separate;
    case '4':
      return strings.guide_sorus_cone;
    default:
      return '';
  }
}

String guideSorusExample(S strings, String id) {
  switch (id) {
    case '1':
      return strings.guide_sorus_dots_ex;
    case '2':
      return strings.guide_sorus_edge_ex;
    case '3':
      return strings.guide_sorus_separate_ex;
    case '4':
      return strings.guide_sorus_cone_ex;
    default:
      return '';
  }
}

class GuideFrondGlyph extends StatelessWidget {
  final String id;
  final double size;

  const GuideFrondGlyph({super.key, required this.id, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FrondPainter(id, colors.moss)),
    );
  }
}

class GuideSorusGlyph extends StatelessWidget {
  final String id;
  final double size;

  const GuideSorusGlyph({super.key, required this.id, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SorusPainter(id, colors.moss)),
    );
  }
}

class _FrondPainter extends CustomPainter {
  final String id;
  final Color moss;

  _FrondPainter(this.id, this.moss);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 46, size.height / 46);
    final paint = Paint()
      ..color = moss
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (id) {
      case '1':
        canvas.drawLine(const Offset(23, 42), const Offset(23, 8), paint);
        for (final y in [16.0, 24.0, 32.0]) {
          canvas.drawLine(Offset(23, y), Offset(10, y - 6), paint);
          canvas.drawLine(Offset(23, y), Offset(36, y - 6), paint);
        }
      case '2':
        canvas.drawPath(
          Path()
            ..moveTo(23, 40)
            ..lineTo(23, 28)
            ..quadraticBezierTo(8, 24, 14, 8)
            ..quadraticBezierTo(20, 4, 23, 14)
            ..quadraticBezierTo(26, 4, 32, 8)
            ..quadraticBezierTo(38, 24, 23, 28),
          paint,
        );
      case '3':
        canvas.drawLine(const Offset(23, 42), const Offset(23, 6), paint);
        for (final y in [14.0, 24.0, 34.0]) {
          canvas.drawLine(Offset(16, y), Offset(30, y), paint);
        }
        canvas.drawLine(const Offset(23, 6), const Offset(14, 12), paint);
        canvas.drawLine(const Offset(23, 6), const Offset(32, 12), paint);
      case '4':
        canvas.drawLine(const Offset(8, 32), const Offset(38, 14), paint);
        for (final t in [0.25, 0.45, 0.65, 0.85]) {
          final x = 8 + 30 * t;
          final y = 32 - 18 * t;
          canvas.drawLine(Offset(x, y), Offset(x - 4, y - 6), paint);
          canvas.drawLine(Offset(x, y), Offset(x + 3, y + 5), paint);
        }
      default:
        canvas.drawLine(const Offset(23, 40), const Offset(23, 28), paint);
        canvas.drawLine(const Offset(23, 28), const Offset(12, 6), paint);
        canvas.drawLine(const Offset(23, 28), const Offset(23, 4), paint);
        canvas.drawLine(const Offset(23, 28), const Offset(34, 6), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FrondPainter old) =>
      old.id != id || old.moss != moss;
}

class _SorusPainter extends CustomPainter {
  final String id;
  final Color moss;

  _SorusPainter(this.id, this.moss);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 46, size.height / 46);
    final paint = Paint()
      ..color = moss
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()
      ..color = moss
      ..style = PaintingStyle.fill;
    switch (id) {
      case '1':
        canvas.drawPath(
          Path()
            ..moveTo(23, 40)
            ..quadraticBezierTo(8, 28, 16, 10)
            ..quadraticBezierTo(23, 4, 30, 10)
            ..quadraticBezierTo(38, 28, 23, 40),
          paint,
        );
        canvas.drawCircle(const Offset(18, 22), 1.6, dot);
        canvas.drawCircle(const Offset(28, 22), 1.6, dot);
        canvas.drawCircle(const Offset(23, 30), 1.6, dot);
      case '2':
        canvas.drawPath(
          Path()
            ..moveTo(23, 40)
            ..quadraticBezierTo(10, 30, 14, 12)
            ..quadraticBezierTo(23, 6, 32, 12)
            ..quadraticBezierTo(36, 30, 23, 40),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 16)
            ..quadraticBezierTo(12, 24, 18, 32),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(30, 16)
            ..quadraticBezierTo(34, 24, 28, 32),
          paint,
        );
      case '3':
        canvas.drawLine(const Offset(16, 40), const Offset(16, 18), paint);
        canvas.drawLine(const Offset(16, 28), const Offset(8, 20), paint);
        canvas.drawLine(const Offset(16, 28), const Offset(24, 20), paint);
        canvas.drawLine(const Offset(32, 40), const Offset(32, 8), paint);
        canvas.drawLine(const Offset(32, 8), const Offset(32, 22), paint);
        for (final y in [10.0, 16.0, 22.0]) {
          canvas.drawCircle(Offset(32, y), 2.2, paint);
        }
      default:
        canvas.drawLine(const Offset(23, 42), const Offset(23, 18), paint);
        canvas.drawPath(
          Path()
            ..moveTo(23, 6)
            ..lineTo(30, 18)
            ..lineTo(16, 18)
            ..close(),
          paint,
        );
        canvas.drawLine(const Offset(18, 12), const Offset(28, 12), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SorusPainter old) =>
      old.id != id || old.moss != moss;
}
