import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'admin_stage2_widgets.dart';

class AdminEvolutionChart extends StatefulWidget {
  const AdminEvolutionChart(this.charts, {super.key, this.daily = const {}});
  final Map charts, daily;

  @override
  State<AdminEvolutionChart> createState() => _AdminEvolutionChartState();
}

class _AdminEvolutionChartState extends State<AdminEvolutionChart> {
  static const series = {
    'registrationTimeline': 'Registros',
    'activityTimeline': 'Actividad',
    'matchTimeline': 'Matches confirmados',
    'messages': 'Mensajes',
  };

  String? selectedMonth;

  @override
  Widget build(BuildContext context) {
    List<Map<String, int>> read(Map source, RegExp pattern) => [
      for (final key in series.keys)
        {
          for (final row in adminRows(source[key]))
            if (row['label'] is String && pattern.hasMatch(row['label']))
              row['label'] as String: (row['count'] as num).toInt(),
        },
    ];
    List<String> available(List<Map<String, int>> counts) =>
        counts.expand((values) => values.keys).toSet().toList()..sort();
    final monthly = read(widget.charts, RegExp(r'^\d{4}-(0[1-9]|1[0-2])$'));
    final daily = read(widget.daily, RegExp(r'^\d{4}-\d{2}-\d{2}$'));
    final useDays =
        available(monthly).length < 3 && available(daily).isNotEmpty;
    final counts = useDays ? daily : monthly;
    final recorded = available(counts);
    if (recorded.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Text('Sin datos temporales registrados.'),
      );
    }
    final last = DateTime.parse(
      useDays ? recorded.last : '${recorded.last}-01',
    );
    final months = [
      for (var offset = useDays ? 20 : 11; offset >= 0; offset--)
        if (useDays)
          adminDateInput(DateTime(last.year, last.month, last.day - offset))
        else
          adminDateInput(DateTime(last.year, last.month - offset))
              .substring(0, 7),
    ].where((month) => month.compareTo(recorded.first) >= 0).toList();
    final values = [
      for (final countsByMonth in counts)
        [for (final month in months) countsByMonth[month] ?? 0],
    ];
    final colors = adminGraphColors(context);
    final active = months.contains(selectedMonth)
        ? months.indexOf(selectedMonth!)
        : months.length - 1;
    final period = months[active];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          useDays ? 'Cantidad por día · hora de Bolivia' : 'Cantidad por mes',
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final painter = _AreaPainter(
              months: months,
              values: values,
              colors: colors,
              ink: Theme.of(context).colorScheme.onSurface,
              active: active,
            );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (event) {
                final plotWidth =
                    constraints.maxWidth -
                    _AreaPainter.left -
                    _AreaPainter.right;
                if (plotWidth <= 0) return;
                final fraction =
                    (event.localPosition.dx - _AreaPainter.left) / plotWidth;
                final index = (fraction * (months.length - 1)).round().clamp(
                  0,
                  months.length - 1,
                );
                setState(() => selectedMonth = months[index]);
              },
              child: CustomPaint(
                key: const ValueKey('admin-evolution-area'),
                size: Size(
                  constraints.maxWidth,
                  constraints.maxWidth < 480 ? 220 : 258,
                ),
                painter: painter,
              ),
            );
          },
        ),
        Text(
          'Período: ${useDays ? '${period.substring(8)}/${period.substring(5, 7)}' : period.substring(5)}/${period.substring(0, 4)}',
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 18,
          runSpacing: 8,
          children: [
            for (final (index, label) in series.values.indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: const Size(24, 12),
                    painter: _SeriesSwatch(index, colors[index]),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: Text('$label · ${values[index][active]}')),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

void _paintSeriesLine(Canvas canvas, Path line, Color color, int series) {
  const dashes = [0.0, 8.0, 2.0, 4.0];
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.5;
  final dash = dashes[series];
  if (dash == 0) {
    canvas.drawPath(line, paint);
    return;
  }
  for (final metric in line.computeMetrics()) {
    for (var offset = 0.0; offset < metric.length; offset += dash + 4) {
      canvas.drawPath(
        metric.extractPath(offset, math.min(offset + dash, metric.length)),
        paint,
      );
    }
  }
}

class _SeriesSwatch extends CustomPainter {
  const _SeriesSwatch(this.series, this.color);

  final int series;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path()
      ..moveTo(2, size.height / 2)
      ..lineTo(size.width - 2, size.height / 2);
    _paintSeriesLine(canvas, line, color, series);
  }

  @override
  bool shouldRepaint(covariant _SeriesSwatch oldDelegate) =>
      oldDelegate.color != color || oldDelegate.series != series;
}

class _AreaPainter extends CustomPainter {
  const _AreaPainter({
    required this.months,
    required this.values,
    required this.colors,
    required this.ink,
    required this.active,
  });

  static const left = 47.0, right = 23.0;
  final List<String> months;
  final List<List<int>> values;
  final List<Color> colors;
  final Color ink;
  final int active;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 12.0;
    final bottom = size.height - 30;
    final width = size.width - left - right;
    if (width <= 0) return;
    final maximum = values.expand((series) => series).fold(0, math.max);
    final interval = math.max(1, (maximum / 4).ceil());
    final upper = 4 * interval;
    double x(int index) =>
        left + width * (months.length == 1 ? .5 : index / (months.length - 1));
    double y(int count) => bottom - (bottom - top) * count / upper;
    void label(String value, Offset point, {bool centered = false}) {
      final text = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(fontSize: 11, color: ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        point - Offset(centered ? text.width / 2 : text.width, 0),
      );
      text.dispose();
    }

    final grid = Paint()..color = ink.withValues(alpha: .15);
    for (var tick = 0; tick <= upper; tick += interval) {
      final height = y(tick);
      canvas.drawLine(Offset(left, height), Offset(left + width, height), grid);
      label('$tick', Offset(left - 8, height - 7));
    }
    canvas.drawLine(const Offset(left, top), Offset(left, bottom), grid);
    final stride = math.max(1, (46 * (months.length - 1) / width).ceil());
    for (final (index, month) in months.indexed) {
      if (index != months.length - 1 &&
          (index % stride != 0 ||
              months.length - 1 - index < stride && index != 0)) {
        continue;
      }
      label(
        month.length == 10
            ? '${month.substring(8)}/${month.substring(5, 7)}'
            : '${month.substring(5)}/${month.substring(2, 4)}',
        Offset(x(index), bottom + 8),
        centered: true,
      );
    }
    canvas.drawLine(
      Offset(x(active), top),
      Offset(x(active), bottom),
      Paint()..color = ink.withValues(alpha: .35),
    );
    Path seriesPath(List<int> series) {
      final path = Path()..moveTo(x(0), y(series.first));
      for (var month = 1; month < series.length; month++) {
        path.lineTo(x(month), y(series[month]));
      }
      return path;
    }

    final paths = values.map(seriesPath).toList();
    for (final (index, series) in values.indexed) {
      final area = Path.from(paths[index])
        ..lineTo(x(series.length - 1), bottom)
        ..lineTo(x(0), bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors[index].withValues(alpha: .34),
              colors[index].withValues(alpha: .03),
            ],
          ).createShader(Rect.fromLTRB(left, top, left + width, bottom)),
      );
    }
    for (final (index, series) in values.indexed) {
      final color = colors[index];
      _paintSeriesLine(canvas, paths[index], color, index);
      canvas.drawCircle(
        Offset(x(active), y(series[active])),
        3.5,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter oldDelegate) => true;
}
