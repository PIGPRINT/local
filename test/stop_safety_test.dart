import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_marker.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.instance.isNepali = false;
  });

  group('tags', () {
    test('safe means well lit and not deserted', () {
      expect(const StopTags(Lighting.good, Crowd.busy).isSafe, isTrue);
      expect(const StopTags(Lighting.good, Crowd.moderate).isSafe, isTrue);
      expect(const StopTags(Lighting.good, Crowd.quiet).isSafe, isFalse);
      expect(const StopTags(Lighting.fair, Crowd.busy).isSafe, isFalse);
      expect(const StopTags(Lighting.poor, Crowd.quiet).isSafe, isFalse);
    });

    test('evening runs from 7 PM until 5 AM', () {
      bool at(int h, [int m = 0]) => isEvening(DateTime(2026, 12, 5, h, m));
      expect(at(18, 59), isFalse);
      expect(at(19), isTrue);
      expect(at(23, 59), isTrue);
      expect(at(0), isTrue);
      expect(at(4, 59), isTrue);
      expect(at(5), isFalse);
      expect(at(12), isFalse);
    });

    test('every stop is listed once even when routes share it', () {
      final names = uniqueStops(BusRoute.all).map((s) => s.name).toList();
      expect(names.toSet().length, names.length);
      expect(names, containsAll(['Kalanki', 'Baneshwor', 'Koteshwor', 'Bhaktapur']));
    });

    test('every stop on a route has sample tags', () {
      for (final s in uniqueStops(BusRoute.all)) {
        expect(StopSafetyStore.seeds.containsKey(s.name), isTrue, reason: s.name);
      }
    });
  });

  group('blending ratings into tags', () {
    Lighting blend(Lighting seed, List<Lighting> votes) =>
        blendLevel(Lighting.values, seed, votes);

    test('no ratings keeps the seed', () {
      expect(blend(Lighting.good, []), Lighting.good);
    });

    test('a rating that agrees changes nothing', () {
      expect(blend(Lighting.good, [Lighting.good]), Lighting.good);
    });

    test('one rating pulls the tag towards it', () {
      expect(blend(Lighting.good, [Lighting.poor]), Lighting.fair);
      expect(blend(Lighting.poor, [Lighting.good]), Lighting.fair);
    });

    test('a tie goes to the rating', () {
      expect(blend(Lighting.fair, [Lighting.good]), Lighting.good);
      expect(blend(Lighting.fair, [Lighting.poor]), Lighting.poor);
    });

    test('more ratings count for more', () {
      expect(blend(Lighting.fair, [Lighting.good, Lighting.good]), Lighting.good);
    });
  });

  group('store', () {
    test('a rating updates the stop and can make it safe or unsafe', () async {
      final store = StopSafetyStore();
      // Kalimati starts fairly lit, so it is not safe.
      expect(store.tagsFor('Kalimati').isSafe, isFalse);

      await store.rate('Kalimati', Lighting.good, Crowd.busy);
      expect(store.tagsFor('Kalimati').lighting, Lighting.good);
      expect(store.tagsFor('Kalimati').isSafe, isTrue);

      // Kalanki starts safe; a poor, empty rating makes it less safe.
      expect(store.tagsFor('Kalanki').isSafe, isTrue);
      await store.rate('Kalanki', Lighting.poor, Crowd.quiet);
      expect(store.tagsFor('Kalanki').isSafe, isFalse);
    });

    test('a newer rating replaces the older one, and ratings are saved',
        () async {
      final a = StopSafetyStore();
      await a.rate('Kalimati', Lighting.poor, Crowd.quiet);
      await a.rate('Kalimati', Lighting.good, Crowd.busy);
      expect(a.myRating('Kalimati')!.lighting, Lighting.good);

      final b = StopSafetyStore();
      await b.load();
      expect(b.myRating('Kalimati')!.lighting, Lighting.good);
      expect(b.tagsFor('Kalimati').isSafe, isTrue);
    });

    test('a stop nobody tagged is fairly lit with some people', () {
      final t = StopSafetyStore().tagsFor('Somewhere new');
      expect([t.lighting, t.crowd], [Lighting.fair, Crowd.moderate]);
    });
  });

  group('map marker', () {
    Future<void> pump(WidgetTester tester, StopTags tags, bool evening) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SizedBox(
                        width: 34,
                        height: 34,
                        child: StopMarker(tags: tags, evening: evening))))));

    testWidgets('a safe stop gets a shield after 7 PM', (tester) async {
      await pump(tester, const StopTags(Lighting.good, Crowd.busy), true);
      expect(find.byIcon(Icons.shield), findsOneWidget);
    });

    testWidgets('no shield in the daytime, nor on an unsafe stop',
        (tester) async {
      await pump(tester, const StopTags(Lighting.good, Crowd.busy), false);
      expect(find.byIcon(Icons.shield), findsNothing);
      await pump(tester, const StopTags(Lighting.poor, Crowd.quiet), true);
      expect(find.byIcon(Icons.shield), findsNothing);
    });
  });

  group('stop sheet', () {
    testWidgets('shows the tags and saving a rating updates them',
        (tester) async {
      final store = StopSafetyStore();
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StopSheet(
                  stop: BusRoute.kalankiKoteshwor.stops[1], store: store)))); // Kalimati
      expect(find.text('Kalimati'), findsOneWidget);
      expect(find.text('Fairly lit'), findsWidgets);
      expect(find.text('Not rated safe'), findsOneWidget);

      for (final star in ['lighting-5', 'shelter-2', 'seating-3']) {
        await tester.ensureVisible(find.byKey(Key('star-$star')));
        await tester.tap(find.byKey(Key('star-$star')));
        await tester.pump();
      }
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Busy'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Busy'));
      await tester.pump();
      await tester.ensureVisible(find.text('Save rating'));
      await tester.tap(find.text('Save rating'));
      await tester.pumpAndSettle();

      expect(store.tagsFor('Kalimati').isSafe, isTrue);
      expect(find.text('Safe stop'), findsOneWidget);
      expect(find.text('Saved on this phone. Sign up to share your ratings.'), findsOneWidget);
    });
  });
}
