import 'package:candlesticks/src/models/price_scale.dart';
import 'package:flutter/material.dart';

/// Draws a horizontal line at [price] on the chart.
///
/// The line uses the same [priceScale], [high] and [low] as the candles, so it
/// stays on its price when the chart is zoomed, scrolled or switched to a
/// linear scale. The line is skipped when [price] is outside [low] to [high].
class HorizontalPriceLine extends StatelessWidget {
  const HorizontalPriceLine({
    super.key,
    required this.price,
    required this.high,
    required this.low,
    required this.priceScale,
    required this.color,
    this.thickness = 1.5,
  });

  final double price;
  final double high;
  final double low;
  final PriceScale priceScale;
  final Color color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _HorizontalPriceLinePainter(
          price: price,
          high: high,
          low: low,
          priceScale: priceScale,
          color: color,
          thickness: thickness,
        ),
      ),
    );
  }
}

class _HorizontalPriceLinePainter extends CustomPainter {
  _HorizontalPriceLinePainter({
    required this.price,
    required this.high,
    required this.low,
    required this.priceScale,
    required this.color,
    required this.thickness,
  });

  final double price;
  final double high;
  final double low;
  final PriceScale priceScale;
  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty ||
        !price.isFinite ||
        !high.isFinite ||
        !low.isFinite ||
        high <= low ||
        !priceScale.isValid(price) ||
        !priceScale.isValid(high) ||
        !priceScale.isValid(low)) {
      return;
    }

    final transformedHigh = priceScale.transform(high);
    final transformedLow = priceScale.transform(low);
    if (!transformedHigh.isFinite || !transformedLow.isFinite || transformedHigh <= transformedLow) {
      return;
    }

    // Same mapping the candles use: the top of the chart is the high, the bottom is the low.
    final y = (transformedHigh - priceScale.transform(price)) * size.height / (transformedHigh - transformedLow);
    if (!y.isFinite || y < 0 || y > size.height) return;

    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = color
        ..strokeWidth = thickness,
    );
  }

  @override
  bool shouldRepaint(covariant _HorizontalPriceLinePainter oldDelegate) =>
      oldDelegate.price != price ||
      oldDelegate.high != high ||
      oldDelegate.low != low ||
      oldDelegate.priceScale != priceScale ||
      oldDelegate.color != color ||
      oldDelegate.thickness != thickness;
}
