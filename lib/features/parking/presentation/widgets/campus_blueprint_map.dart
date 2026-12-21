import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/presentation/theme/app_theme.dart';
import '../../domain/booking.dart';
import '../../domain/parking_bay.dart';

/// Returns human-readable turn-by-turn directions from the campus lot entrance.
String directionTextForCampusBay(int bayNumber) {
  final isNorthRow = bayNumber <= 5;
  final slotPosition = isNorthRow ? bayNumber : bayNumber - 5;
  final side = isNorthRow ? 'left (North Solar Canopy)' : 'right (South Row)';
  final ordinal = switch (slotPosition) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${slotPosition}th',
  };
  return 'Enter via Main Gate → Drive to the $ordinal bay → Turn $side into A$bayNumber.';
}

/// Interactive architectural campus parking map with pan/zoom, campus buildings,
/// solar canopy bays (A1–A5), south bays (A6–A10), top-down cars, hydraulic
/// bollard indicators, and an animated route from the entrance gate.
class CampusBlueprintMap extends StatefulWidget {
  const CampusBlueprintMap({
    super.key,
    required this.bays,
    required this.now,
    required this.activeBooking,
    required this.onBaySelected,
  });

  final List<ParkingBay> bays;
  final DateTime now;
  final Booking? activeBooking;
  final ValueChanged<ParkingBay> onBaySelected;

  @override
  State<CampusBlueprintMap> createState() => _CampusBlueprintMapState();
}

class _CampusBlueprintMapState extends State<CampusBlueprintMap> {
  final TransformationController _transformController =
      TransformationController();

  // Balanced logical canvas size for the illustrated campus zone.
  static const double _mapWidth = 920;
  static const double _mapHeight = 560;

  Size? _lastViewportSize;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  /// Fits and centers the campus map cleanly between the top and bottom
  /// floating overlays.
  void _fitAndCenter(Size viewport) {
    if (viewport.width <= 0 || viewport.height <= 0) return;

    const double topInset = 112;
    const double bottomInset = 128;
    const double horizontalInset = 32;

    final usableWidth = math.max(120.0, viewport.width - horizontalInset * 2);
    final usableHeight =
        math.max(160.0, viewport.height - topInset - bottomInset);

    final scaleX = usableWidth / _mapWidth;
    final scaleY = usableHeight / _mapHeight;
    final scale = math.min(scaleX, scaleY).clamp(0.45, 1.15);

    final tx = (viewport.width - _mapWidth * scale) / 2;
    final ty = topInset + (usableHeight - _mapHeight * scale) / 2;

    _transformController.value = Matrix4.identity()
      ..translateByDouble(tx, ty, 0.0, 1.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
  }

  void _zoomBy(double factor) {
    final viewport = _lastViewportSize;
    if (viewport == null) return;

    final current = _transformController.value.clone();
    final currentScale = current.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.45, 2.4);
    final ratio = nextScale / currentScale;

    final focalX = viewport.width / 2;
    final focalY = viewport.height / 2;

    final zoomMatrix = Matrix4.identity()
      ..translateByDouble(focalX, focalY, 0.0, 1.0)
      ..scaleByDouble(ratio, ratio, 1.0, 1.0)
      ..translateByDouble(-focalX, -focalY, 0.0, 1.0);

    _transformController.value = zoomMatrix * current;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final statusColors = CampusStatusColors.of(context);

    final int? activeBayNumber = widget.activeBooking == null
        ? null
        : int.tryParse(widget.activeBooking!.bayId.replaceFirst('A', ''));

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (_lastViewportSize != viewport &&
            viewport.width.isFinite &&
            viewport.height.isFinite) {
          _lastViewportSize = viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fitAndCenter(viewport);
          });
        }

        return Stack(
          children: [
            Container(
              color:
                  isDark ? const Color(0xFF0F172A) : const Color(0xFFE7EFE8),
              child: InteractiveViewer(
                transformationController: _transformController,
                minScale: 0.4,
                maxScale: 2.5,
                boundaryMargin: const EdgeInsets.all(600),
                constrained: false,
                child: SizedBox(
                  width: _mapWidth,
                  height: _mapHeight,
                  child: Stack(
                    children: [
                      // Base illustrated campus map + roads + buildings + route
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CampusGroundPainter(
                            isDark: isDark,
                            primaryColor: colors.primary,
                            routeColor: colors.secondary,
                            solarColor: statusColors.solarAccent,
                            waterColor: statusColors.waterAccent,
                            activeBayNumber: activeBayNumber,
                          ),
                        ),
                      ),
                      // Top centered Engineering Faculty building label
                      const Positioned(
                        left: 332,
                        top: 34,
                        child: _LandmarkTag(
                          icon: Icons.account_balance_rounded,
                          title: 'Engineering Faculty',
                          subtitle: 'Güzelbahçe Campus',
                        ),
                      ),
                      // Right-side utility buildings (balanced vertically)
                      const Positioned(
                        left: 748,
                        top: 168,
                        child: _LandmarkTag(
                          icon: Icons.bolt_rounded,
                          title: 'PV Inverter',
                          subtitle: '660 kWp Grid',
                        ),
                      ),
                      const Positioned(
                        left: 748,
                        top: 406,
                        child: _LandmarkTag(
                          icon: Icons.water_drop_rounded,
                          title: 'Rainwater Tank',
                          subtitle: 'Canopy Runoff',
                        ),
                      ),
                      // Entrance Gate Pill centered on entry road
                      Positioned(
                        left: 36,
                        top: 298,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: colors.onPrimary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'MAIN GATE',
                                style: TextStyle(
                                  color: colors.onPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Solar Canopy Header Badge over North Row
                      Positioned(
                        left: 190,
                        top: 114,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColors.solarContainer,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: statusColors.solarAccent
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.solar_power_rounded,
                                size: 13,
                                color: statusColors.onSolarContainer,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'NORTH SOLAR CANOPY (A1–A5)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  color: statusColors.onSolarContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // North Row Parking Stalls (A1–A5)
                      for (var i = 0; i < 5; i++)
                        Positioned(
                          left: 192.0 + i * 102.0,
                          top: 148,
                          width: 90,
                          height: 118,
                          child: _ParkingStallWidget(
                            bay: widget.bays[i],
                            status: widget.bays[i].statusAt(widget.now),
                            isMine:
                                widget.activeBooking?.bayId == widget.bays[i].id,
                            bollardAtBottom: true,
                            onTap: () => widget.onBaySelected(widget.bays[i]),
                          ),
                        ),
                      // South Row Parking Stalls (A6–A10)
                      for (var i = 0; i < 5; i++)
                        Positioned(
                          left: 192.0 + i * 102.0,
                          top: 368,
                          width: 90,
                          height: 118,
                          child: _ParkingStallWidget(
                            bay: widget.bays[i + 5],
                            status: widget.bays[i + 5].statusAt(widget.now),
                            isMine: widget.activeBooking?.bayId ==
                                widget.bays[i + 5].id,
                            bollardAtBottom: false,
                            onTap: () =>
                                widget.onBaySelected(widget.bays[i + 5]),
                          ),
                        ),
                      // South Row Label cleanly below the lot border
                      Positioned(
                        left: 192,
                        top: 514,
                        child: Text(
                          'SOUTH PARKING ROW (A6–A10)',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Floating zoom & center controls
            Positioned(
              right: 12,
              top: 132,
              child: Column(
                children: [
                  _MapFab(
                    tooltip: 'Zoom in',
                    icon: Icons.add_rounded,
                    onPressed: () => _zoomBy(1.22),
                  ),
                  const SizedBox(height: 6),
                  _MapFab(
                    tooltip: 'Zoom out',
                    icon: Icons.remove_rounded,
                    onPressed: () => _zoomBy(0.82),
                  ),
                  const SizedBox(height: 8),
                  _MapFab(
                    tooltip: 'Center map',
                    icon: Icons.center_focus_strong_rounded,
                    onPressed: () => _fitAndCenter(viewport),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CampusGroundPainter extends CustomPainter {
  const _CampusGroundPainter({
    required this.isDark,
    required this.primaryColor,
    required this.routeColor,
    required this.solarColor,
    required this.waterColor,
    required this.activeBayNumber,
  });

  final bool isDark;
  final Color primaryColor;
  final Color routeColor;
  final Color solarColor;
  final Color waterColor;
  final int? activeBayNumber;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle architectural grid
    final gridPaint = Paint()
      ..color = isDark ? const Color(0xFF1E293B) : const Color(0xFFD5E3D8)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 2. Landscaped campus trees
    final treePaint = Paint()
      ..color = isDark ? const Color(0xFF14532D) : const Color(0xFFA7D7B4);
    final treeBorder = Paint()
      ..color = isDark ? const Color(0xFF166534) : const Color(0xFF86C597)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const trees = [
      Offset(84, 198),
      Offset(118, 226),
      Offset(84, 434),
      Offset(118, 466),
      Offset(778, 306),
      Offset(824, 326),
    ];
    for (final center in trees) {
      canvas.drawCircle(center, 18, treePaint);
      canvas.drawCircle(center, 18, treeBorder);
    }

    // 3. Campus Buildings
    final buildingFill = Paint()
      ..color = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final buildingStroke = Paint()
      ..color = isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Centered Engineering Faculty
    final engBuilding = RRect.fromRectAndRadius(
      const Rect.fromLTWH(270, 18, 350, 68),
      const Radius.circular(14),
    );
    canvas.drawRRect(engBuilding, buildingFill);
    canvas.drawRRect(engBuilding, buildingStroke);

    // Right-side PV Inverter Room
    final inverterRoom = RRect.fromRectAndRadius(
      const Rect.fromLTWH(736, 150, 164, 76),
      const Radius.circular(14),
    );
    canvas.drawRRect(inverterRoom, buildingFill);
    canvas.drawRRect(
      inverterRoom,
      Paint()
        ..color = solarColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Right-side Rainwater Tank
    final waterTank = RRect.fromRectAndRadius(
      const Rect.fromLTWH(736, 388, 164, 76),
      const Radius.circular(14),
    );
    canvas.drawRRect(waterTank, buildingFill);
    canvas.drawRRect(
      waterTank,
      Paint()
        ..color = waterColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // 4. Paved Asphalt Parking Lot & Entry Road
    final asphaltPaint = Paint()
      ..color = isDark ? const Color(0xFF1F242D) : const Color(0xFF334155);
    final curbPaint = Paint()
      ..color = isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final lotRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(170, 134, 548, 368),
      const Radius.circular(20),
    );
    canvas.drawRRect(lotRect, asphaltPaint);
    canvas.drawRRect(lotRect, curbPaint);

    final entryRoad = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 272, 164, 92),
      const Radius.circular(12),
    );
    canvas.drawRRect(entryRoad, asphaltPaint);

    // 5. Solar Canopy translucent roof strip over North Row
    final canopyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(182, 140, 524, 132),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      canopyRect,
      Paint()..color = solarColor.withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      canopyRect,
      Paint()
        ..color = solarColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 6. Driving lane dashed white center line
    const double laneY = 318.0;
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (double x = 136; x < 694; x += 26) {
      canvas.drawLine(
        Offset(x, laneY),
        Offset(math.min(x + 14, 694), laneY),
        dashPaint,
      );
    }

    // 7. Highlighted Navigation Route from Main Gate to Active Bay
    final bayNum = activeBayNumber;
    if (bayNum != null && bayNum >= 1 && bayNum <= 10) {
      final isNorth = bayNum <= 5;
      final col = isNorth ? bayNum - 1 : bayNum - 6;
      final targetX = 192.0 + col * 102.0 + 45.0;
      final targetY = isNorth ? 274.0 : 362.0;

      final glowPaint = Paint()
        ..color = routeColor.withValues(alpha: 0.35)
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final routePaint = Paint()
        ..color = routeColor
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()
        ..moveTo(132, laneY)
        ..lineTo(targetX, laneY)
        ..lineTo(targetX, targetY);

      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, routePaint);

      final dir = isNorth ? 1.0 : -1.0;
      final arrow = Path()
        ..moveTo(targetX, targetY)
        ..lineTo(targetX - 8, targetY + 10 * dir)
        ..lineTo(targetX + 8, targetY + 10 * dir)
        ..close();
      canvas.drawPath(arrow, Paint()..color = routeColor);
    }
  }

  @override
  bool shouldRepaint(covariant _CampusGroundPainter oldDelegate) {
    return oldDelegate.activeBayNumber != activeBayNumber ||
        oldDelegate.isDark != isDark ||
        oldDelegate.routeColor != routeColor;
  }
}

class _ParkingStallWidget extends StatelessWidget {
  const _ParkingStallWidget({
    required this.bay,
    required this.status,
    required this.isMine,
    required this.bollardAtBottom,
    required this.onTap,
  });

  final ParkingBay bay;
  final BayStatus status;
  final bool isMine;
  final bool bollardAtBottom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColors = CampusStatusColors.of(context);

    final (
      Color fill,
      Color border,
      Color textColor,
      String badge,
      Color bollardColor,
    ) = switch (status) {
      BayStatus.available => (
          statusColors.availableContainer.withValues(alpha: 0.92),
          statusColors.availableBorder,
          statusColors.onAvailableContainer,
          'FREE',
          const Color(0xFF16A34A),
        ),
      BayStatus.reserved => (
          statusColors.reservedContainer.withValues(alpha: 0.95),
          statusColors.reservedBorder,
          statusColors.onReservedContainer,
          isMine ? 'YOURS' : 'BOOKED',
          const Color(0xFF2563EB),
        ),
      BayStatus.occupied => (
          isMine
              ? statusColors.reservedContainer.withValues(alpha: 0.95)
              : const Color(0xFF475569),
          isMine ? statusColors.reservedBorder : const Color(0xFF94A3B8),
          isMine ? statusColors.onReservedContainer : Colors.white,
          isMine ? 'MY CAR' : 'FULL',
          const Color(0xFF22C55E),
        ),
      BayStatus.offline => (
          statusColors.offlineContainer.withValues(alpha: 0.95),
          statusColors.onOfflineContainer,
          statusColors.onOfflineContainer,
          'OFFLINE',
          const Color(0xFFDC2626),
        ),
    };

    final bollardBar = Container(
      width: 28,
      height: 6,
      decoration: BoxDecoration(
        color: bollardColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1),
      ),
    );

    return Semantics(
      label: 'Bay ${bay.label}, $badge',
      button: true,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        elevation: isMine ? 6 : 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: border,
                width: isMine ? 3 : 1.8,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!bollardAtBottom) bollardBar,
                Text(
                  bay.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
                if (status == BayStatus.occupied)
                  _TopDownCarIcon(isMine: isMine)
                else
                  Icon(
                    switch (status) {
                      BayStatus.available => Icons.local_parking_rounded,
                      BayStatus.reserved => Icons.lock_clock_rounded,
                      BayStatus.offline => Icons.wifi_off_rounded,
                      BayStatus.occupied => Icons.directions_car_rounded,
                    },
                    size: 26,
                    color: textColor,
                  ),
                Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: textColor,
                  ),
                ),
                if (bollardAtBottom) bollardBar,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal stylized top-down car silhouette for occupied parking stalls.
class _TopDownCarIcon extends StatelessWidget {
  const _TopDownCarIcon({required this.isMine});

  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final bodyColor = isMine ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1);
    final glassColor = isMine ? const Color(0xFF93C5FD) : const Color(0xFF334155);

    return Container(
      width: 30,
      height: 44,
      decoration: BoxDecoration(
        color: bodyColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1),
      ),
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: glassColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: glassColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

class _LandmarkTag extends StatelessWidget {
  const _LandmarkTag({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: colors.primaryContainer,
          child: Icon(icon, size: 17, color: colors.onPrimaryContainer),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              subtitle,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MapFab extends StatelessWidget {
  const _MapFab({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20, color: colors.onSurface),
        onPressed: onPressed,
      ),
    );
  }
}
