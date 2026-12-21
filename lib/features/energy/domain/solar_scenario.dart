/// Capacity scenarios from FENG 497 Proposal Appendix A (Table 6 & Table 7).
class SolarScenario {
  const SolarScenario({
    required this.code,
    required this.name,
    required this.roofPanels,
    required this.carportPanels,
    required this.dcCapacityKwp,
    required this.annualOutputMwh,
    required this.lowOutputMwh,
    required this.highOutputMwh,
  });

  final String code;
  final String name;
  final int roofPanels;
  final int carportPanels;
  final double dcCapacityKwp;
  final double annualOutputMwh;
  final double lowOutputMwh;
  final double highOutputMwh;

  int get totalPanels => roofPanels + carportPanels;

  double get averageDailyKwh => (annualOutputMwh * 1000) / 365;

  /// Table 7: Assumed daily parking load for 10 bays (motor 0.031 + controls 4.800 + gateway 1.200).
  static const double parkingDailyLoadKwh = 6.031;

  /// Table 7: Annual parking load for 10 bays (~2.20 MWh/year).
  static const double parkingAnnualLoadMwh = 2.20;

  static const List<SolarScenario> proposalScenarios = [
    SolarScenario(
      code: 'A',
      name: 'Carport only',
      roofPanels: 0,
      carportPanels: 100,
      dcCapacityKwp: 55,
      annualOutputMwh: 85.25,
      lowOutputMwh: 77.0,
      highOutputMwh: 93.5,
    ),
    SolarScenario(
      code: 'B',
      name: 'Roofs and carport',
      roofPanels: 500,
      carportPanels: 100,
      dcCapacityKwp: 330,
      annualOutputMwh: 511.5,
      lowOutputMwh: 462.0,
      highOutputMwh: 561.0,
    ),
    SolarScenario(
      code: 'C',
      name: 'Larger campus example',
      roofPanels: 1100,
      carportPanels: 100,
      dcCapacityKwp: 660,
      annualOutputMwh: 1023.0,
      lowOutputMwh: 924.0,
      highOutputMwh: 1122.0,
    ),
  ];
}
