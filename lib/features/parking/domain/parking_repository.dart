import 'booking.dart';
import 'parking_bay.dart';
import 'parking_event.dart';
import 'plc_message.dart';

/// Result of a reservation attempt.
class ReservationResult {
  const ReservationResult.success(this.booking) : errorMessage = null;
  const ReservationResult.failure(this.errorMessage) : booking = null;

  final Booking? booking;
  final String? errorMessage;

  bool get isSuccess => booking != null;
}

/// Result of a university card check-in attempt at a bay.
class CheckInResult {
  const CheckInResult({
    required this.authorizationResult,
    required this.message,
    this.booking,
  });

  final PlcAuthorizationResult authorizationResult;
  final String message;
  final Booking? booking;

  bool get isApproved => authorizationResult == PlcAuthorizationResult.approved;
}

/// Backend contract for parking operations.
///
/// Implemented locally by [MockParkingRepository] now and designed to be
/// swapped for a Firestore transaction implementation in Step 3 without
/// changing domain or presentation code.
abstract class ParkingRepository {
  List<ParkingBay> getBays();
  Booking? getActiveBookingForStudent(String studentId);
  List<ParkingEvent> getEvents();

  Future<ReservationResult> reserveBay({
    required String bayId,
    required String studentId,
    required String cardUid,
    required DateTime now,
  });

  Future<String?> cancelBooking({
    required String bookingId,
    required DateTime now,
  });

  Future<CheckInResult> verifyCardCheckIn({
    required String bayId,
    required String cardUid,
    required String commandId,
    required DateTime now,
  });

  Future<String?> recordDeparture({
    required String bayId,
    required DateTime now,
  });

  void expireStaleBookings(DateTime now);
  void setSensorConnection({required bool connected, required DateTime now});
  bool ingestPlcMessage(PlcMessage message, DateTime now);
}
