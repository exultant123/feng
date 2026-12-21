import 'package:flutter/material.dart';

/// Seasonal monthly distribution weights for Izmir PV generation (sum = 1.0).
const List<double> _izmirMonthlyWeights = [
  0.048, // Jan
  0.056, // Feb
  0.080, // Mar
  0.095, // Apr
  0.114, // May
  0.125, // Jun
  0.132, // Jul
  0.122, // Aug
  0.098, // Sep
  0.072, // Oct
  0.052, // Nov
  0.044, // Dec
];

const List<String> _monthLabels = [
  'J',
  'F',
  'M',
  'A',
  'M',
  'J',
  'J',
  'A',
  'S',
  'O',
  'N',
  'D',
];

/// Compact monthly solar production bar chart for the selected scenario.
class MonthlySolarChart extends StatelessWidget {
  const MonthlySolarChart({
    super.key,
    required this.annualMwh,
    required this.barColor,
    required this.trackColor,
  });

  final double annualMwh;
  final Color barColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxWeight = _izmirMonthlyWeights.reduce((a, b) => a > b ? a : b);
    final peakMonthMwh = annualMwh * maxWeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Estimated Monthly Output (Izmir profile)',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Peak ~${peakMonthMwh.toStringAsFixed(1)} MWh',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < _izmirMonthlyWeights.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: _izmirMonthlyWeights[i] / maxWeight,
                            widthFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _monthLabels[i],
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
