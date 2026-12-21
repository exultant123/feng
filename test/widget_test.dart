import 'package:campus_parking/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App navigates across all 4 tabs and reserves a bay on the map', (
    tester,
  ) async {
    await tester.pumpWidget(const CampusParkingApp());

    // Blueprint map tab renders Güzelbahçe Campus and bays A1–A10.
    expect(find.text('Güzelbahçe Campus'), findsWidgets);
    expect(find.text('A1'), findsWidgets);

    // Tap bay A1 marker on the map and confirm booking in the bottom sheet.
    await tester.tap(find.text('A1').first);
    await tester.pumpAndSettle();
    expect(find.text('Bay A1'), findsOneWidget);

    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();

    // Switches to My Booking tab with active pass & digital card.
    expect(find.text('ARRIVAL WINDOW REMAINING'), findsOneWidget);
    expect(find.text('IZMIR UNIVERSITY OF ECONOMICS'), findsOneWidget);

    // Navigate to Energy tab.
    await tester.tap(find.text('Energy'));
    await tester.pumpAndSettle();
    expect(find.text('Campus Solar Generation'), findsOneWidget);
    expect(find.text('Canopy Rainwater Tank'), findsOneWidget);

    // Navigate to Tests tab.
    await tester.tap(find.text('Tests'));
    await tester.pumpAndSettle();
    expect(find.text('Appendix C Acceptance Tests'), findsOneWidget);
  });
}
