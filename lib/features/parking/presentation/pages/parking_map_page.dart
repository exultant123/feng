import 'package:flutter/material.dart';

import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/status_badge.dart';
import '../../application/parking_controller.dart';
import '../../domain/booking.dart';
import '../../domain/parking_bay.dart';
import '../widgets/campus_blueprint_map.dart';

/// Full-bleed interactive map screen centered on IEU Güzelbahçe Campus with
/// floating live status bar, tappable bay markers, and quick-pick bottom dock.
class ParkingMapPage extends StatelessWidget {
  const ParkingMapPage({
    super.key,
    required this.controller,
    required this.onBookingCreated,
  });

  final ParkingController controller;
  final VoidCallback onBookingCreated;

  Future<void> _handleBayTap(BuildContext context, ParkingBay bay) async {
    final now = controller.now;
    final status = bay.statusAt(now);
    final isMine = controller.activeBooking?.bayId == bay.id;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => _BayDetailSheet(
        bay: bay,
        status: status,
        isMine: isMine,
      ),
    );
    if (confirmed != true || !context.mounted) return;

    if (isMine) {
      onBookingCreated();
      return;
    }

    final error = await controller.reserveBay(bay.id);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    onBookingCreated();
  }

  @override
  Widget build(BuildContext context) {
    final now = controller.now;
    final bays = controller.bays;
    final activeBooking = controller.activeBooking;

    return Stack(
      children: [
        Positioned.fill(
          child: CampusBlueprintMap(
            bays: bays,
            now: now,
            activeBooking: activeBooking,
            onBaySelected: (bay) => _handleBayTap(context, bay),
          ),
        ),
        // Floating top campus KPI bar
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _FloatingTopBar(
                availableCount: controller.availableBayCount,
                occupiedOnline: controller.occupiedOnlineBayCount,
                onlineCount: controller.onlineBayCount,
                waitingForTimeout: controller.isWaitingForOfflineTimeout,
              ),
            ),
          ),
        ),
        // Floating bottom bay strip & active booking callout
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _FloatingBottomDock(
                bays: bays,
                now: now,
                activeBooking: activeBooking,
                onBayTap: (bay) => _handleBayTap(context, bay),
                onOpenBooking: onBookingCreated,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FloatingTopBar extends StatelessWidget {
  const _FloatingTopBar({
    required this.availableCount,
    required this.occupiedOnline,
    required this.onlineCount,
    required this.waitingForTimeout,
  });

  final int availableCount;
  final int occupiedOnline;
  final int onlineCount;
  final bool waitingForTimeout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);

    final (String badgeText, Color badgeBg, Color badgeFg, IconData badgeIcon) =
        onlineCount == 0
            ? (
                'Offline',
                statusColors.offlineContainer,
                statusColors.onOfflineContainer,
                Icons.wifi_off_rounded,
              )
            : waitingForTimeout
                ? (
                    'Delayed…',
                    statusColors.solarContainer,
                    statusColors.onSolarContainer,
                    Icons.sync_problem_rounded,
                  )
                : (
                    'PLC Live',
                    statusColors.availableContainer,
                    statusColors.onAvailableContainer,
                    Icons.sensors_rounded,
                  );

    return Material(
      color: colors.surface.withValues(alpha: 0.96),
      elevation: 4,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.location_on_rounded, color: colors.secondary, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Güzelbahçe Campus',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'IEU Smart Parking • 38.3838° N, 26.9245° E',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: badgeText,
                  icon: badgeIcon,
                  backgroundColor: badgeBg,
                  foregroundColor: badgeFg,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Available',
                    value: '$availableCount',
                    color: statusColors.onAvailableContainer,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Occupied',
                    value: '$occupiedOnline',
                    color: colors.onSurface,
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Online',
                    value: '$onlineCount / 10',
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _FloatingBottomDock extends StatelessWidget {
  const _FloatingBottomDock({
    required this.bays,
    required this.now,
    required this.activeBooking,
    required this.onBayTap,
    required this.onOpenBooking,
  });

  final List<ParkingBay> bays;
  final DateTime now;
  final Booking? activeBooking;
  final ValueChanged<ParkingBay> onBayTap;
  final VoidCallback onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);

    return Material(
      color: colors.surface.withValues(alpha: 0.96),
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (activeBooking != null) ...[
              InkWell(
                onTap: onOpenBooking,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: statusColors.reservedContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColors.reservedBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        activeBooking!.status == BookingStatus.checkedIn
                            ? Icons.verified_rounded
                            : Icons.navigation_rounded,
                        size: 18,
                        color: statusColors.onReservedContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          activeBooking!.status == BookingStatus.checkedIn
                              ? 'Checked in at Bay ${activeBooking!.bayId} • View stay'
                              : 'Route active to Bay ${activeBooking!.bayId} • Open pass',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: statusColors.onReservedContainer,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: statusColors.onReservedContainer,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tap a bay on the map or below',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Green = Free',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: statusColors.onAvailableContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: bays.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final bay = bays[index];
                  final status = bay.statusAt(now);
                  final isMine = activeBooking?.bayId == bay.id;
                  final (Color bg, Color fg, Color border) = switch (status) {
                    BayStatus.available => (
                        statusColors.availableContainer,
                        statusColors.onAvailableContainer,
                        statusColors.availableBorder,
                      ),
                    BayStatus.reserved => (
                        statusColors.reservedContainer,
                        statusColors.onReservedContainer,
                        statusColors.reservedBorder,
                      ),
                    BayStatus.occupied => (
                        isMine
                            ? statusColors.reservedContainer
                            : statusColors.occupiedContainer,
                        isMine
                            ? statusColors.onReservedContainer
                            : statusColors.onOccupiedContainer,
                        isMine
                            ? statusColors.reservedBorder
                            : colors.outlineVariant,
                      ),
                    BayStatus.offline => (
                        statusColors.offlineContainer,
                        statusColors.onOfflineContainer,
                        statusColors.onOfflineContainer,
                      ),
                  };

                  return ActionChip(
                    backgroundColor: bg,
                    side: BorderSide(color: border, width: isMine ? 2 : 1),
                    label: Text(
                      bay.label,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    onPressed: () => onBayTap(bay),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BayDetailSheet extends StatelessWidget {
  const _BayDetailSheet({
    required this.bay,
    required this.status,
    required this.isMine,
  });

  final ParkingBay bay;
  final BayStatus status;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColors = CampusStatusColors.of(context);

    final (String badgeText, Color badgeBg, Color badgeFg) = switch (status) {
      BayStatus.available => (
          'Available',
          statusColors.availableContainer,
          statusColors.onAvailableContainer,
        ),
      BayStatus.reserved => (
          isMine ? 'Your Reservation' : 'Reserved',
          statusColors.reservedContainer,
          statusColors.onReservedContainer,
        ),
      BayStatus.occupied => (
          isMine ? 'Your Parked Car' : 'Occupied',
          isMine
              ? statusColors.reservedContainer
              : statusColors.occupiedContainer,
          isMine
              ? statusColors.onReservedContainer
              : statusColors.onOccupiedContainer,
        ),
      BayStatus.offline => (
          'Offline / Unknown',
          statusColors.offlineContainer,
          statusColors.onOfflineContainer,
        ),
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bay ${bay.label}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatusBadge(
                  label: badgeText,
                  backgroundColor: badgeBg,
                  foregroundColor: badgeFg,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              directionTextForCampusBay(bay.number),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            _RuleRow(
              icon: Icons.security_rounded,
              text:
                  'Hydraulic bollard state: ${bay.bollardState.name.toUpperCase()}',
            ),
            const SizedBox(height: 8),
            const _RuleRow(
              icon: Icons.timer_outlined,
              text: '15-minute arrival window • 2-hour max stay',
            ),
            const SizedBox(height: 8),
            const _RuleRow(
              icon: Icons.badge_outlined,
              text: 'University RFID card verified at bay before bollard lowers',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Close'),
                  ),
                ),
                if (status == BayStatus.available || isMine) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(isMine ? 'Open Booking' : 'Confirm Booking'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    );
  }
}
