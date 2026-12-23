import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/plate_match_model.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';
import 'package:sajilyatra/view/scan/scan_vehicle_screen.dart';

class _Crew extends NoStaffSyncRepo {
  @override
  Stream<Crew> watchCrew(Shift shift) => Stream.value(const Crew(driver: 'Ram'));
}

void main() {
  test('reads plates in Nepali and English, on one line or two', () {
    for (final text in ['बा २ ख\n४४७१', 'BA 2 KHA 4471', 'xx बा2ख 4471 yy']) {
      final m = matchPhotoText(text);
      expect(m.kind, PhotoMatchKind.plate, reason: text);
      expect(m.vehicles.single, BusRoute.kalankiKoteshwor);
    }
  });

  test('right numbers with misread letters ask the user to check', () {
    final m = matchPhotoText('8a 2 Kna\n4471');
    // The 8 is a misread B, so the numbers no longer start the text.
    expect(m.kind, PhotoMatchKind.plateNumbers);
    expect(m.vehicles.single, BusRoute.kalankiKoteshwor);
    expect(matchPhotoText('4471').kind, PhotoMatchKind.none); // half a plate
  });

  test('a committee name lists its vehicles', () {
    expect(matchPhotoText('साझा यातायात').vehicles, [BusRoute.kalankiRatnapark]);
    expect(matchPhotoText('Nepal Yatayat').vehicles, hasLength(2));
    expect(matchPhotoText('COCA COLA 330').kind, PhotoMatchKind.none);
    expect(matchPhotoText('').kind, PhotoMatchKind.none);
  });

  testWidgets('shows route, driver and fares, or a clear not found',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var text = 'बा २ ख ४४७१';
    await tester.pumpWidget(MaterialApp(
        home: ScanVehicleScreen(
            pick: (_) async => 'photo.jpg',
            read: (_) async => text == 'boom' ? throw Exception() : text,
            staff: _Crew())));
    await tester.tap(find.byKey(const Key('scan-camera')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-Micro 12')), findsOneWidget);
    expect(find.text('Driver: Ram'), findsOneWidget);
    expect(find.text('Fares from Kalanki'), findsOneWidget);

    text = 'nothing here';
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-not-found')), findsOneWidget);

    text = 'boom';
    await tester.tap(find.byKey(const Key('scan-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('Could not read the photo. Try again.'), findsOneWidget);
  });
}
