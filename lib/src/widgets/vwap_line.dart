import 'dart:math' as math;

import 'package:candlesticks/src/models/price_scale.dart';
import 'package:flutter/material.dart';

/// Draws a dashed polyline through one VWAP value per candle.
///
/// The positions use the same mapping as the candles: candle [k] is drawn at
/// `width - (k - scrollIndex + 0.5) * candleWidth`, and prices go through the
/// same [priceScale], [high] and [low]. The line therefore stays on the candles
/// when the chart is zoomed, scrolled or switched to a linear scale.
class VwapLine extends StatelessWidget {
  const VwapLine({
    super.key,
    required this.vwap,
    required this.scrollIndex,
    required this.candleWidth,
    required this.high,
    required this.low,
    required this.priceScale,
    this.color = const Color(0xFFD32F2F),
    this.thickness = 1.5,
  });

  /// One VWAP value per candle, in the same order as the candles passed to the chart.
  final List<double> vwap;
  final double scrollIndex;
  final double candleWidth;
  final double high;
  final double low;
  final PriceScale priceScale;
  final Color color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _VwapLinePainter(
          vwap: vwap,
          scrollIndex: scrollIndex,
          candleWidth: candleWidth,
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

class _VwapLinePainter extends CustomPainter {
  _VwapLinePainter({
    required this.vwap,
    required this.scrollIndex,
    required this.candleWidth,
    required this.high,
    required this.low,
    required this.priceScale,
    required this.color,
    required this.thickness,
  });

  final List<double> vwap;
  final double scrollIndex;
  final double candleWidth;
  final double high;
  final double low;
  final PriceScale priceScale;
  final Color color;
  final double thickness;

  static const double _dashLength = 6;
  static const double _gapLength = 4;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || vwap.isEmpty || candleWidth <= 0 || !high.isFinite || !low.isFinite || high <= low) {
      return;
    }

    final transformedHigh = priceScale.transform(high);
    final transformedLow = priceScale.transform(low);
    if (!transformedHigh.isFinite || !transformedLow.isFinite || transformedHigh <= transformedLow) {
      return;
    }

    // Only the candles near the visible window need to be included in the path.
    final int firstIndex = math.max(0, scrollIndex.floor() - 2);
    final int lastIndex = math.min(vwap.length - 1, (scrollIndex + size.width / candleWidth).ceil() + 2);

    final path = Path();
    bool hasStarted = false;
    for (int k = firstIndex; k <= lastIndex; k++) {
      final value = vwap[k];
      if (!value.isFinite || !priceScale.isValid(value)) {
        hasStarted = false;
        continue;
      }
      final x = size.width - (k - scrollIndex + 0.5) * candleWidth;
      final y = (transformedHigh - priceScale.transform(value)) * size.height / (transformedHigh - transformedLow);
      if (hasStarted) {
        path.lineTo(x, y);
      } else {
        path.moveTo(x, y);
        hasStarted = true;
      }
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;

    // Draw the path as dashes by walking along each contour.
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      bool isDash = true;
      while (distance < metric.length) {
        final double segmentLength = isDash ? _dashLength : _gapLength;
        if (isDash) {
          canvas.drawPath(
            metric.extractPath(distance, math.min(distance + segmentLength, metric.length)),
            paint,
          );
        }
        distance += segmentLength;
        isDash = !isDash;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VwapLinePainter oldDelegate) =>
      !identical(oldDelegate.vwap, vwap) ||
      oldDelegate.scrollIndex != scrollIndex ||
      oldDelegate.candleWidth != candleWidth ||
      oldDelegate.high != high ||
      oldDelegate.low != low ||
      oldDelegate.color != color ||
      oldDelegate.thickness != thickness ||
      oldDelegate.priceScale != priceScale;
}
