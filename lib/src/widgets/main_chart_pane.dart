import 'package:candlesticks/src/constant/view_constants.dart';
import 'package:candlesticks/src/widgets/vwap_line.dart';
import 'package:candlesticks/src/controller/candlesticks_controller.dart';
import 'package:candlesticks/src/controller/candlesticks_viewport.dart';
import 'package:candlesticks/src/data/minmax_cache.dart';
import 'package:candlesticks/src/models/candle_sticks_style.dart';
import 'package:candlesticks/src/models/price_scale.dart';
import 'package:candlesticks/src/widgets/axis/value_axis.dart';
import 'package:candlesticks/src/widgets/candle_stick_widget.dart';
import 'package:candlesticks/src/widgets/candle_sticks_style_provider.dart';
import 'package:candlesticks/src/widgets/gesture_handler/gesture_handler.dart';
import 'package:candlesticks/src/widgets/high_low_animator.dart';
import 'package:candlesticks/src/widgets/horizontal_price_line.dart';
import 'package:candlesticks/src/widgets/volume_widget.dart';
import 'package:flutter/material.dart';

import '../models/candle.dart';

class MainChartPane extends StatefulWidget {
  const MainChartPane({
    super.key,
    required this.candles,
    required this.controller,
    required this.viewPort,
    required this.onCrosshairXChange,
    this.crosshairXFromRight,
    this.vwap,
    this.vwapUpper,
    this.vwapLower,
    this.vwapOuterUpper,
    this.vwapOuterLower,
    this.openingPriceHigh,
    this.openingPriceLow,
    this.openingPriceHighColor = Colors.purple,
    this.openingPriceLowColor = const Color(0xFFFFA500),
  });

  final List<Candle> candles;

  /// Price of a horizontal line, or null for no line.
  /// VWAP value per candle, in the same order as [candles]. Drawn as a dashed red line, or null for no line.
  final List<double>? vwap;

  /// Upper VWAP band per candle, in the same order as [candles]. Drawn as a dashed black line, or null for no line.
  final List<double>? vwapUpper;

  /// Lower VWAP band per candle, in the same order as [candles]. Drawn as a dashed black line, or null for no line.
  final List<double>? vwapLower;

  /// Outer upper VWAP band per candle, in the same order as [candles]. Drawn as a dashed black line, or null for no line.
  final List<double>? vwapOuterUpper;

  /// Outer lower VWAP band per candle, in the same order as [candles]. Drawn as a dashed black line, or null for no line.
  final List<double>? vwapOuterLower;

  final double? openingPriceHigh;

  /// Price of a second horizontal line, or null for no line.
  final double? openingPriceLow;

  /// Color of the line at [openingPriceHigh].
  final Color openingPriceHighColor;

  /// Color of the line at [openingPriceLow].
  final Color openingPriceLowColor;

  final CandlesticksController controller;

  final CandlesticksViewport viewPort;

  final Function(double?) onCrosshairXChange;

  final double? crosshairXFromRight;

  @override
  State<MainChartPane> createState() => _CandleSticksChartState();
}

class _CandleSticksChartState extends State<MainChartPane> {
  final cache = MinMaxCache();
  PriceScale priceScale = linearPriceScale;

  @override
  void initState() {
    super.initState();
    cache.updateCandles(widget.candles);
  }

  @override
  void didUpdateWidget(covariant MainChartPane oldWidget) {
    super.didUpdateWidget(oldWidget);

    cache.updateCandles(widget.candles);
  }

  /// The opening-range high or low closest to [close], or null when neither is set.
  double? _closestOpeningPrice(double close) {
    final candidates = [widget.openingPriceHigh, widget.openingPriceLow].whereType<double>();
    if (candidates.isEmpty) return null;
    return candidates.reduce((a, b) => (a - close).abs() <= (b - close).abs() ? a : b);
  }

  void onPriceScaleToggle() {
    setState(() {
      if (priceScale == log10PriceScale) {
        priceScale = linearPriceScale;
      } else {
        priceScale = log10PriceScale;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.candles.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;
        final double maxHeight = constraints.maxHeight;

        final double chartWidth = maxWidth - PRICE_BAR_WIDTH;
        final double volumeBarsHeight = maxHeight * 0.2;

        final int candlesStartIndex =
            widget.controller.firstVisibleCandleIndexFor(widget.viewPort);

        final int candlesEndIndex =
            widget.controller.lastVisibleCandleIndexFor(widget.viewPort);

        // Only the first and last visible dates are needed, so read them by index instead of copying the list.
        final RangeMinMax minMax = cache.queryByTime(
          widget.candles[candlesStartIndex].date,
          widget.candles[candlesEndIndex].date,
        );

        double candlesHighPrice = minMax.maxHigh;
        double candlesLowPrice = minMax.minLow;

        // Keep the opening-range line closest to the newest close inside the auto-scaled range.
        final anchorPrice = widget.candles.isEmpty ? null : _closestOpeningPrice(widget.candles.first.close);
        if (anchorPrice != null) {
          if (anchorPrice > candlesHighPrice) candlesHighPrice = anchorPrice;
          if (anchorPrice < candlesLowPrice) candlesLowPrice = anchorPrice;
        }

        final paddedPrice = priceScale.addPadding(
          low: candlesLowPrice,
          high: candlesHighPrice,
        );

        candlesHighPrice = paddedPrice.high;
        candlesLowPrice = paddedPrice.low;

        if (candlesHighPrice == candlesLowPrice) {
          candlesHighPrice += 10;
          candlesLowPrice -= 10;
        }

        final CandleSticksStyle style = CandleSticksStyleProvider.of(context);

        return GestureHandler(
          maxHeight: maxHeight,
          maxWidth: maxWidth,
          controller: widget.controller,
          candlesHighPrice: candlesHighPrice,
          candlesLowPrice: candlesLowPrice,
          viewPort: widget.viewPort,
          onCrosshairXChange: widget.onCrosshairXChange,
          priceScale: priceScale,
          onPriceScaleToggle: onPriceScaleToggle,
          builder: (
            BuildContext context,
            double newHigh,
            double newLow,
            double? crosshairY,
            bool isPriceScaled,
          ) {
            return Stack(
              children: [
                ValueAxis(
                  low: newLow,
                  high: newHigh,
                  width: maxWidth,
                  crosshairY: crosshairY,
                  chartHeight: maxHeight,
                  lastCandle: widget.candles[candlesStartIndex],
                  priceScale: priceScale,
                ),
                Positioned(
                  bottom: 0,
                  height: volumeBarsHeight,
                  width: chartWidth,
                  child: VolumeWidget(
                    candles: widget.candles,
                    barWidth: widget.viewPort.candleWidth,
                    index: widget.viewPort.scrollIndex,
                    high: minMax.maxVolume,
                    bearColor: style.volumeBearColor,
                    bullColor: style.volumeBullColor,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  height: maxHeight,
                  width: chartWidth,
                  child: HighLowAnimator(
                    candlesHighPrice: newHigh,
                    candlesLowPrice: newLow,
                    diableAnimation: isPriceScaled,
                    builder: (BuildContext context, double high, double low) {
                      final highLinePrice = widget.openingPriceHigh;
                      final lowLinePrice = widget.openingPriceLow;
                      return Stack(
                        children: [
                          CandleStickWidget(
                            candles: widget.candles,
                            candleWidth: widget.viewPort.candleWidth,
                            index: widget.viewPort.scrollIndex,
                            high: high,
                            low: low,
                            bearColor: style.candleBearColor,
                            bullColor: style.candleBullColor,
                            priceScale: priceScale,
                          ),
                          if (widget.vwap != null)
                            Positioned.fill(
                              child: VwapLine(
                                vwap: widget.vwap!,
                                scrollIndex: widget.viewPort.scrollIndex,
                                candleWidth: widget.viewPort.candleWidth,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                              ),
                            ),
                          if (widget.vwapUpper != null)
                            Positioned.fill(
                              child: VwapLine(
                                vwap: widget.vwapUpper!,
                                scrollIndex: widget.viewPort.scrollIndex,
                                candleWidth: widget.viewPort.candleWidth,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: Colors.black,
                              ),
                            ),
                          if (widget.vwapLower != null)
                            Positioned.fill(
                              child: VwapLine(
                                vwap: widget.vwapLower!,
                                scrollIndex: widget.viewPort.scrollIndex,
                                candleWidth: widget.viewPort.candleWidth,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: Colors.black,
                              ),
                            ),
                          if (widget.vwapOuterUpper != null)
                            Positioned.fill(
                              child: VwapLine(
                                vwap: widget.vwapOuterUpper!,
                                scrollIndex: widget.viewPort.scrollIndex,
                                candleWidth: widget.viewPort.candleWidth,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: Colors.black,
                              ),
                            ),
                          if (widget.vwapOuterLower != null)
                            Positioned.fill(
                              child: VwapLine(
                                vwap: widget.vwapOuterLower!,
                                scrollIndex: widget.viewPort.scrollIndex,
                                candleWidth: widget.viewPort.candleWidth,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: Colors.black,
                              ),
                            ),
                          if (highLinePrice != null)
                            Positioned.fill(
                              child: HorizontalPriceLine(
                                price: highLinePrice,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: widget.openingPriceHighColor,
                              ),
                            ),
                          if (lowLinePrice != null)
                            Positioned.fill(
                              child: HorizontalPriceLine(
                                price: lowLinePrice,
                                high: high,
                                low: low,
                                priceScale: priceScale,
                                color: widget.openingPriceLowColor,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
