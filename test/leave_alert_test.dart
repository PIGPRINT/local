import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/leave_alert_store.dart';
import 'package:sajilyatra/repository/leave_notifier.dart';
import 'package:sajilyatra/view/alerts/leave_alerts_screen.dart';

class _Phone implements LeaveNotifier {
  final set = <int, (DateTime, bool)>{}; // what the phone will show
  late void Function(LeaveAction, int) act;
  bool allowed = true;
  @override
  Future<void> start(void Function(LeaveAction, int) onAction) async =>
      act = onAction;
  @override
  Future<bool> askPermission() async => allowed;
  @override
  Future<void> schedule(int id, int alertId, DateTime at,
          {required String title,
          required String body,
          required bool weekly}) async =>
      set[id] = (at, weekly);
  @override
  Future<void> cancel(int id) async => set.remove(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Phone phone;
  late LeaveAlertStore store;
  var ride = 40;
  var now = DateTime(2026, 12, 23, 6); // Wednesday
  final route = BusRoute.kalankiKoteshwor;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ride = 40;
    now = DateTime(2026, 12, 23, 6);
    phone = _Phone();
    store = LeaveAlertStore(
        notifier: phone, predict: (_, _, _, _) async => ride, clock: () => now);
    await store.start();
    await store.refresh(); // let the first update finish
  });

  Future<bool> add([Set<int> days = const {DateTime.wednesday}]) => store.add(
      route: route, from: 'Kalanki', to: 'Koteshwor', arriveBy: 9 * 60, days: days);

  test('tells you to leave before the ride and the wait, every week', () async {
    await add({DateTime.wednesday, DateTime.thursday});
    expect(phone.set.values, [
      (DateTime(2026, 12, 23, 8, 15), true),
      (DateTime(2026, 12, 24, 8, 15), true),
    ]);
  });

  test('more traffic moves it earlier', () async {
    await add();
    ride = 60;
    store.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);
    expect(phone.set.values.single.$1, DateTime(2026, 12, 23, 7, 55));
  });

  test("when it is too late to leave, next week's is set", () async {
    now = DateTime(2026, 12, 23, 8, 40);
    await add();
    expect(phone.set.values.single.$1, DateTime(2026, 12, 30, 8, 15));
  });

  test('snooze, turn off, and opening the trip', () async {
    await add();
    phone.act(LeaveAction.snooze, 1);
    expect(phone.set[10], (DateTime(2026, 12, 23, 6, 5), false));

    // Tapped before the app has a screen: it opens as soon as it does.
    BusRoute? opened;
    phone.act(LeaveAction.open, 1);
    store.onOpenTrip = (r) => opened = r;
    expect(opened, isNull);
    store.openPending();
    expect(opened, route);

    phone.act(LeaveAction.turnOff, 1);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(phone.set, isEmpty);
    expect(store.alerts.single.on, isFalse);
    await store.refresh();
    expect(phone.set, isEmpty); // stays off
  });

  test('is remembered, and deleting clears the phone', () async {
    await add();
    final again = LeaveAlertStore(notifier: _Phone());
    await again.load();
    expect(again.alerts.single.toJson(), store.alerts.single.toJson());
    await store.remove(store.alerts.single);
    expect(phone.set, isEmpty);
  });

  testWidgets('add one on the screen', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    phone.allowed = false;
    await tester.pumpWidget(MaterialApp(home: LeaveAlertsScreen(store: store)));
    await tester.tap(find.byKey(const Key('add-leave-alert')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-leave-alert')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('leave-1')), findsOneWidget);
    expect(find.textContaining('Leave around 08:15'), findsOneWidget);
    expect(find.textContaining('Notifications are off'), findsOneWidget);
    expect(store.alerts.single.days, hasLength(6)); // not Saturday
  });
}
