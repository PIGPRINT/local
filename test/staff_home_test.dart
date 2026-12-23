import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/shift_record_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/shift_history_store.dart';
import 'package:sajilyatra/view/home/staff_home_screen.dart';
import 'package:sajilyatra/view/shift/shift_screen.dart';

Future<void> _open(WidgetTester t) async {
  await t.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(const MaterialApp(home: StaffHomeScreen()));
  await t.pump();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final p = ProfileStore.instance;
    await p.setRole('Commuter');
    await p.setRole('Conductor / Driver');
    await p.setStaffRole('Conductor');
  });

  testWidgets('before the ID is approved the Start shift card is locked', (t) async {
    await ProfileStore.instance.submitId('/tmp/id.jpg'); // pending
    await _open(t);
    expect(find.text('Start shift'), findsOneWidget);
    expect(find.textContaining('Waiting for ID approval'), findsOneWidget);
    await t.tap(find.byKey(const Key('start-shift-card')));
    await t.pump();
    expect(find.byType(ShiftScreen), findsNothing); // locked
  });

  testWidgets('with no ID the card asks for one', (t) async {
    await _open(t);
    expect(find.text('Upload your ID to start.'), findsOneWidget);
  });

  testWidgets('after approval the card opens the shift page', (t) async {
    await ProfileStore.instance.submitId('/tmp/id.jpg');
    await ProfileStore.instance.review(approved: true);
    await _open(t);
    expect(find.text('Pick your route and vehicle'), findsOneWidget);
    await t.tap(find.byKey(const Key('start-shift-card')));
    await t.pumpAndSettle();
    expect(find.byType(ShiftScreen), findsOneWidget);
    expect(find.text('Start shift'), findsOneWidget); // the button
  });

  testWidgets('inbox shows the ID status and activity lists shifts', (t) async {
    await ProfileStore.instance.submitId('/tmp/id.jpg');
    await _open(t);
    await t.tap(find.text('Inbox'));
    await t.pump();
    expect(find.text('We are checking your ID'), findsOneWidget);
    expect(find.byKey(const Key('vehicle-reports-note')), findsOneWidget);

    await t.tap(find.text('Activity'));
    await t.pump();
    expect(find.byKey(const Key('no-shifts')), findsOneWidget);
    await ShiftHistoryStore.instance.add(ShiftRecord(
        vehicleName: 'Micro 12',
        plate: 'Ba 2 Kha 4471',
        from: 'Kalanki',
        to: 'Koteshwor',
        role: 'Conductor',
        startedAt: DateTime(2026, 12, 21, 8, 0),
        endedAt: DateTime(2026, 12, 21, 9, 30)));
    await t.pump();
    expect(find.textContaining('Micro 12'), findsOneWidget);
    expect(find.text('1h 30m'), findsOneWidget);
    ShiftHistoryStore.instance.shifts.clear();
  });
}
