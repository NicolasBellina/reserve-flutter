import 'package:flutter/material.dart';

class ShoppingBasketIcon extends StatelessWidget {
  const ShoppingBasketIcon({super.key, this.filled = false});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(theme.size ?? 24),
      painter: _BasketPainter(
        theme.color ?? Theme.of(context).colorScheme.onSurface,
        filled,
      ),
    );
  }
}

class _BasketPainter extends CustomPainter {
  const _BasketPainter(this.color, this.filled);

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(6, 9), const Offset(10, 3), pen);
    canvas.drawLine(const Offset(18, 9), const Offset(14, 3), pen);
    canvas.drawLine(const Offset(2, 9), const Offset(22, 9), pen);
    final basket = Path()
      ..moveTo(3, 10)
      ..lineTo(21, 10)
      ..lineTo(18, 20)
      ..lineTo(6, 20)
      ..close();
    if (filled) {
      basket.fillType = PathFillType.evenOdd;
      for (final x in [9.5, 14.5]) {
        basket.addRRect(
          RRect.fromLTRBR(x - 1, 12, x + 1, 17.5, const Radius.circular(1)),
        );
      }
      pen.style = PaintingStyle.fill;
    }
    canvas.drawPath(basket, pen);
  }

  @override
  bool shouldRepaint(_BasketPainter old) =>
      old.color != color || old.filled != filled;
}
