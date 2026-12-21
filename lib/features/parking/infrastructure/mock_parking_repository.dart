import 'dart:async';

import '../domain/booking.dart';
import '../domain/parking_bay.dart';
import '../domain/parking_event.dart';
import '../domain/parking_repository.dart';
import '../domain/plc_message.dart';

/// In-memory repository simulating Firestore transactional locking and the
/// Siemens S7-1200 PLC message gateway.
class MockParkingRepository implements ParkingRepository {
  MockParkingRepository({DateTime? initialNow}) {
    final now = initialNow ?? DateTime.now();
    _bays = List.generate(10, (index) {
      final number = index + 1;
      final initiallyOccupied = number == 2 || number == 7;
      return ParkingBay(
        number: number,
        occupied: initiallyOccupied,
        bollardState:
            initiallyOccupied ? BollardState.lowered : BollardState.raised,
        lastHeartbeatAt: now,
      );
    });
  }

  static const Duration arrivalWindow = Duration(minutes: 15);
  static const Duration stayDuration = Duration(hours: 2);
  static const Duration offlineTimeout = Duration(seconds: 15);
  static const Duration staleMessageThreshold = Duration(seconds: 15);

  late List<ParkingBay> _bays;
  final Map<String, Booking> _bookings = {};
  final List<ParkingEvent> _events = [];
  final Set<String> _processedCommandIds = {};
  final Set<String> _overrunLoggedBookingIds = {};

  bool _sensorsConnected = true;
  DateTime? _disconnectedAt;
  int _sequence = 0;

  bool get sensorsConnected => _sensorsConnected;
  DateTime? get disconnectedAt => _disconnectedAt;

  @override
  List<ParkingBay> getBays() => List.unmodifiable(_bays);

  @override
  Booking? getActiveBookingForStudent(String studentId) {
    for (final booking in _bookings.values) {
      if (booking.studentId == studentId && booking.isActive) {
        return booking;
      }
    }
    return null;
  }

  @override
  List<ParkingEvent> getEvents() => List.unmodifiable(_events);

  void _logEvent({
    required ParkingEventType type,
    required DateTime timestamp,
    required String summary,
    String? bayId,
    String? bookingId,
    bool isError = false,
  }) {
    _sequence++;
    _events.insert(
      0,
      ParkingEvent(
        id: 'EVT-${_sequence.toString().padLeft(4, '0')}',
        type: type,
        timestamp: timestamp,
        summary: summary,
        bayId: bayId,
        bookingId: bookingId,
        isError: isError,
      ),
    );
  }

  void _refreshHeartbeats(DateTime now) {
    if (!_sensorsConnected) return;
    _bays = [
      for (final bay in _bays)
        bay.sensorFault ? bay : bay.copyWith(lastHeartbeatAt: now),
    ];
  }

  @override
  void expireStaleBookings(DateTime now) {
    _refreshHeartbeats(now);
    for (final entry in _bookings.entries.toList()) {
      final booking = entry.value;
      if (booking.isExpiredBeforeCheckIn(now)) {
        _bookings[entry.key] = booking.copyWith(status: BookingStatus.expired);
        _clearBayBooking(booking.bayId);
        _logEvent(
          type: ParkingEventType.reservationExpiredNoShow,
          timestamp: now,
          bayId: booking.bayId,
          bookingId: booking.id,
          summary:
              'Reservation ${booking.id} on ${booking.bayId} expired (15-min no-show).',
        );
      } else if (booking.isOverrun(now) &&
          !_overrunLoggedBookingIds.contains(booking.id)) {
        _overrunLoggedBookingIds.add(booking.id);
        _logEvent(
          type: ParkingEventType.overrunAlert,
          timestamp: now,
          bayId: booking.bayId,
          bookingId: booking.id,
          isError: true,
          summary:
              'Time overrun on ${booking.bayId}: alert raised; bollard remains lowered for safety.',
        );
      }
    }
  }

  void _clearBayBooking(String bayId) {
    _bays = [
      for (final bay in _bays)
        if (bay.id == bayId) bay.copyWith(clearActiveBookingId: true) else bay,
    ];
  }

  @override
  Future<ReservationResult> reserveBay({
    required String bayId,
    required String studentId,
    required String cardUid,
    required DateTime now,
  }) async {
    expireStaleBookings(now);

    final bayIndex = _bays.indexWhere((bay) => bay.id == bayId);
    if (bayIndex == -1) {
      return ReservationResult.failure('Bay $bayId does not exist.');
    }

    final bay = _bays[bayIndex];
    final status = bay.statusAt(now, timeout: offlineTimeout);
    if (status != BayStatus.available) {
      _logEvent(
        type: ParkingEventType.reservationRejected,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Booking rejected for $studentId on $bayId (status: ${status.name}).',
      );
      return ReservationResult.failure('$bayId is not available (${status.name}).');
    }

    final existing = getActiveBookingForStudent(studentId);
    if (existing != null) {
      _logEvent(
        type: ParkingEventType.reservationRejected,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Booking rejected: $studentId already holds ${existing.bayId}.',
      );
      return const ReservationResult.failure(
        'You already have an active booking.',
      );
    }

    _sequence++;
    final bookingId = 'BK-${_sequence.toString().padLeft(4, '0')}';
    final booking = Booking(
      id: bookingId,
      bayId: bayId,
      studentId: studentId,
      cardUid: cardUid,
      createdAt: now,
      arriveBy: now.add(arrivalWindow),
      status: BookingStatus.pendingArrival,
    );

    _bookings[bookingId] = booking;
    _bays = [
      for (final item in _bays)
        if (item.id == bayId) item.copyWith(activeBookingId: bookingId) else item,
    ];

    _logEvent(
      type: ParkingEventType.reservationCreated,
      timestamp: now,
      bayId: bayId,
      bookingId: bookingId,
      summary: '$studentId reserved $bayId ($bookingId).',
    );

    return ReservationResult.success(booking);
  }

  @override
  Future<String?> cancelBooking({
    required String bookingId,
    required DateTime now,
  }) async {
    expireStaleBookings(now);
    final booking = _bookings[bookingId];
    if (booking == null || !booking.isActive) {
      return 'No active booking found to cancel.';
    }
    if (booking.status == BookingStatus.checkedIn) {
      return 'Cannot cancel after check-in; vehicle must depart first.';
    }

    _bookings[bookingId] = booking.copyWith(status: BookingStatus.cancelled);
    _clearBayBooking(booking.bayId);
    _logEvent(
      type: ParkingEventType.reservationCancelled,
      timestamp: now,
      bayId: booking.bayId,
      bookingId: bookingId,
      summary: 'Reservation $bookingId on ${booking.bayId} was cancelled.',
    );
    return null;
  }

  @override
  Future<CheckInResult> verifyCardCheckIn({
    required String bayId,
    required String cardUid,
    required String commandId,
    required DateTime now,
  }) async {
    expireStaleBookings(now);

    if (_processedCommandIds.contains(commandId)) {
      _logEvent(
        type: ParkingEventType.checkInDenied,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Duplicate check-in command $commandId rejected on $bayId.',
      );
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedReplay,
        message: 'Repeated command rejected by controller.',
      );
    }
    _processedCommandIds.add(commandId);

    final bayIndex = _bays.indexWhere((b) => b.id == bayId);
    if (bayIndex == -1) {
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedOffline,
        message: 'Unknown bay.',
      );
    }

    final bay = _bays[bayIndex];
    if (!_sensorsConnected || bay.isOfflineAt(now, timeout: offlineTimeout)) {
      _logEvent(
        type: ParkingEventType.checkInDenied,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Check-in denied on $bayId: sensor/gateway offline.',
      );
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedOffline,
        message: 'Check-in unavailable: bay connection is offline.',
      );
    }

    if (bay.occupied) {
      _logEvent(
        type: ParkingEventType.checkInDenied,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Check-in denied on $bayId: ultrasonic sensor reports occupied.',
      );
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedOccupied,
        message: 'Bay is already occupied.',
      );
    }

    final bookingId = bay.activeBookingId;
    final booking = bookingId != null ? _bookings[bookingId] : null;
    if (booking == null || booking.status != BookingStatus.pendingArrival) {
      _logEvent(
        type: ParkingEventType.checkInDenied,
        timestamp: now,
        bayId: bayId,
        isError: true,
        summary: 'Check-in denied on $bayId: no active pending booking.',
      );
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedExpired,
        message: 'No active reservation waiting for check-in.',
      );
    }

    if (booking.cardUid != cardUid) {
      _logEvent(
        type: ParkingEventType.checkInDenied,
        timestamp: now,
        bayId: bayId,
        bookingId: booking.id,
        isError: true,
        summary: 'Card $cardUid rejected on $bayId: does not match booking.',
      );
      return const CheckInResult(
        authorizationResult: PlcAuthorizationResult.deniedWrongCard,
        message: 'Card rejected. University card does not match this booking.',
      );
    }

    final updatedBooking = booking.copyWith(
      status: BookingStatus.checkedIn,
      checkedInAt: now,
      stayEndsAt: now.add(stayDuration),
    );
    _bookings[booking.id] = updatedBooking;
    _bays = [
      for (final item in _bays)
        if (item.id == bayId)
          item.copyWith(
            occupied: true,
            bollardState: BollardState.lowered,
            lastHeartbeatAt: now,
          )
        else
          item,
    ];

    _logEvent(
      type: ParkingEventType.checkInApproved,
      timestamp: now,
      bayId: bayId,
      bookingId: booking.id,
      summary:
          'Card verified on $bayId. Bollard lowered; 2-hour stay started.',
    );

    return CheckInResult(
      authorizationResult: PlcAuthorizationResult.approved,
      message: 'Checked in at $bayId. Bollard lowered.',
      booking: updatedBooking,
    );
  }

  @override
  Future<String?> recordDeparture({
    required String bayId,
    required DateTime now,
  }) async {
    expireStaleBookings(now);
    if (!_sensorsConnected) {
      return 'Restore sensor connection to report departure.';
    }

    final bayIndex = _bays.indexWhere((b) => b.id == bayId);
    if (bayIndex == -1) return 'Bay $bayId not found.';

    final bay = _bays[bayIndex];
    final bookingId = bay.activeBookingId;
    final booking = bookingId != null ? _bookings[bookingId] : null;
    if (booking == null || booking.status != BookingStatus.checkedIn) {
      return 'No checked-in vehicle found on $bayId.';
    }

    _bookings[booking.id] = booking.copyWith(status: BookingStatus.completed);
    _bays = [
      for (final item in _bays)
        if (item.id == bayId)
          item.copyWith(
            occupied: false,
            bollardState: BollardState.raised,
            clearActiveBookingId: true,
            lastHeartbeatAt: now,
          )
        else
          item,
    ];

    _logEvent(
      type: ParkingEventType.departureCompleted,
      timestamp: now,
      bayId: bayId,
      bookingId: booking.id,
      summary: 'Vehicle left $bayId. Clearance verified; bollard raised.',
    );
    return null;
  }

  @override
  void setSensorConnection({required bool connected, required DateTime now}) {
    if (_sensorsConnected == connected) return;
    _sensorsConnected = connected;
    if (connected) {
      _disconnectedAt = null;
      _refreshHeartbeats(now);
      _logEvent(
        type: ParkingEventType.connectionRestored,
        timestamp: now,
        summary: 'Gateway/sensor connection restored.',
      );
    } else {
      _disconnectedAt = now;
      _logEvent(
        type: ParkingEventType.connectionLost,
        timestamp: now,
        isError: true,
        summary:
            'Gateway/sensor messages stopped. Bays become offline after 15 s.',
      );
    }
  }

  @override
  bool ingestPlcMessage(PlcMessage message, DateTime now) {
    final isStale = now.difference(message.messageTime) > staleMessageThreshold;
    if (isStale || _processedCommandIds.contains(message.messageId)) {
      _logEvent(
        type: ParkingEventType.staleMessageRejected,
        timestamp: now,
        bayId: message.bayId,
        bookingId: message.bookingId,
        isError: true,
        summary: 'Rejected stale/duplicate PLC message ${message.messageId}.',
      );
      return false;
    }
    _processedCommandIds.add(message.messageId);
    return true;
  }

  /// Runs the Appendix C double-booking acceptance test:
  /// sends 20 concurrent booking requests for a single bay and logs the outcome.
  Future<int> runConcurrentBookingTest({
    required String bayId,
    required DateTime now,
    int requestCount = 20,
  }) async {
    final futures = List.generate(
      requestCount,
      (i) => reserveBay(
        bayId: bayId,
        studentId: 'test_student_${i + 1}@std.ieu.edu.tr',
        cardUid: 'CARD-TEST-${i + 1}',
        now: now,
      ),
    );
    final results = await Future.wait(futures);
    final approvedCount = results.where((r) => r.isSuccess).length;

    _logEvent(
      type: ParkingEventType.concurrentBookingTest,
      timestamp: now,
      bayId: bayId,
      isError: approvedCount != 1,
      summary:
          'Concurrent test on $bayId: $approvedCount/$requestCount requests approved.',
    );
    return approvedCount;
  }
}
