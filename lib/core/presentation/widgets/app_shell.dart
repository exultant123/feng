import 'package:flutter/material.dart';

import '../../../features/energy/application/energy_controller.dart';
import '../../../features/energy/presentation/pages/energy_page.dart';
import '../../../features/parking/application/parking_controller.dart';
import '../../../features/parking/presentation/pages/booking_page.dart';
import '../../../features/parking/presentation/pages/parking_map_page.dart';
import '../../../features/simulation/presentation/pages/test_console_page.dart';

/// Top-level navigation shell connecting Parking Map, My Booking, Energy, and Tests.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.parkingController,
    required this.energyController,
  });

  final ParkingController parkingController;
  final EnergyController energyController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<String> _titles = [
    'Campus Parking Map',
    'My Booking',
    'Solar & Water',
    'Test Console',
  ];

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge([
      widget.parkingController,
      widget.energyController,
    ]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final Widget body = switch (_selectedIndex) {
          0 => ParkingMapPage(
              controller: widget.parkingController,
              onBookingCreated: () => setState(() => _selectedIndex = 1),
            ),
          1 => _CenteredScrollBody(
              child: BookingPage(
                controller: widget.parkingController,
                onViewParking: () => setState(() => _selectedIndex = 0),
              ),
            ),
          2 => _CenteredScrollBody(
              child: EnergyPage(controller: widget.energyController),
            ),
          _ => _CenteredScrollBody(
              child: TestConsolePage(controller: widget.parkingController),
            ),
        };

        return Scaffold(
          appBar: _selectedIndex == 0
              ? null
              : AppBar(title: Text(_titles[_selectedIndex])),
          body: _selectedIndex == 0 ? SafeArea(child: body) : body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Map',
              ),
              NavigationDestination(
                icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number_rounded),
                label: 'My booking',
              ),
              NavigationDestination(
                icon: Icon(Icons.wb_sunny_outlined),
                selectedIcon: Icon(Icons.wb_sunny_rounded),
                label: 'Energy',
              ),
              NavigationDestination(
                icon: Icon(Icons.science_outlined),
                selectedIcon: Icon(Icons.science_rounded),
                label: 'Tests',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CenteredScrollBody extends StatelessWidget {
  const _CenteredScrollBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [child],
        ),
      ),
    );
  }
}
