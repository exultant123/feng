import 'package:flutter/material.dart';

/// Semantic colors for parking bay states, bollard indicators, solar & water.
/// Designed for WCAG AA contrast in both light and dark modes.
class CampusStatusColors extends ThemeExtension<CampusStatusColors> {
  const CampusStatusColors({
    required this.availableContainer,
    required this.onAvailableContainer,
    required this.availableBorder,
    required this.reservedContainer,
    required this.onReservedContainer,
    required this.reservedBorder,
    required this.occupiedContainer,
    required this.onOccupiedContainer,
    required this.offlineContainer,
    required this.onOfflineContainer,
    required this.solarAccent,
    required this.solarContainer,
    required this.onSolarContainer,
    required this.waterAccent,
    required this.waterContainer,
    required this.onWaterContainer,
  });

  final Color availableContainer;
  final Color onAvailableContainer;
  final Color availableBorder;
  final Color reservedContainer;
  final Color onReservedContainer;
  final Color reservedBorder;
  final Color occupiedContainer;
  final Color onOccupiedContainer;
  final Color offlineContainer;
  final Color onOfflineContainer;
  final Color solarAccent;
  final Color solarContainer;
  final Color onSolarContainer;
  final Color waterAccent;
  final Color waterContainer;
  final Color onWaterContainer;

  static const light = CampusStatusColors(
    availableContainer: Color(0xFFE7F6EC),
    onAvailableContainer: Color(0xFF0F5132),
    availableBorder: Color(0xFF8FD1A9),
    reservedContainer: Color(0xFFE8F0FE),
    onReservedContainer: Color(0xFF174EA6),
    reservedBorder: Color(0xFF8AB4F8),
    occupiedContainer: Color(0xFFF1F3F5),
    onOccupiedContainer: Color(0xFF495057),
    offlineContainer: Color(0xFFFCE8E6),
    onOfflineContainer: Color(0xFFA50E0E),
    solarAccent: Color(0xFFD97706),
    solarContainer: Color(0xFFFEF3C7),
    onSolarContainer: Color(0xFF78350F),
    waterAccent: Color(0xFF0284C7),
    waterContainer: Color(0xFFE0F2FE),
    onWaterContainer: Color(0xFF0C4A6E),
  );

  static const dark = CampusStatusColors(
    availableContainer: Color(0xFF103724),
    onAvailableContainer: Color(0xFFA7F3D0),
    availableBorder: Color(0xFF1E6B45),
    reservedContainer: Color(0xFF142D52),
    onReservedContainer: Color(0xFFBFDBFE),
    reservedBorder: Color(0xFF2563EB),
    occupiedContainer: Color(0xFF262A30),
    onOccupiedContainer: Color(0xFFCBD5E1),
    offlineContainer: Color(0xFF451A1A),
    onOfflineContainer: Color(0xFFFECACA),
    solarAccent: Color(0xFFF59E0B),
    solarContainer: Color(0xFF422006),
    onSolarContainer: Color(0xFFFDE68A),
    waterAccent: Color(0xFF38BDF8),
    waterContainer: Color(0xFF082F49),
    onWaterContainer: Color(0xFFBAE6FD),
  );

  static CampusStatusColors of(BuildContext context) {
    return Theme.of(context).extension<CampusStatusColors>() ?? light;
  }

  @override
  CampusStatusColors copyWith({
    Color? availableContainer,
    Color? onAvailableContainer,
    Color? availableBorder,
    Color? reservedContainer,
    Color? onReservedContainer,
    Color? reservedBorder,
    Color? occupiedContainer,
    Color? onOccupiedContainer,
    Color? offlineContainer,
    Color? onOfflineContainer,
    Color? solarAccent,
    Color? solarContainer,
    Color? onSolarContainer,
    Color? waterAccent,
    Color? waterContainer,
    Color? onWaterContainer,
  }) {
    return CampusStatusColors(
      availableContainer: availableContainer ?? this.availableContainer,
      onAvailableContainer: onAvailableContainer ?? this.onAvailableContainer,
      availableBorder: availableBorder ?? this.availableBorder,
      reservedContainer: reservedContainer ?? this.reservedContainer,
      onReservedContainer: onReservedContainer ?? this.onReservedContainer,
      reservedBorder: reservedBorder ?? this.reservedBorder,
      occupiedContainer: occupiedContainer ?? this.occupiedContainer,
      onOccupiedContainer: onOccupiedContainer ?? this.onOccupiedContainer,
      offlineContainer: offlineContainer ?? this.offlineContainer,
      onOfflineContainer: onOfflineContainer ?? this.onOfflineContainer,
      solarAccent: solarAccent ?? this.solarAccent,
      solarContainer: solarContainer ?? this.solarContainer,
      onSolarContainer: onSolarContainer ?? this.onSolarContainer,
      waterAccent: waterAccent ?? this.waterAccent,
      waterContainer: waterContainer ?? this.waterContainer,
      onWaterContainer: onWaterContainer ?? this.onWaterContainer,
    );
  }

  @override
  CampusStatusColors lerp(CampusStatusColors? other, double t) {
    if (other is! CampusStatusColors) return this;
    return CampusStatusColors(
      availableContainer:
          Color.lerp(availableContainer, other.availableContainer, t)!,
      onAvailableContainer:
          Color.lerp(onAvailableContainer, other.onAvailableContainer, t)!,
      availableBorder: Color.lerp(availableBorder, other.availableBorder, t)!,
      reservedContainer:
          Color.lerp(reservedContainer, other.reservedContainer, t)!,
      onReservedContainer:
          Color.lerp(onReservedContainer, other.onReservedContainer, t)!,
      reservedBorder: Color.lerp(reservedBorder, other.reservedBorder, t)!,
      occupiedContainer:
          Color.lerp(occupiedContainer, other.occupiedContainer, t)!,
      onOccupiedContainer:
          Color.lerp(onOccupiedContainer, other.onOccupiedContainer, t)!,
      offlineContainer:
          Color.lerp(offlineContainer, other.offlineContainer, t)!,
      onOfflineContainer:
          Color.lerp(onOfflineContainer, other.onOfflineContainer, t)!,
      solarAccent: Color.lerp(solarAccent, other.solarAccent, t)!,
      solarContainer: Color.lerp(solarContainer, other.solarContainer, t)!,
      onSolarContainer:
          Color.lerp(onSolarContainer, other.onSolarContainer, t)!,
      waterAccent: Color.lerp(waterAccent, other.waterAccent, t)!,
      waterContainer: Color.lerp(waterContainer, other.waterContainer, t)!,
      onWaterContainer:
          Color.lerp(onWaterContainer, other.onWaterContainer, t)!,
    );
  }
}

/// Application theme tokens for the IEU Güzelbahçe Smart Parking prototype.
abstract final class AppTheme {
  static const Color _ieuNavy = Color(0xFF14365D);
  static const Color _ieuOrange = Color(0xFFE87722);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _ieuNavy,
      secondary: _ieuOrange,
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF4F6F9),
      extensions: const [CampusStatusColors.light],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _ieuNavy,
      secondary: _ieuOrange,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [CampusStatusColors.dark],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
    );
  }
}
