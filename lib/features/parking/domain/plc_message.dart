/// Authorization outcome exchanged between backend and S7-1200 PLC model.
enum PlcAuthorizationResult {
  approved,
  deniedWrongCard,
  deniedExpired,
  deniedReplay,
  deniedOccupied,
  deniedOffline,
  deniedSafetyInterlock,
}

/// Shared data contract defined in FENG 497 Proposal Section 4:
/// "The Firebase backend and PLC model will share bay ID, booking ID,
/// authorization result, state and message time."
class PlcMessage {
  const PlcMessage({
    required this.messageId,
    required this.bayId,
    required this.state,
    required this.messageTime,
    this.bookingId,
    this.authorizationResult,
  });

  final String messageId;
  final String bayId;
  final String? bookingId;
  final PlcAuthorizationResult? authorizationResult;
  final String state;
  final DateTime messageTime;
}
