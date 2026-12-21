import 'package:flutter/material.dart';

import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/status_badge.dart';
import '../../application/parking_controller.dart';
import '../../domain/booking.dart';
import '../widgets/campus_blueprint_map.dart';

/// Displays the student's active reservation pass, live countdown timer,
/// arrival directions, and simulated IEU RFID university card.
class BookingPage extends StatelessWidget {
  const BookingPage({
    super.key,
    required this.controller,
    required this.onViewParking,
  });

  final ParkingController controller;
  final VoidCallback onViewParking;

  String _formatCountdown(Duration remaining) {
    final safe = remaining.isNegative ? Duration.zero : remaining;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  Future<void> _handleCancel(BuildContext context) async {
    final error = await controller.cancelActiveBooking();
    if (!context.mounted || error == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _handleCardScan(BuildContext context) async {
    final result = await controller.simulateCardScan(matchingCard: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _handleDeparture(BuildContext context) async {
    final error = await controller.simulateDeparture();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(error ?? 'Departure verified. Bollard raised.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);
    final current = controller.activeBooking;
    final now = controller.now;

    if (current == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.local_parking_rounded,
                size: 48,
                color: colors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'No Active Booking',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                controller.lastNotice ??
                    'Select an available bay on the Güzelbahçe lot map to lock a space for 15 minutes.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onViewParking,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Find an Available Bay'),
              ),
            ],
          ),
        ),
      );
    }

    final isCheckedIn = current.status == BookingStatus.checkedIn;
    final isOverrun = current.isOverrun(now);
    final bayNum = int.tryParse(current.bayId.replaceFirst('A', '')) ?? 1;

    final Duration totalWindow = isCheckedIn
        ? const Duration(hours: 2)
        : const Duration(minutes: 15);
    final DateTime deadline = isCheckedIn
        ? (current.stayEndsAt ?? now)
        : current.arriveBy;
    final Duration remaining = deadline.difference(now);
    final double progress = (remaining.inSeconds / totalWindow.inSeconds)
        .clamp(0.0, 1.0);

    final (String statusLabel, Color badgeBg, Color badgeFg, IconData icon) =
        isOverrun
            ? (
                'Time Overrun',
                statusColors.offlineContainer,
                statusColors.onOfflineContainer,
                Icons.warning_amber_rounded,
              )
            : isCheckedIn
                ? (
                    'Checked In • Bollard Down',
                    statusColors.availableContainer,
                    statusColors.onAvailableContainer,
                    Icons.check_circle_rounded,
                  )
                : (
                    'Awaiting Arrival',
                    statusColors.reservedContainer,
                    statusColors.onReservedContainer,
                    Icons.lock_clock_rounded,
                  );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        current.bayId,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusBadge(
                            label: statusLabel,
                            icon: icon,
                            backgroundColor: badgeBg,
                            foregroundColor: badgeFg,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Booking ID: ${current.id}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  isCheckedIn
                      ? (isOverrun
                          ? 'PARKING TIME EXCEEDED'
                          : 'REMAINING STAY TIME')
                      : 'ARRIVAL WINDOW REMAINING',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: isOverrun
                        ? statusColors.onOfflineContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _formatCountdown(remaining),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: isOverrun
                            ? statusColors.onOfflineContainer
                            : colors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'until ${TimeOfDay.fromDateTime(deadline).format(context)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: isOverrun ? 1.0 : progress,
                    color: isOverrun ? colors.error : colors.primary,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.directions_rounded,
                        size: 20,
                        color: colors.secondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          directionTextForCampusBay(bayNum),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isOverrun) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColors.offlineContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: statusColors.onOfflineContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Safety interlock active: the hydraulic bollard stays lowered while your vehicle is detected over the bay.',
                            style: TextStyle(
                              color: statusColors.onOfflineContainer,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _DigitalUniversityCard(
          studentId: current.studentId,
          cardUid: current.cardUid,
          bayId: current.bayId,
          isCheckedIn: isCheckedIn,
        ),
        const SizedBox(height: 16),
        if (!isCheckedIn)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _handleCancel(context),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Cancel Booking'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _handleCardScan(context),
                  icon: const Icon(Icons.nfc_rounded),
                  label: const Text('Simulate Card Scan'),
                ),
              ),
            ],
          )
        else
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _handleDeparture(context),
              icon: const Icon(Icons.directions_car_outlined),
              label: const Text('Simulate Vehicle Departure'),
            ),
          ),
      ],
    );
  }
}

class _DigitalUniversityCard extends StatelessWidget {
  const _DigitalUniversityCard({
    required this.studentId,
    required this.cardUid,
    required this.bayId,
    required this.isCheckedIn,
  });

  final String studentId;
  final String cardUid;
  final String bayId;
  final bool isCheckedIn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.primary,
            Color.lerp(colors.primary, colors.secondary, 0.25)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school_rounded, color: colors.onPrimary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'IZMIR UNIVERSITY OF ECONOMICS',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              Icon(Icons.contactless_rounded, color: colors.onPrimary),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            cardUid,
            style: TextStyle(
              color: colors.onPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            studentId,
            style: TextStyle(
              color: colors.onPrimary.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AUTHORIZED BAY: $bayId',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                isCheckedIn ? 'VERIFIED' : 'READY FOR RFID',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
