import 'package:flutter/material.dart';

import 'core/presentation/theme/app_theme.dart';
import 'core/presentation/widgets/app_shell.dart';
import 'core/time/clock.dart';
import 'features/energy/application/energy_controller.dart';
import 'features/parking/application/parking_controller.dart';
import 'features/parking/infrastructure/mock_parking_repository.dart';

/// Root widget wiring controllers and theme for the IEU Smart Parking app.
class CampusParkingApp extends StatefulWidget {
  const CampusParkingApp({super.key});

  @override
  State<CampusParkingApp> createState() => _CampusParkingAppState();
}

class _CampusParkingAppState extends State<CampusParkingApp> {
  late final SimulationClock _clock;
  late final ParkingController _parkingController;
  late final EnergyController _energyController;

  @override
  void initState() {
    super.initState();
    _clock = SimulationClock();
    _parkingController = ParkingController(
      repository: MockParkingRepository(initialNow: _clock.now()),
      clock: _clock,
    );
    _energyController = EnergyController();
  }

  @override
  void dispose() {
    _parkingController.dispose();
    _energyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IEU Campus Smart Parking',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: AppShell(
        parkingController: _parkingController,
        energyController: _energyController,
      ),
    );
  }
}
