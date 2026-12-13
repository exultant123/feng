import 'dart:async';

import 'package:flutter/material.dart';

void main() {
  runApp(const ParkingApp());
}

class ParkingApp extends StatelessWidget {
  const ParkingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Parking',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const ParkingHome(),
    );
  }
}

class Bay {
  Bay(this.number, {this.occupied = false});

  final int number;
  bool occupied;

  String get label => 'A$number';
}

class Booking {
  Booking(this.bay, this.arriveBy);

  final Bay bay;
  final DateTime arriveBy;
  DateTime? stayEnds;
}

class ParkingHome extends StatefulWidget {
  const ParkingHome({super.key});

  @override
  State<ParkingHome> createState() => _ParkingHomeState();
}

class _ParkingHomeState extends State<ParkingHome> {
  final List<Bay> bays = List.generate(10, (index) {
    final number = index + 1;
    return Bay(number, occupied: number == 2 || number == 7);
  });

  Booking? booking;
  DateTime? connectionLostAt;
  Duration demoTime = Duration.zero;
  late final Timer timer;
  int page = 0;
  String? bookingNotice;

  DateTime get now => DateTime.now().add(demoTime);

  bool get offline {
    final lostAt = connectionLostAt;
    return lostAt != null && DateTime.now().difference(lostAt).inSeconds >= 15;
  }

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(expireBooking);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  void expireBooking() {
    final current = booking;
    if (current != null && current.stayEnds == null && !now.isBefore(current.arriveBy)) {
      booking = null;
      bookingNotice = 'Your booking expired before check-in.';
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void reserve(Bay bay) {
    setState(expireBooking);
    if (offline || bay.occupied || bay == booking?.bay) {
      showMessage('${bay.label} is no longer available.');
      return;
    }
    if (booking != null) {
      showMessage('You already have an active booking.');
      return;
    }
    setState(() {
      booking = Booking(bay, now.add(const Duration(minutes: 15)));
      bookingNotice = null;
      page = 1;
    });
  }

  void checkIn(bool matchingCard) {
    setState(expireBooking);
    final current = booking;
    if (current == null || current.stayEnds != null) {
      showMessage('There is no reservation waiting for check-in.');
    } else if (!matchingCard) {
      showMessage('Card rejected. This card does not match the booking.');
    } else if (connectionLostAt != null || current.bay.occupied) {
      showMessage('Check-in is unavailable. Check the bay connection.');
    } else {
      setState(() {
        current.bay.occupied = true;
        current.stayEnds = now.add(const Duration(hours: 2));
        page = 1;
      });
      showMessage('Checked in at ${current.bay.label}.');
    }
  }

  void simulateDeparture() {
    final current = booking;
    if (current == null || current.stayEnds == null) {
      showMessage('Check in before simulating a departure.');
      return;
    }
    if (connectionLostAt != null) {
      showMessage('Restore the sensor connection to report departure.');
      return;
    }
    setState(() {
      current.bay.occupied = false;
      booking = null;
      bookingNotice = 'You left ${current.bay.label}.';
      page = 0;
    });
  }

  void showDemoControls() {
    final checkedIn = booking?.stayEnds != null;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Demo controls')),
            ListTile(
              title: const Text('Scan matching card'),
              onTap: () {
                Navigator.pop(sheetContext);
                checkIn(true);
              },
            ),
            ListTile(
              title: const Text('Scan wrong card'),
              onTap: () {
                Navigator.pop(sheetContext);
                checkIn(false);
              },
            ),
            ListTile(
              title: const Text('Simulate departure'),
              onTap: () {
                Navigator.pop(sheetContext);
                simulateDeparture();
              },
            ),
            ListTile(
              title: Text(connectionLostAt == null ? 'Disconnect sensors' : 'Reconnect sensors'),
              onTap: () {
                Navigator.pop(sheetContext);
                setState(() {
                  connectionLostAt = connectionLostAt == null ? DateTime.now() : null;
                  page = 0;
                });
              },
            ),
            ListTile(
              title: Text(checkedIn ? 'Skip 2 hours' : 'Skip 15 minutes'),
              onTap: () {
                Navigator.pop(sheetContext);
                setState(() {
                  demoTime += checkedIn ? const Duration(hours: 2) : const Duration(minutes: 15);
                  expireBooking();
                  page = 1;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget bayTile(Bay bay, ColorScheme colors) {
    final mine = booking?.bay == bay;
    var status = 'Available';
    var background = colors.surface;
    var foreground = colors.onSurface;
    if (offline) {
      status = 'Offline';
      background = colors.surfaceContainerHighest;
    } else if (bay.occupied) {
      status = 'Occupied';
      background = colors.surfaceContainerHighest;
    } else if (mine) {
      status = 'Reserved';
    }
    if (mine && !offline) {
      background = colors.primaryContainer;
      foreground = colors.onPrimaryContainer;
    }

    return Expanded(
      child: Card(
        margin: const EdgeInsets.all(2),
        color: background,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(6),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: status == 'Available' ? () => reserve(bay) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
            child: Column(children: [
              Text(bay.label, style: TextStyle(fontWeight: FontWeight.bold, color: foreground)),
              Text(status, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: foreground)),
            ]),
          ),
        ),
      ),
    );
  }

  String formatTime(DateTime time) => TimeOfDay.fromDateTime(time).format(context);

  Widget parkingScreen() {
    final colors = Theme.of(context).colorScheme;
    final occupied = bays.where((bay) => bay.occupied).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Güzelbahçe Campus', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (offline)
        const Text('Parking status unavailable. Sensors are offline.')
      else ...[
        Text('$occupied of ${bays.length} bays occupied'),
        const Text('Tap an available bay to reserve it.'),
        if (connectionLostAt != null) const Text('Waiting for the next sensor update…'),
      ],
      const SizedBox(height: 20),
      Row(children: [for (final bay in bays.take(5)) bayTile(bay, colors)]),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [Icon(Icons.arrow_forward, size: 18), SizedBox(width: 6), Text('Entrance')]),
      ),
      Row(children: [for (final bay in bays.skip(5)) bayTile(bay, colors)]),
      if (booking != null) ...[const SizedBox(height: 16), Text('Your bay is ${booking!.bay.label}.')],
    ]);
  }

  Widget bookingScreen() {
    final current = booking;
    if (current == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(bookingNotice ?? 'You have no active booking.'),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => setState(() => page = 0), child: const Text('View parking')),
      ]);
    }
    final stayEnds = current.stayEnds;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Bay ${current.bay.label}', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (stayEnds == null) ...[
        Text('Arrive by ${formatTime(current.arriveBy)}'),
        const Text('Scan your university card at the bay.'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() {
            booking = null;
            bookingNotice = 'Your booking was cancelled.';
          }),
          child: const Text('Cancel booking'),
        ),
      ] else ...[
        const Text('Checked in'),
        Text('Stay ends at ${formatTime(stayEnds)}'),
        if (!now.isBefore(stayEnds)) const Text('Your parking time has ended.'),
      ],
    ]);
  }

  Widget solarScreen() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Today', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 8),
    Text('24 kWh', style: Theme.of(context).textTheme.headlineMedium),
    const Text('Simulated data'),
  ]);

  @override
  Widget build(BuildContext context) {
    const titles = ['Parking', 'My booking', 'Solar'];
    final screens = [parkingScreen(), bookingScreen(), solarScreen()];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[page]),
        actions: [TextButton(onPressed: showDemoControls, child: const Text('Demo')), const SizedBox(width: 8)],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: 520, child: ListView(padding: const EdgeInsets.all(16), children: [screens[page]])),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (index) => setState(() => page = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.local_parking), label: 'Parking'),
          NavigationDestination(icon: Icon(Icons.event), label: 'My booking'),
          NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), label: 'Solar'),
        ],
      ),
    );
  }
}
