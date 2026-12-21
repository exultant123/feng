import 'package:campus_parking/features/parking/domain/booking.dart';
import 'package:campus_parking/features/parking/domain/parking_bay.dart';
import 'package:campus_parking/features/parking/domain/plc_message.dart';
import 'package:campus_parking/features/parking/infrastructure/mock_parking_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MockParkingRepository — Proposal Appendix C acceptance rules', () {
    test('Double booking: 20 concurrent requests on A1 approve exactly 1', () async {
      final now = DateTime(2026, 12, 19, 10, 0);
      final repo = MockParkingRepository(initialNow: now);

      final approved = await repo.runConcurrentBookingTest(
        bayId: 'A1',
        now: now,
        requestCount: 20,
      );

      expect(approved, 1);
      final a1 = repo.getBays().firstWhere((b) => b.id == 'A1');
      expect(a1.statusAt(now), BayStatus.reserved);
    });

    test('Reservation expiry: releases bay after 15 minutes without check-in', () async {
      final start = DateTime(2026, 12, 19, 10, 0);
      final repo = MockParkingRepository(initialNow: start);

      final result = await repo.reserveBay(
        bayId: 'A3',
        studentId: 'student@std.ieu.edu.tr',
        cardUid: 'CARD-1',
        now: start,
      );
      expect(result.isSuccess, isTrue);

      final after15Min = start.add(const Duration(minutes: 15));
      repo.expireStaleBookings(after15Min);

      expect(repo.getActiveBookingForStudent('student@std.ieu.edu.tr'), isNull);
      final a3 = repo.getBays().firstWhere((b) => b.id == 'A3');
      expect(a3.statusAt(after15Min), BayStatus.available);
    });

    test('Arrival permission: rejects wrong card and duplicate command IDs', () async {
      final start = DateTime(2026, 12, 19, 10, 0);
      final repo = MockParkingRepository(initialNow: start);

      await repo.reserveBay(
        bayId: 'A4',
        studentId: 'student@std.ieu.edu.tr',
        cardUid: 'CARD-VALID',
        now: start,
      );

      final wrongCard = await repo.verifyCardCheckIn(
        bayId: 'A4',
        cardUid: 'CARD-WRONG',
        commandId: 'CMD-1',
        now: start.add(const Duration(minutes: 2)),
      );
      expect(wrongCard.authorizationResult, PlcAuthorizationResult.deniedWrongCard);

      final valid = await repo.verifyCardCheckIn(
        bayId: 'A4',
        cardUid: 'CARD-VALID',
        commandId: 'CMD-2',
        now: start.add(const Duration(minutes: 3)),
      );
      expect(valid.authorizationResult, PlcAuthorizationResult.approved);
      expect(valid.booking?.status, BookingStatus.checkedIn);

      final replay = await repo.verifyCardCheckIn(
        bayId: 'A4',
        cardUid: 'CARD-VALID',
        commandId: 'CMD-2',
        now: start.add(const Duration(minutes: 4)),
      );
      expect(replay.authorizationResult, PlcAuthorizationResult.deniedReplay);
    });

    test('Lost connection: bays become offline after 15 seconds, not free', () {
      final start = DateTime(2026, 12, 19, 10, 0);
      final repo = MockParkingRepository(initialNow: start);

      repo.setSensorConnection(connected: false, now: start);
      final after10Sec = start.add(const Duration(seconds: 10));
      final after15Sec = start.add(const Duration(seconds: 15));

      final a1 = repo.getBays().firstWhere((b) => b.id == 'A1');
      expect(a1.statusAt(after10Sec), BayStatus.available);
      expect(a1.statusAt(after15Sec), BayStatus.offline);
    });

    test('State sync: rejects stale PLC messages older than 15 seconds', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final repo = MockParkingRepository(initialNow: now);

      final staleAccepted = repo.ingestPlcMessage(
        PlcMessage(
          messageId: 'MSG-OLD',
          bayId: 'A1',
          state: 'occupied',
          messageTime: now.subtract(const Duration(seconds: 30)),
        ),
        now,
      );
      expect(staleAccepted, isFalse);
    });
  });
}
