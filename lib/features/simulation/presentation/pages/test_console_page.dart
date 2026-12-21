import 'package:flutter/material.dart';

import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/status_badge.dart';
import '../../../parking/application/parking_controller.dart';
import '../../../parking/domain/booking.dart';

/// Demonstration & Appendix C acceptance-test console for S7-1200 PLC
/// authorization, sensor fault handling, and concurrent booking validation.
class TestConsolePage extends StatelessWidget {
  const TestConsolePage({super.key, required this.controller});

  final ParkingController controller;

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);
    final checkedIn =
        controller.activeBooking?.status == BookingStatus.checkedIn;
    final events = controller.events;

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
                    Icon(Icons.nfc_rounded, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'RFID & Bollard Simulation',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: 'S7-1200 Mock',
                      backgroundColor: colors.surfaceContainerHighest,
                      foregroundColor: colors.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final res = await controller.simulateCardScan(
                          matchingCard: true,
                        );
                        if (context.mounted) {
                          _showSnackBar(context, res.message);
                        }
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Scan matching card'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final res = await controller.simulateCardScan(
                          matchingCard: false,
                        );
                        if (context.mounted) {
                          _showSnackBar(context, res.message);
                        }
                      },
                      icon: const Icon(Icons.block_rounded),
                      label: const Text('Scan wrong card'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final err = await controller.simulateDeparture();
                        if (context.mounted) {
                          _showSnackBar(context, err ?? 'Departure recorded.');
                        }
                      },
                      icon: const Icon(Icons.directions_car_outlined),
                      label: const Text('Simulate departure'),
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
                    Icon(Icons.science_outlined, color: colors.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Appendix C Acceptance Tests',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: controller.toggleSensorConnection,
                      icon: Icon(
                        controller.sensorsConnected
                            ? Icons.wifi_off_rounded
                            : Icons.wifi_rounded,
                      ),
                      label: Text(
                        controller.sensorsConnected
                            ? 'Disconnect sensors (15 s test)'
                            : 'Reconnect sensors',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => controller.advanceDemoTime(
                        checkedIn
                            ? const Duration(hours: 2)
                            : const Duration(minutes: 15),
                      ),
                      icon: const Icon(Icons.fast_forward_rounded),
                      label: Text(
                        checkedIn ? 'Skip 2 hours (overrun)' : 'Skip 15 min (expiry)',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        final accepted = controller.simulateStalePlcMessage();
                        _showSnackBar(
                          context,
                          accepted
                              ? 'Stale PLC message accepted (unexpected).'
                              : 'Stale PLC message rejected (>15 s old).',
                        );
                      },
                      icon: const Icon(Icons.history_toggle_off_rounded),
                      label: const Text('Send stale PLC message'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        final approved = await controller
                            .runDoubleBookingAcceptanceTest('A1');
                        if (context.mounted) {
                          _showSnackBar(
                            context,
                            '20 concurrent requests on A1 → $approved approved.',
                          );
                        }
                      },
                      icon: const Icon(Icons.bolt_rounded),
                      label: const Text('Run 20x double-booking test (A1)'),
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
                    Icon(Icons.receipt_long_rounded, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Traceable Event Log',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: '${events.length} events',
                      backgroundColor: colors.surfaceContainerHighest,
                      foregroundColor: colors.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (events.isEmpty)
                  Text(
                    'No events recorded yet. Reserve a bay or run an acceptance test above.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  for (final event in events.take(25)) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: event.isError
                            ? statusColors.offlineContainer
                            : statusColors.availableContainer,
                        child: Icon(
                          event.isError
                              ? Icons.warning_amber_rounded
                              : Icons.check_rounded,
                          size: 16,
                          color: event.isError
                              ? statusColors.onOfflineContainer
                              : statusColors.onAvailableContainer,
                        ),
                      ),
                      title: Text(
                        event.summary,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${event.id} • ${TimeOfDay.fromDateTime(event.timestamp).format(context)}'
                        '${event.bayId != null ? ' • Bay ${event.bayId}' : ''}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
