import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

TextPainter _tp(
  String t, {
  double size = 10,
  Color color = AppColors.muted,
  FontWeight weight = FontWeight.w500,
}) => TextPainter(
  text: TextSpan(
    text: t,
    style: AppFonts.body(size: size, color: color, weight: weight),
  ),
  textDirection: TextDirection.ltr,
)..layout();

void _text(
  Canvas c,
  String t,
  Offset at, {
  double size = 10,
  Color color = AppColors.muted,
  FontWeight weight = FontWeight.w500,
  double anchor = .5, // 0 = trái, .5 = giữa, 1 = phải
}) {
  final tp = _tp(t, size: size, color: color, weight: weight);
  tp.paint(c, Offset(at.dx - tp.width * anchor, at.dy - tp.height / 2));
}

/// Dải biểu giá 24 ô (mỗi ô 1 giờ) + nhãn 0h/6h/12h/18h/24h.
class TariffStrip extends StatelessWidget {
  const TariffStrip({
    super.key,
    this.height = 30,
    this.highlightHour,
    this.tariffs,
  });

  final double height;
  final int? highlightHour;
  final List<Map<String, dynamic>>? tariffs;

  Color _tierColor(int h) {
    if (tariffs != null && h < tariffs!.length) {
      final tier = tariffs![h]['tariff_tier']?.toString().toUpperCase();
      if (tier != null) {
        if (tier.contains('OFF')) return AppColors.offPeak;
        if (tier.contains('PEAK')) return AppColors.peak;
        return AppColors.normal;
      }
    }
    // Chưa có biểu giá từ máy chủ: ô trung tính, không đoán khung giờ.
    return AppColors.border;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      label: tariffs == null
          ? l10n.chartNoTariffSemantics
          : l10n.chartTariffSemantics,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: height,
              child: Row(
                children: [
                  for (var h = 0; h < 24; h++) ...[
                    if (h > 0) const SizedBox(width: 2),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: _tierColor(h),
                          border: h == highlightHour
                              ? Border.all(color: AppColors.navy, width: 2)
                              : null,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final l in ['0h', '6h', '12h', '18h', '24h'])
                Text(l, style: AppFonts.body(size: 11, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

Color tariffBandColor(TariffBand band) => switch (band) {
  TariffBand.offPeak => AppColors.success,
  TariffBand.normal => AppColors.blue,
  TariffBand.peak => AppColors.warning,
};

String formatAxisHour(double hour) {
  final totalMinutes = (hour * 60).round();
  final wrapped = ((totalMinutes % 1440) + 1440) % 1440;
  final hh = (wrapped ~/ 60).toString().padLeft(2, '0');
  final mm = (wrapped % 60).toString().padLeft(2, '0');
  return '$hh:$mm';
}

class SlotScheduleChart extends StatelessWidget {
  const SlotScheduleChart({
    super.key,
    required this.slots,
    this.from = 8,
    this.to = 17.5,
    this.maxKw = 11,
    this.height = 176,
    this.highlightUntil,
    this.tariffBands = const [],
    this.graceStartHour,
    this.graceEndHour,
    this.showParkedTint = true,
    this.showLegend = true,
  });
  final List<ScheduleSlot> slots;
  final double from;
  final double to;
  final double maxKw;
  final double height;
  final double? highlightUntil;
  final List<TariffWindow> tariffBands;
  final double? graceStartHour;
  final double? graceEndHour;
  final bool showParkedTint;
  final bool showLegend;

  static List<double> computeHourTicks(double from, double to) {
    final span = math.max(0.25, to - from);
    final step = span <= 5.5
        ? 1
        : span <= 11
        ? 2
        : span <= 18
        ? 3
        : 4;
    final first = from.ceil();
    final ticks = <double>[];
    for (var hr = first; hr <= to + 1e-6; hr += step) {
      ticks.add(hr.toDouble());
    }
    if (ticks.isEmpty || (ticks.first - from) >= step * 0.65) {
      ticks.insert(0, from);
    }
    if (ticks.length < 2) {
      if ((to - ticks.last).abs() > 1e-6) {
        ticks.add(to);
      } else if ((ticks.first - from).abs() > 1e-6) {
        ticks.insert(0, from);
      }
    }
    return ticks;
  }

  bool get _hasGrace =>
      graceStartHour != null &&
      graceEndHour != null &&
      graceEndHour! > graceStartHour!;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ticks = computeHourTicks(from, to);
    final tickLabels = ticks.map(formatAxisHour).join(', ');
    return Semantics(
      label: l10n.chartSlotScheduleSemantics(tickLabels),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: CustomPaint(
              size: Size.infinite,
              painter: _SlotPainter(this),
            ),
          ),
          if (showLegend && (tariffBands.isNotEmpty || _hasGrace)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if (tariffBands.any((b) => b.band == TariffBand.offPeak))
                  _ChartLegendItem(
                    color: AppColors.success,
                    label: l10n.tariffOffPeak,
                  ),
                if (tariffBands.any((b) => b.band == TariffBand.normal))
                  _ChartLegendItem(
                    color: AppColors.blue,
                    label: l10n.tariffNormal,
                  ),
                if (tariffBands.any((b) => b.band == TariffBand.peak))
                  _ChartLegendItem(
                    color: AppColors.warning,
                    label: l10n.tariffPeak,
                  ),
                if (_hasGrace)
                  _ChartLegendItem(
                    color: AppColors.success,
                    label: l10n.chartFreeGraceLegend,
                    striped: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ChartLegendItem extends StatelessWidget {
  const _ChartLegendItem({
    required this.color,
    required this.label,
    this.striped = false,
  });

  final Color color;
  final String label;
  final bool striped;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (striped)
        SizedBox(
          width: 14,
          height: 10,
          child: CustomPaint(painter: _MiniStripePainter(color)),
        )
      else
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      const SizedBox(width: 5),
      Text(label, style: AppFonts.body(size: 11, color: AppColors.muted)),
    ],
  );
}

class _MiniStripePainter extends CustomPainter {
  const _MiniStripePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2.5),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.successBg);
    final p = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 1.3;
    for (var x = -size.height; x < size.width + size.height; x += 4.5) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(_MiniStripePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SlotPainter extends CustomPainter {
  _SlotPainter(this.c);
  final SlotScheduleChart c;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0, right = 8.0, bottom = 38.0, top = 22.0;
    final w = math.max(1.0, size.width - left - right);
    final h = math.max(1.0, size.height - bottom - top);
    final span = math.max(0.25, c.to - c.from);
    double x(double hour) => left + (hour - c.from) / span * w;
    double y(double kw) => top + h - (kw / math.max(0.1, c.maxKw)) * h;

    if (c.showParkedTint) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, w, h),
          const Radius.circular(8),
        ),
        Paint()..color = AppColors.sky100.withValues(alpha: 0.72),
      );
    }

    if (c.graceStartHour != null &&
        c.graceEndHour != null &&
        c.graceEndHour! > c.graceStartHour!) {
      final ga = math.max(c.from, c.graceStartHour!);
      final gb = math.min(c.to, c.graceEndHour!);
      if (gb > ga) {
        final gx1 = x(ga);
        final gx2 = x(gb);
        final graceRect = Rect.fromLTRB(gx1, top, gx2, top + h);
        canvas.save();
        canvas.clipRect(graceRect);
        canvas.drawRect(
          graceRect,
          Paint()..color = AppColors.successBg.withValues(alpha: 0.85),
        );
        final stripe = Paint()
          ..color = AppColors.success.withValues(alpha: 0.34)
          ..strokeWidth = 1.4;
        for (var dx = gx1 - h; dx < gx2 + h; dx += 7) {
          canvas.drawLine(Offset(dx, top + h), Offset(dx + h, top), stripe);
        }
        canvas.restore();
        canvas.drawLine(
          Offset(gx2, top),
          Offset(gx2, top + h),
          Paint()
            ..color = AppColors.success.withValues(alpha: 0.5)
            ..strokeWidth = 1.0,
        );
      }
    }

    final grid = Paint()..color = Colors.white.withValues(alpha: 0.85);
    for (final v in [c.maxKw / 2, c.maxKw]) {
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), grid);
      _text(
        canvas,
        vnDec(v, v % 1 == 0 ? 0 : 1),
        Offset(left - 6, y(v)),
        anchor: 1,
        size: 10,
      );
    }
    _text(
      canvas,
      'kW',
      Offset(left - 6, 7),
      anchor: 1,
      size: 9,
      color: AppColors.muted,
    );
    canvas.drawLine(
      Offset(left, top + h),
      Offset(left + w, top + h),
      Paint()..color = AppColors.axis,
    );

    final slotW = w / (span * 4);
    final barW = math.max(3.0, math.min(slotW - 2.0, 26.0));
    for (final s in c.slots) {
      final locked = c.highlightUntil != null && s.start < c.highlightUntil!;
      final center = x(s.start) + slotW / 2;
      final barTop = y(s.kw).clamp(top, top + h);
      final barH = math.max(2.0, top + h - barTop);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(center - barW / 2, barTop, barW, barH),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        Paint()..color = locked ? AppColors.blue800 : AppColors.blue,
      );
    }

    if (c.tariffBands.isNotEmpty) {
      final bandY = top + h + 6;
      for (final win in c.tariffBands) {
        final a = math.max(win.start, c.from), b = math.min(win.end, c.to);
        if (b <= a) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x(a) + 0.5, bandY, x(b) - 0.5, bandY + 8),
            const Radius.circular(3),
          ),
          Paint()..color = tariffBandColor(win.band),
        );
      }
    }

    final ticks = SlotScheduleChart.computeHourTicks(c.from, c.to);
    final tickY = size.height - 9;
    for (var i = 0; i < ticks.length; i++) {
      final hr = ticks[i];
      final tx = x(hr);
      final anchor = i == 0 && (tx - left) < 18
          ? 0.0
          : i == ticks.length - 1 && (left + w - tx) < 18
          ? 1.0
          : 0.5;
      _text(
        canvas,
        formatAxisHour(hr),
        Offset(tx, tickY),
        anchor: anchor,
        size: 10,
      );
    }
  }

  @override
  bool shouldRepaint(_SlotPainter old) => true;
}

class MiniTimelineBar extends StatelessWidget {
  const MiniTimelineBar({
    super.key,
    required this.arrivalHour,
    required this.departureHour,
    required this.chargeStartHour,
    required this.chargeEndHour,
    this.tariffBands = const [],
    this.available = true,
  });

  final double arrivalHour;
  final double departureHour;
  final double? chargeStartHour;
  final double? chargeEndHour;
  final List<TariffWindow> tariffBands;
  final bool available;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 16,
          child: CustomPaint(
            size: Size.infinite,
            painter: _MiniTimelinePainter(this),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatAxisHour(arrivalHour),
              style: AppFonts.body(size: 10, color: AppColors.muted),
            ),
            Text(
              formatAxisHour(departureHour),
              style: AppFonts.body(size: 10, color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniTimelinePainter extends CustomPainter {
  _MiniTimelinePainter(this.bar);
  final MiniTimelineBar bar;

  @override
  void paint(Canvas canvas, Size size) {
    final span = math.max(0.25, bar.departureHour - bar.arrivalHour);
    double x(double hr) =>
        ((hr - bar.arrivalHour) / span).clamp(0.0, 1.0) * size.width;
    final trackRect = Rect.fromLTWH(0, 8, size.width, 7);
    final trackRRect = RRect.fromRectAndRadius(
      trackRect,
      const Radius.circular(4),
    );
    canvas.drawRRect(trackRRect, Paint()..color = AppColors.border);
    if (bar.tariffBands.isNotEmpty) {
      canvas.save();
      canvas.clipRRect(trackRRect);
      for (final win in bar.tariffBands) {
        final a = math.max(win.start, bar.arrivalHour);
        final b = math.min(win.end, bar.departureHour);
        if (b <= a) continue;
        canvas.drawRect(
          Rect.fromLTRB(x(a), trackRect.top, x(b), trackRect.bottom),
          Paint()..color = tariffBandColor(win.band).withValues(alpha: 0.45),
        );
      }
      canvas.restore();
    }
    final cs = bar.chargeStartHour;
    final ce = bar.chargeEndHour;
    if (cs != null && ce != null && ce > cs) {
      final cx1 = x(cs);
      final cx2 = math.max(cx1 + 6, x(ce));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(cx1, 1, math.min(size.width, cx2), 11),
          const Radius.circular(4),
        ),
        Paint()..color = bar.available ? AppColors.blue : AppColors.chartGrey,
      );
      final gx2 = x(math.min(bar.departureHour, ce + 0.25));
      if (gx2 > cx2 + 1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(cx2 + 1, 3, gx2, 10),
            const Radius.circular(2),
          ),
          Paint()..color = AppColors.success.withValues(alpha: 0.45),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MiniTimelinePainter oldDelegate) => true;
}

/// Một chuỗi số cho biểu đồ đường.
class LineSeries {
  const LineSeries(
    this.values, {
    required this.color,
    this.label = '',
    this.dashed = false,
    this.startIndex = 0,
    this.area = false,
    this.dots = false,
  });
  final List<double> values;
  final Color color;
  final String label;
  final bool dashed;
  final int startIndex;
  final bool area;
  final bool dots;
}

/// Biểu đồ đường tổng quát (hỗ trợ trục log, đường ngưỡng).
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.series,
    required this.xLabels,
    this.height = 200,
    this.maxY,
    this.minY = 0,
    this.log = false,
    this.yTicks,
    this.threshold,
    this.thresholdLabel,
    this.yFormat,
    this.semantics,
    this.dividerAt,
    this.dividerLabel,
  });
  final List<LineSeries> series;
  final List<String> xLabels;
  final double height;
  final double? maxY;
  final double minY;
  final bool log;
  final List<double>? yTicks;
  final double? threshold;
  final String? thresholdLabel;
  final String Function(double)? yFormat;
  final String? semantics;
  final double? dividerAt;
  final String? dividerLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantics ?? context.l10n.chartLineDefaultSemantics,
    child: SizedBox(
      height: height,
      child: CustomPaint(size: Size.infinite, painter: _LinePainter(this)),
    ),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.c);
  final LineChart c;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, bottom = 22.0, top = 12.0, right = 8.0;
    final w = size.width - left - right;
    final h = size.height - bottom - top;
    final n = c.xLabels.length;
    final maxV =
        c.maxY ??
        c.series.expand((s) => s.values).fold<double>(0, math.max) * 1.1;
    double tr(double v) => c.log ? math.log(math.max(v, 1e-3)) / math.ln10 : v;
    final lo = tr(c.log ? math.max(c.minY, 1e-3) : c.minY), hi = tr(maxV);
    double x(num i) => left + (n <= 1 ? 0 : i / (n - 1) * w);
    double y(double v) => top + h - (tr(v) - lo) / (hi - lo) * h;

    final ticks =
        c.yTicks ??
        [for (var i = 0; i <= 4; i++) c.minY + (maxV - c.minY) * i / 4];
    final grid = Paint()..color = AppColors.grid;
    for (final t in ticks) {
      canvas.drawLine(Offset(left, y(t)), Offset(left + w, y(t)), grid);
      _text(
        canvas,
        c.yFormat?.call(t) ?? vnDec(t, t % 1 == 0 ? 0 : 1),
        Offset(left - 6, y(t)),
        anchor: 1,
      );
    }
    canvas.drawLine(
      Offset(left, top + h),
      Offset(left + w, top + h),
      Paint()..color = AppColors.axis,
    );
    final every = (n / 7).ceil();
    for (var i = 0; i < n; i += every) {
      _text(canvas, c.xLabels[i], Offset(x(i), size.height - 8));
    }

    if (c.dividerAt != null) {
      final dx = x(c.dividerAt!);
      final p = Paint()
        ..color = AppColors.axis
        ..strokeWidth = 1;
      for (var yy = top; yy < top + h; yy += 6) {
        canvas.drawLine(Offset(dx, yy), Offset(dx, yy + 3), p);
      }
      if (c.dividerLabel != null) {
        _text(canvas, c.dividerLabel!, Offset(dx + 4, top + 2), anchor: 0);
      }
    }

    if (c.threshold != null) {
      final ty = y(c.threshold!);
      final p = Paint()
        ..color = AppColors.red
        ..strokeWidth = 1.5;
      for (var xx = left; xx < left + w; xx += 8) {
        canvas.drawLine(
          Offset(xx, ty),
          Offset(math.min(xx + 4, left + w), ty),
          p,
        );
      }
      if (c.thresholdLabel != null) {
        _text(
          canvas,
          c.thresholdLabel!,
          Offset(left + w, ty - 9),
          anchor: 1,
          color: AppColors.red,
          weight: FontWeight.w700,
        );
      }
    }

    for (final s in c.series) {
      final path = Path();
      for (var i = 0; i < s.values.length; i++) {
        final p = Offset(x(i + s.startIndex), y(s.values[i]));
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      if (s.area && s.values.isNotEmpty) {
        final area = Path.from(path)
          ..lineTo(x(s.values.length - 1 + s.startIndex), top + h)
          ..lineTo(x(s.startIndex), top + h)
          ..close();
        canvas.drawPath(area, Paint()..color = s.color.withValues(alpha: .12));
      }
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      if (s.dashed) {
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 10) {
            canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
          }
        }
      } else {
        canvas.drawPath(path, paint);
      }
      if (s.dots) {
        for (var i = 0; i < s.values.length; i++) {
          final p = Offset(x(i + s.startIndex), y(s.values[i]));
          canvas.drawCircle(p, 3.5, Paint()..color = Colors.white);
          canvas.drawCircle(
            p,
            3.5,
            Paint()
              ..color = s.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
