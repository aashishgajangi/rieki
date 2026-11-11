import 'package:flutter/material.dart';

import '../data/db.dart';

const vegGreen = Color(0xFF008000);
const nonVegBrown = Color(0xFF7B3F00);

/// FSSAI symbol: green square with a filled circle (veg), brown square with
/// a filled triangle (non-veg).
class FoodMarkIcon extends StatelessWidget {
  final FoodMark mark;
  final double size;
  const FoodMarkIcon(this.mark, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) => Semantics(
    label: mark == FoodMark.veg ? 'Veg' : 'Non-veg',
    child: CustomPaint(size: Size.square(size), painter: _MarkPainter(mark)),
  );
}

class _MarkPainter extends CustomPainter {
  final FoodMark mark;
  _MarkPainter(this.mark);

  @override
  void paint(Canvas c, Size s) {
    final color = mark == FoodMark.veg ? vegGreen : nonVegBrown;
    final w = s.width;
    c.drawRect(
      Rect.fromLTWH(w * 0.05, w * 0.05, w * 0.9, w * 0.9),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.1,
    );
    final fill = Paint()..color = color;
    if (mark == FoodMark.veg) {
      c.drawCircle(Offset(w / 2, w / 2), w * 0.25, fill);
    } else {
      c.drawPath(
        Path()
          ..moveTo(w / 2, w * 0.22)
          ..lineTo(w * 0.78, w * 0.74)
          ..lineTo(w * 0.22, w * 0.74)
          ..close(),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.mark != mark;
}
