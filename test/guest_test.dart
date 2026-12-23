import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';

void main() {
  test('continuing as guest shows no account but keeps it able to log in', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AccountStore();
    await a.register(name: 'Kritesh Singh', phone: '9808830424', email: 'k@x.com');
    expect(a.initials, 'KS');
    await a.continueAsGuest();
    expect(a.loggedIn, isFalse);
    expect(a.name, isNull);
    expect(a.phone, isNull);
    expect(a.initials, '');
    expect(a.isRegistered('9808830424'), isTrue); // still known, can log in
  });

  test('trip history belongs to the account that took the rides', () async {
    SharedPreferences.setMockInitialValues({});
    final acct = AccountStore.instance;
    await acct.register(name: 'A', phone: '9800000001', email: 'a@x.com');
    final h = TripHistoryStore();
    await h.add(TripRecord(
        plate: 'P', vehicleName: 'Bus 1', from: 'X', to: 'Y', type: 'microbus',
        boardedAt: DateTime(2026), leftAt: DateTime(2026)));
    expect(h.trips, hasLength(1));
    await acct.continueAsGuest(); // a guest does not see A's rides
    await h.load();
    expect(h.trips, isEmpty);
    await acct.logIn();
    await acct.switchTo(phone: '9800000001');
    await acct.logIn();
    await h.load();
    expect(h.trips, hasLength(1)); // A's rides are back
  });
}
