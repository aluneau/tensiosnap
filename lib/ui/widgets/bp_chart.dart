import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reading.dart';
import '../format.dart';

/// Series colors, shared with the legend.
class BpColors {
  static const systolic = Color(0xFFE53935);
  static const diastolic = Color(0xFF1E88E5);
  static const pulse = Color(0xFF43A047);
  static const normalRef = Color(0xFF66BB6A);
  static const highRef = Color(0xFFFFA726);
}

const _msPerDay = 86400000.0;

double _x(DateTime t) => t.millisecondsSinceEpoch / _msPerDay;

/// Line chart of SYS / DIA / PULSE over time with 120/80 and 140/90
/// reference lines. [readings] may be in any order.
class BpChart extends StatelessWidget {
  const BpChart({super.key, required this.readings, this.height = 260});

  final List<Reading> readings;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: height, child: _chart(context, l10n)),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          children: [
            _LegendItem(color: BpColors.systolic, label: l10n.systolic),
            _LegendItem(color: BpColors.diastolic, label: l10n.diastolic),
            _LegendItem(color: BpColors.pulse, label: l10n.pulse),
          ],
        ),
      ],
    );
  }

  Widget _chart(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final locale = localeTag(context);
    final sorted = [...readings]
      ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    if (sorted.isEmpty) return const SizedBox.shrink();

    final xs = sorted.map((r) => _x(r.takenAt)).toList();
    var minX = xs.first;
    var maxX = xs.last;
    if (maxX - minX < 1) {
      // Single reading (or all on the same day): give the chart some width.
      final mid = (minX + maxX) / 2;
      minX = mid - 0.5;
      maxX = mid + 0.5;
    }
    final span = maxX - minX;

    final values = sorted.expand((r) => [r.systolic, r.diastolic, r.pulse]);
    final minY =
        ((math.min(values.reduce(math.min), 60) - 10) / 10).floor() * 10.0;
    final maxY =
        ((math.max(values.reduce(math.max), 150) + 10) / 10).ceil() * 10.0;

    final dateFormat = span <= 2
        ? DateFormat.Md(locale).add_Hm()
        : DateFormat.Md(locale);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final refLabelStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );

    LineChartBarData series(Color color, int Function(Reading) value) =>
        LineChartBarData(
          spots: [
            for (var i = 0; i < sorted.length; i++)
              FlSpot(xs[i], value(sorted[i]).toDouble()),
          ],
          color: color,
          barWidth: 2.5,
          isCurved: false,
          dotData: FlDotData(show: sorted.length <= 60),
        );

    HorizontalLine refLine(
      double y,
      Color color,
      String name,
      Alignment alignment,
    ) => HorizontalLine(
      y: y,
      color: color,
      strokeWidth: 1.5,
      dashArray: const [6, 4],
      label: HorizontalLineLabel(
        show: true,
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        style: refLabelStyle?.copyWith(color: color),
        labelResolver: (line) => '$name ${line.y.toInt()}',
      ),
    );

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        lineBarsData: [
          series(BpColors.systolic, (r) => r.systolic),
          series(BpColors.diastolic, (r) => r.diastolic),
          series(BpColors.pulse, (r) => r.pulse),
        ],
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            refLine(140, BpColors.highRef, l10n.refHigh, Alignment.topRight),
            refLine(
              120,
              BpColors.normalRef,
              l10n.refNormal,
              Alignment.topRight,
            ),
            refLine(90, BpColors.highRef, l10n.refHigh, Alignment.topRight),
            refLine(
              80,
              BpColors.normalRef,
              l10n.refNormal,
              Alignment.bottomRight,
            ),
          ],
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (_) => FlLine(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            strokeWidth: 0.5,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 20,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(value.toInt().toString(), style: axisStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: span <= 2 ? 40 : 28,
              interval: span / 3,
              minIncluded: false,
              maxIncluded: false,
              getTitlesWidget: (value, meta) {
                final dt = DateTime.fromMillisecondsSinceEpoch(
                  (value * _msPerDay).round(),
                );
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    dateFormat.format(dt).replaceFirst(' ', '\n'),
                    style: axisStyle,
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => theme.colorScheme.surfaceContainerHighest,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  s.y.toInt().toString(),
                  TextStyle(color: s.bar.color, fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
