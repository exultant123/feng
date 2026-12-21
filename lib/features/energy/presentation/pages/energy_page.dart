import 'package:flutter/material.dart';

import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/status_badge.dart';
import '../../application/energy_controller.dart';
import '../../domain/rainwater_status.dart';
import '../../domain/solar_scenario.dart';
import '../widgets/solar_chart.dart';

/// Displays simulated solar energy scenarios (Appendix A) and rainwater
/// harvesting tank monitoring (Appendix B) for the Güzelbahçe Campus.
class EnergyPage extends StatelessWidget {
  const EnergyPage({super.key, required this.controller});

  final EnergyController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);
    final scenario = controller.selectedScenario;
    final rainwater = controller.rainwater;

    final (String tankBadge, Color tankBg, Color tankFg) =
        rainwater.isOverflowRisk
            ? (
                'Overflow Risk',
                statusColors.offlineContainer,
                statusColors.onOfflineContainer,
              )
            : rainwater.isLowLevel
                ? (
                    'Low Level Alert',
                    statusColors.solarContainer,
                    statusColors.onSolarContainer,
                  )
                : (
                    'Normal Level',
                    statusColors.waterContainer,
                    statusColors.onWaterContainer,
                  );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wb_sunny_rounded,
                      color: statusColors.solarAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Campus Solar Generation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: 'Simulated Data',
                      backgroundColor: statusColors.solarContainer,
                      foregroundColor: statusColors.onSolarContainer,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: [
                      for (var i = 0; i < controller.scenarios.length; i++)
                        ButtonSegment<int>(
                          value: i,
                          label: Text(
                            '${controller.scenarios[i].code}: ${controller.scenarios[i].dcCapacityKwp.toStringAsFixed(0)} kWp',
                          ),
                        ),
                    ],
                    selected: {controller.selectedScenarioIndex},
                    onSelectionChanged: (selection) =>
                        controller.selectScenario(selection.first),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${scenario.annualOutputMwh.toStringAsFixed(1)} MWh',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '/ year (${scenario.name})',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Range: ${scenario.lowOutputMwh.toStringAsFixed(0)}–${scenario.highOutputMwh.toStringAsFixed(0)} MWh • '
                  '${scenario.roofPanels} roof + ${scenario.carportPanels} carport panels (550 Wp)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                MonthlySolarChart(
                  annualMwh: scenario.annualOutputMwh,
                  barColor: statusColors.solarAccent,
                  trackColor: colors.surfaceContainerHighest,
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _EnergyStat(
                        label: 'Avg. Daily Solar',
                        value:
                            '${scenario.averageDailyKwh.toStringAsFixed(0)} kWh',
                      ),
                    ),
                    Expanded(
                      child: _EnergyStat(
                        label: '10-Bay Parking Load',
                        value:
                            '${SolarScenario.parkingDailyLoadKwh.toStringAsFixed(2)} kWh/day',
                      ),
                    ),
                    Expanded(
                      child: _EnergyStat(
                        label: 'Grid Backup',
                        value: 'Night / Low PV',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.water_drop_rounded,
                      color: statusColors.waterAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Canopy Rainwater Tank',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: tankBadge,
                      backgroundColor: tankBg,
                      foregroundColor: tankFg,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Supporting study (Appendix B • 330 m² canopy • 700 mm/yr Izmir avg.)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<double>(
                    segments: [
                      for (final size in RainwaterStatus.tankSizeOptions)
                        ButtonSegment<double>(
                          value: size,
                          label: Text('${size.toStringAsFixed(0)} m³ Tank'),
                        ),
                    ],
                    selected: {rainwater.tankCapacityCubicMeters},
                    onSelectionChanged: (selection) =>
                        controller.selectTankCapacity(selection.first),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(rainwater.fillRatio * 100).toStringAsFixed(0)}% Full',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: statusColors.onWaterContainer,
                      ),
                    ),
                    Text(
                      '${rainwater.currentVolumeCubicMeters.toStringAsFixed(1)} / '
                      '${rainwater.tankCapacityCubicMeters.toStringAsFixed(0)} m³',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 14,
                    value: rainwater.fillRatio,
                    color: rainwater.isOverflowRisk
                        ? colors.error
                        : statusColors.waterAccent,
                    backgroundColor: statusColors.waterContainer,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Simulate tank level (for irrigation / overflow demo):',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Slider(
                  value: rainwater.fillRatio,
                  onChanged: controller.setSimulatedWaterLevel,
                ),
                Text(
                  'Theoretical annual collection: '
                  '~${rainwater.theoreticalAnnualYieldCubicMeters.toStringAsFixed(0)} m³/year (non-drinking irrigation use)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EnergyStat extends StatelessWidget {
  const _EnergyStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
