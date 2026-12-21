/// Lifecycle state of a student parking reservation.
enum BookingStatus {
  pendingArrival,
  checkedIn,
  completed,
  cancelled,
  expired,
}

/// Domain model for a student's bay reservation.
///
/// Starting rules from FENG 497 Proposal (Table 2):
/// - One active booking per student account
/// - 15-minute arrival window
/// - 2-hour stay duration after university card check-in
class Booking {
  const Booking({
    required this.id,
    required this.bayId,
    required this.studentId,
    required this.cardUid,
    required this.createdAt,
    required this.arriveBy,
    required this.status,
    this.checkedInAt,
    this.stayEndsAt,
  });

  final String id;
  final String bayId;
  final String studentId;
  final String cardUid;
  final DateTime createdAt;
  final DateTime arriveBy;
  final BookingStatus status;
  final DateTime? checkedInAt;
  final DateTime? stayEndsAt;

  bool get isActive =>
      status == BookingStatus.pendingArrival || status == BookingStatus.checkedIn;

  bool isExpiredBeforeCheckIn(DateTime now) =>
      status == BookingStatus.pendingArrival && !now.isBefore(arriveBy);

  bool isOverrun(DateTime now) =>
      status == BookingStatus.checkedIn &&
      stayEndsAt != null &&
      !now.isBefore(stayEndsAt!);

  Booking copyWith({
    BookingStatus? status,
    DateTime? checkedInAt,
    DateTime? stayEndsAt,
  }) {
    return Booking(
      id: id,
      bayId: bayId,
      studentId: studentId,
      cardUid: cardUid,
      createdAt: createdAt,
      arriveBy: arriveBy,
      status: status ?? this.status,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      stayEndsAt: stayEndsAt ?? this.stayEndsAt,
    );
  }
}
