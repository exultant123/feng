/// Operational status of one simulated parking bay.
enum BayStatus {
  available,
  reserved,
  occupied,
  offline,
}

/// Physical position of the hydraulic bollard securing the bay.
enum BollardState {
  raised,
  lowering,
  lowered,
  fault,
}

/// Domain model for one of the 10 simulated Güzelbahçe campus bays (A1–A10).
class ParkingBay {
  const ParkingBay({
    required this.number,
    required this.occupied,
    required this.bollardState,
    required this.lastHeartbeatAt,
    this.activeBookingId,
    this.sensorFault = false,
  });

  final int number;
  final bool occupied;
  final BollardState bollardState;
  final DateTime lastHeartbeatAt;
  final String? activeBookingId;
  final bool sensorFault;

  String get id => 'A$number';

  String get label => id;

  bool isOfflineAt(DateTime now, {Duration timeout = const Duration(seconds: 15)}) {
    if (sensorFault) return true;
    return now.difference(lastHeartbeatAt) >= timeout;
  }

  BayStatus statusAt(DateTime now, {Duration timeout = const Duration(seconds: 15)}) {
    if (isOfflineAt(now, timeout: timeout)) return BayStatus.offline;
    if (occupied) return BayStatus.occupied;
    if (activeBookingId != null) return BayStatus.reserved;
    return BayStatus.available;
  }

  ParkingBay copyWith({
    bool? occupied,
    BollardState? bollardState,
    DateTime? lastHeartbeatAt,
    String? activeBookingId,
    bool clearActiveBookingId = false,
    bool? sensorFault,
  }) {
    return ParkingBay(
      number: number,
      occupied: occupied ?? this.occupied,
      bollardState: bollardState ?? this.bollardState,
      lastHeartbeatAt: lastHeartbeatAt ?? this.lastHeartbeatAt,
      activeBookingId: clearActiveBookingId
          ? null
          : (activeBookingId ?? this.activeBookingId),
      sensorFault: sensorFault ?? this.sensorFault,
    );
  }
}
