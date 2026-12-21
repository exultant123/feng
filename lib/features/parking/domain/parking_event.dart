/// Categories for traceable operational and acceptance-test events.
enum ParkingEventType {
  reservationCreated,
  reservationRejected,
  reservationCancelled,
  reservationExpiredNoShow,
  checkInApproved,
  checkInDenied,
  departureCompleted,
  overrunAlert,
  connectionLost,
  connectionRestored,
  staleMessageRejected,
  concurrentBookingTest,
}

/// Traceable log entry required by Appendix C ("the event records will be saved,
/// and failures will be reported as well as successful cases").
class ParkingEvent {
  const ParkingEvent({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.summary,
    this.bayId,
    this.bookingId,
    this.isError = false,
  });

  final String id;
  final ParkingEventType type;
  final DateTime timestamp;
  final String summary;
  final String? bayId;
  final String? bookingId;
  final bool isError;
}
