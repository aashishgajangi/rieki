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

/// A veg / non-veg choice that keeps the FSSAI mark visible when chosen (a
/// plain chip would draw its tick over the mark). Chosen = the mark's colour
/// as border and tint. [mark] null = no mark (e.g. "Both").
class MarkChip extends StatelessWidget {
  final FoodMark? mark;
  final String label;
  final bool selected;
  final VoidCallback onSelected;
  const MarkChip({super.key, required this.mark, required this.label, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final color = switch (mark) {
      FoodMark.veg => dark ? const Color(0xFF5DBB63) : vegGreen,
      FoodMark.nonVeg => dark ? const Color(0xFFC98A5A) : nonVegBrown,
      null => t.colorScheme.primary,
    };
    return ChoiceChip(
      showCheckmark: false,
      // The legal mark is printed on white; keep it readable in dark mode.
      avatar: mark == null
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(color: dark ? Colors.white : null, borderRadius: BorderRadius.circular(3)),
              child: Padding(padding: EdgeInsets.all(dark ? 1.5 : 0), child: FoodMarkIcon(mark!, size: dark ? 15 : 18)),
            ),
      label: Text(label, style: selected ? const TextStyle(fontWeight: FontWeight.w600) : null),
      selected: selected,
      selectedColor: color.withValues(alpha: dark ? .22 : .12),
      side: BorderSide(color: selected ? color : t.colorScheme.outlineVariant, width: selected ? 2 : 1),
      onSelected: (_) => onSelected(),
    );
  }
}
