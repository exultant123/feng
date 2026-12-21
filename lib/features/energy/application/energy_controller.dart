import 'package:flutter/foundation.dart';

import '../domain/rainwater_status.dart';
import '../domain/solar_scenario.dart';

/// Application controller for simulated solar energy and rainwater studies.
class EnergyController extends ChangeNotifier {
  int _selectedScenarioIndex = 2; // Option C (660 kWp) from Proposal Abstract
  RainwaterStatus _rainwater = const RainwaterStatus(
    tankCapacityCubicMeters: 10,
    currentVolumeCubicMeters: 6.4,
    catchmentAreaSqm: 330,
    annualRainfallMm: 700,
    runoffCoefficient: 0.8,
  );

  List<SolarScenario> get scenarios => SolarScenario.proposalScenarios;
  int get selectedScenarioIndex => _selectedScenarioIndex;
  SolarScenario get selectedScenario => scenarios[_selectedScenarioIndex];
  RainwaterStatus get rainwater => _rainwater;

  void selectScenario(int index) {
    if (index == _selectedScenarioIndex || index < 0 || index >= scenarios.length) {
      return;
    }
    _selectedScenarioIndex = index;
    notifyListeners();
  }

  void selectTankCapacity(double cubicMeters) {
    final clampedVolume = _rainwater.currentVolumeCubicMeters
        .clamp(0.0, cubicMeters);
    _rainwater = _rainwater.copyWith(
      tankCapacityCubicMeters: cubicMeters,
      currentVolumeCubicMeters: clampedVolume,
    );
    notifyListeners();
  }

  void setSimulatedWaterLevel(double ratio) {
    final volume = (_rainwater.tankCapacityCubicMeters * ratio)
        .clamp(0.0, _rainwater.tankCapacityCubicMeters);
    _rainwater = _rainwater.copyWith(currentVolumeCubicMeters: volume);
    notifyListeners();
  }
}
