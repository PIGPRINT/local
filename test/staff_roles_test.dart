import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';
import 'package:sajilyatra/view/staff/conductor_dashboard.dart';
import 'package:sajilyatra/view/staff/driver_dashboard.dart';
import 'package:sajilyatra/view/home.dart';
import 'package:sajilyatra/view/home/staff_home_screen.dart';
import 'package:sajilyatra/view/staff/staff_role_screen.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final p = ProfileStore.instance;
    await p.setRole('Commuter');
    await p.setRole('Conductor / Driver');
  });

  test('staff choose a role once; changing profile type clears it', () async {
    final p = ProfileStore.instance;
    expect(p.staffRole, isNull);
    await p.setStaffRole('Driver');
    expect(p.staffRole, 'Driver');
    await p.setStaffRole('Boss'); // not a real role
    expect(p.staffRole, 'Driver');
    await p.setRole('Commuter');
    expect(p.staffRole, isNull);
  });

  testWidgets('home asks staff for a role first, then opens their Home', (t) async {
    expect(homeScreen(), isA<StaffRoleScreen>());
    await ProfileStore.instance.setStaffRole('Conductor');
    expect(homeScreen(), isA<StaffHomeScreen>());
  });

  testWidgets('choosing a card saves the role', (t) async {
    await t.pumpWidget(MaterialApp(home: const StaffRoleScreen(fromProfile: true)));
    await t.tap(find.text('Conductor'));
    await t.pump();
    expect(ProfileStore.instance.staffRole, 'Conductor');
  });

  final shift = Shift(BusRoute.all.first, Vehicle.all.first, DateTime.now());

  testWidgets('driver dashboard walks the stops and counts trips', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: DriverDashboard(shift: shift, sync: NoStaffSyncRepo())))));
    expect(find.text('Ready to start'), findsOneWidget);
    await t.tap(find.text('Start trip'));
    await t.pump();
    expect(find.text('Next stop'), findsOneWidget);
    await t.tap(find.text('End trip'));
    await t.pump();
    expect(find.text('1'), findsOneWidget); // trips done
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('conductor dashboard prices a group', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: ConductorDashboard(shift: shift, sync: NoStaffSyncRepo())))));
    final one = (t.widget<Text>(find.byKey(const Key('conductorTotal')))).data!;
    await t.tap(find.byIcon(Icons.add_circle_outline));
    await t.pump();
    final two = (t.widget<Text>(find.byKey(const Key('conductorTotal')))).data!;
    expect(one, isNot(two));
    expect(two, contains('2 passenger'));
  });
}
