/// Supporting rainwater harvesting model from FENG 497 Proposal Appendix B.
class RainwaterStatus {
  const RainwaterStatus({
    required this.tankCapacityCubicMeters,
    required this.currentVolumeCubicMeters,
    required this.catchmentAreaSqm,
    required this.annualRainfallMm,
    required this.runoffCoefficient,
  });

  final double tankCapacityCubicMeters;
  final double currentVolumeCubicMeters;
  final double catchmentAreaSqm;
  final double annualRainfallMm;
  final double runoffCoefficient;

  double get fillRatio =>
      (currentVolumeCubicMeters / tankCapacityCubicMeters).clamp(0.0, 1.0);

  bool get isLowLevel => fillRatio <= 0.2;

  bool get isOverflowRisk => fillRatio >= 0.92;

  /// Theoretical annual collection in m³: area * (rainfall_mm / 1000) * runoff.
  double get theoreticalAnnualYieldCubicMeters =>
      catchmentAreaSqm * (annualRainfallMm / 1000) * runoffCoefficient;

  static const List<double> tankSizeOptions = [5, 10, 20];

  RainwaterStatus copyWith({
    double? tankCapacityCubicMeters,
    double? currentVolumeCubicMeters,
  }) {
    return RainwaterStatus(
      tankCapacityCubicMeters:
          tankCapacityCubicMeters ?? this.tankCapacityCubicMeters,
      currentVolumeCubicMeters:
          currentVolumeCubicMeters ?? this.currentVolumeCubicMeters,
      catchmentAreaSqm: catchmentAreaSqm,
      annualRainfallMm: annualRainfallMm,
      runoffCoefficient: runoffCoefficient,
    );
  }
}
