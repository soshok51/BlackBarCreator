import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class Mark extends StatelessWidget {
  const Mark({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: MarkPainter());
}

class MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final paint = Paint()..color = const Color(0xff6750bc);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        const Radius.circular(26),
      ),
      paint,
    );
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(17, 16, 66, 68),
        const Radius.circular(10),
      ),
    );
    canvas.drawColor(const Color(0xff191529), BlendMode.srcOver);
    canvas.drawRect(
      const Rect.fromLTWH(17, 31, 66, 38),
      paint..color = const Color(0xffc7b9ff),
    );
    canvas.drawPath(
      Path()
        ..moveTo(43, 38)
        ..lineTo(62, 50)
        ..lineTo(43, 62)
        ..close(),
      paint..color = const Color(0xff251843),
    );
  }

  @override
  bool shouldRepaint(MarkPainter oldDelegate) => false;
}

// A scalable example clip for the live canvas before a file is selected.
class Landscape extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 640, size.height / 360);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 640, 360));
    final paint = Paint();
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 640, 360),
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff8664dc), Color(0xffeda2d0), Color(0xffffc08f)],
        ).createShader(const Rect.fromLTWH(0, 0, 640, 300)),
    );
    paint.shader = null;
    canvas.drawCircle(
      const Offset(429, 157),
      79,
      paint..color = const Color(0xffffdfaa),
    );
    for (final (x, y) in [
      (105, 58),
      (170, 120),
      (280, 49),
      (556, 68),
      (52, 152),
      (226, 84),
      (598, 115),
    ]) {
      canvas.save();
      canvas.translate(x.toDouble(), y.toDouble());
      final k = x.isEven ? 4.0 : 7.0;
      canvas.drawPath(
        Path()
          ..moveTo(0, -k)
          ..lineTo(k * .3, -k * .3)
          ..lineTo(k, 0)
          ..lineTo(k * .3, k * .3)
          ..lineTo(0, k)
          ..lineTo(-k * .3, k * .3)
          ..lineTo(-k, 0)
          ..lineTo(-k * .3, -k * .3)
          ..close(),
        paint..color = const Color(0xffffeee3),
      );
      canvas.restore();
    }
    void ridge(int color, List<(double, double)> points) {
      final path = Path()..moveTo(0, 360);
      for (final (x, y) in points) {
        path.lineTo(x, y);
      }
      canvas.drawPath(
        path
          ..lineTo(640, 360)
          ..close(),
        paint..color = Color(color),
      );
    }

    ridge(0xff9a62ad, [
      (0, 170),
      (120, 216),
      (195, 187),
      (220, 198),
      (288, 142),
      (391, 227),
      (532, 169),
      (640, 217),
    ]);
    ridge(0xff654595, [
      (0, 223),
      (64, 161),
      (118, 189),
      (146, 173),
      (315, 268),
      (406, 236),
      (445, 242),
      (595, 156),
      (640, 166),
    ]);
    ridge(0xff3d2c75, [
      (0, 167),
      (50, 202),
      (100, 220),
      (192, 268),
      (312, 288),
      (448, 263),
      (532, 229),
      (623, 216),
      (640, 206),
    ]);
    canvas.drawRect(
      const Rect.fromLTWH(0, 288, 640, 72),
      paint..color = const Color(0xffbc8cd8),
    );
    for (var i = 0; i < 10; i++) {
      final x = 415 + math.sin(i * 9) * 30;
      canvas.drawRect(
        Rect.fromLTWH(x - 30, 292 + i * 7, 60 - i * 4, 2.5),
        paint..color = const Color(0xffffd7bb),
      );
    }
    ridge(0xff211947, [
      (0, 232),
      (82, 270),
      (172, 294),
      (269, 309),
      (130, 320),
      (315, 356),
      (460, 346),
      (613, 305),
      (640, 304),
    ]);
  }

  @override
  bool shouldRepaint(Landscape oldDelegate) => false;
}
