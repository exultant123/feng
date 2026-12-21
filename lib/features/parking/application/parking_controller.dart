import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/time/clock.dart';
import '../domain/booking.dart';
import '../domain/parking_bay.dart';
import '../domain/parking_event.dart';
import '../domain/parking_repository.dart';
import '../domain/plc_message.dart';
import '../infrastructure/mock_parking_repository.dart';

/// Application controller coordinating parking state, timers, and demo tests.
class ParkingController extends ChangeNotifier {
  ParkingController({
    required this.repository,
    required this.clock,
    this.currentStudentId = 'acar.acay@std.ieu.edu.tr',
    this.currentCardUid = 'IEU-CARD-2026-045',
  }) {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      repository.expireStaleBookings(now);
      notifyListeners();
    });
  }

  final ParkingRepository repository;
  final SimulationClock clock;
  final String currentStudentId;
  final String currentCardUid;

  late final Timer _ticker;
  String? _lastNotice;
  int _commandSequence = 0;

  DateTime get now => clock.now();
  List<ParkingBay> get bays => repository.getBays();
  Booking? get activeBooking =>
      repository.getActiveBookingForStudent(currentStudentId);
  List<ParkingEvent> get events => repository.getEvents();
  String? get lastNotice => _lastNotice;

  bool get sensorsConnected {
    final repo = repository;
    return repo is MockParkingRepository ? repo.sensorsConnected : true;
  }

  bool get isWaitingForOfflineTimeout {
    final repo = repository;
    if (repo is! MockParkingRepository || repo.sensorsConnected) return false;
    final lostAt = repo.disconnectedAt;
    if (lostAt == null) return false;
    return now.difference(lostAt).inSeconds < 15;
  }

  int get onlineBayCount =>
      bays.where((bay) => !bay.isOfflineAt(now)).length;

  int get occupiedOnlineBayCount => bays
      .where((bay) => !bay.isOfflineAt(now) && bay.occupied)
      .length;

  int get availableBayCount => bays
      .where((bay) => bay.statusAt(now) == BayStatus.available)
      .length;

  Future<String?> reserveBay(String bayId) async {
    final result = await repository.reserveBay(
      bayId: bayId,
      studentId: currentStudentId,
      cardUid: currentCardUid,
      now: now,
    );
    if (result.isSuccess) {
      _lastNotice = null;
      notifyListeners();
      return null;
    }
    notifyListeners();
    return result.errorMessage;
  }

  Future<String?> cancelActiveBooking() async {
    final current = activeBooking;
    if (current == null) return 'You have no active booking.';
    final error = await repository.cancelBooking(
      bookingId: current.id,
      now: now,
    );
    if (error == null) {
      _lastNotice = 'Your booking for ${current.bayId} was cancelled.';
    }
    notifyListeners();
    return error;
  }

  Future<CheckInResult> simulateCardScan({required bool matchingCard}) async {
    final current = activeBooking;
    final bayId = current?.bayId ?? 'A1';
    _commandSequence++;
    final result = await repository.verifyCardCheckIn(
      bayId: bayId,
      cardUid: matchingCard ? currentCardUid : 'IEU-CARD-WRONG-999',
      commandId: 'CMD-$_commandSequence',
      now: now,
    );
    notifyListeners();
    return result;
  }

  Future<String?> simulateDeparture() async {
    final current = activeBooking;
    if (current == null || current.status != BookingStatus.checkedIn) {
      return 'Check in before simulating a departure.';
    }
    final error = await repository.recordDeparture(
      bayId: current.bayId,
      now: now,
    );
    if (error == null) {
      _lastNotice = 'You left ${current.bayId}.';
    }
    notifyListeners();
    return error;
  }

  void toggleSensorConnection() {
    repository.setSensorConnection(connected: !sensorsConnected, now: now);
    notifyListeners();
  }

  void advanceDemoTime(Duration delta) {
    clock.advance(delta);
    repository.expireStaleBookings(now);
    notifyListeners();
  }

  bool simulateStalePlcMessage() {
    final accepted = repository.ingestPlcMessage(
      PlcMessage(
        messageId: 'STALE-${DateTime.now().millisecondsSinceEpoch}',
        bayId: activeBooking?.bayId ?? 'A1',
        state: 'occupied',
        messageTime: now.subtract(const Duration(seconds: 45)),
      ),
      now,
    );
    notifyListeners();
    return accepted;
  }

  Future<int> runDoubleBookingAcceptanceTest(String bayId) async {
    final repo = repository;
    if (repo is MockParkingRepository) {
      final approved = await repo.runConcurrentBookingTest(
        bayId: bayId,
        now: now,
      );
      notifyListeners();
      return approved;
    }
    return 0;
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }
}
