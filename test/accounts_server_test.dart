import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/user_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/otp_repo.dart';
import 'package:sajilyatra/repository/otp_service.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/user_repo.dart';
import 'package:sajilyatra/view/authentication/register_screen.dart';
import 'package:sajilyatra/view/authentication/widgets/otp_step.dart';

/// A server stand-in that keeps accounts in memory.
class FakeDirectory implements UserDirectory {
  final saved = <String, UserRecord>{};
  @override
  Future<UserRecord?> byPhone(String phone) async => saved[phone];
  @override
  Future<UserRecord?> byEmail(String email) async => saved[email.toLowerCase()];
  @override
  Future<void> save(UserRecord user) async => saved[user.id] = user;
  @override
  Future<void> remove(String id) async => saved.remove(id);
}

/// A provider that "sends a real SMS": no code to show on screen.
class SmsProvider implements OtpProvider {
  @override
  Future<String?> send(String phone) async => null;
  @override
  Future<OtpResult> verify(String phone, String code) async =>
      code == '123456' ? OtpResult.ok : OtpResult.wrong;
  @override
  int get resendWaitSeconds => 0;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('accounts on the server and on a shared phone', () {
    test('a new account is copied to the server', () async {
      final dir = FakeDirectory();
      final a = AccountStore(customDirectory: dir);
      await a.register(
          name: 'Kritesh', phone: '9801234567', email: 'k@x.com', role: 'Student');
      await Future<void>.delayed(Duration.zero); // the save is not awaited
      final rec = dir.saved['9801234567']!;
      expect(rec.name, 'Kritesh');
      expect(rec.role, 'Student');
    });

    test('two accounts can share one phone', () async {
      final a = AccountStore(customDirectory: FakeDirectory());
      await a.register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      await a.register(name: 'Aama', phone: '9841111111', email: 'a@x.com');
      expect(a.isRegistered('9801234567'), isTrue);
      expect(a.isRegistered('9841111111'), isTrue);

      await a.switchTo(phone: '9801234567');
      expect(a.name, 'Kritesh');
      await a.switchTo(phone: '9841111111');
      expect(a.name, 'Aama');
    });

    test('both accounts are still there after a restart', () async {
      final a = AccountStore(customDirectory: FakeDirectory());
      await a.register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      await a.register(name: 'Aama', phone: '9841111111', email: 'a@x.com');

      final again = AccountStore(customDirectory: FakeDirectory());
      await again.load();
      expect(again.isRegistered('9801234567'), isTrue);
      expect(again.isRegistered('9841111111'), isTrue);
    });

    test('a number only on the server can log in on a new phone', () async {
      final dir = FakeDirectory();
      await AccountStore(customDirectory: dir)
          .register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      await Future<void>.delayed(Duration.zero);

      final newPhone = AccountStore(customDirectory: dir);
      expect(newPhone.isRegistered('9801234567'), isFalse);
      expect(await newPhone.findAccount('9801234567'), isTrue);
      expect(newPhone.isRegistered('9801234567'), isTrue);
      expect(await newPhone.findAccount('9800000000'), isFalse);
    });

    test('logging in brings back the profile type', () async {
      final dir = FakeDirectory();
      final a = AccountStore(customDirectory: dir);
      await a.register(
          name: 'Aama',
          phone: '9841111111',
          email: 'a@x.com',
          role: 'Senior Citizen');
      await ProfileStore.instance.setRole('Commuter');

      await a.switchTo(phone: '9841111111');
      expect(ProfileStore.instance.role, 'Senior Citizen');
    });

    test('a second Google account no longer replaces the first account', () async {
      final a = AccountStore(customDirectory: FakeDirectory());
      await a.register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      await a.signInWithGoogle(name: 'Sita', email: 'sita@gmail.com');
      expect(a.email, 'sita@gmail.com');
      expect(a.isRegistered('9801234567'), isTrue); // the first one is kept

      await a.signInWithGoogle(name: 'Sita', email: 'SITA@gmail.com'); // same account
      expect(a.known.where((u) => u.name == 'Sita'), hasLength(1));
    });

    test('a Google account found on the server is restored, not recreated',
        () async {
      final dir = FakeDirectory();
      await dir.save(UserRecord(
          name: 'Sita',
          email: 'sita@gmail.com',
          role: 'Student',
          createdAt: DateTime(2026)));
      final a = AccountStore(customDirectory: dir);
      await a.signInWithGoogle(name: 'Sita', email: 'sita@gmail.com');
      expect(ProfileStore.instance.role, 'Student');
      expect(a.loggedIn, isTrue);
    });
  });

  group('sign-up screen', () {
    testWidgets('drivers and conductors get no guest button', (t) async {
      await t.pumpWidget(
          const MaterialApp(home: RegisterScreen(role: 'Conductor / Driver')));
      expect(find.text('Continue as guest'), findsNothing);
    });

    testWidgets('commuters still get the guest button', (t) async {
      await t.pumpWidget(const MaterialApp(home: RegisterScreen(role: 'Commuter')));
      await t.ensureVisible(find.text('Continue as guest'));
      expect(find.text('Continue as guest'), findsOneWidget);
    });
  });

  group('OTP screen', () {
    testWidgets('a real SMS shows no code on screen', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: OtpStep(
        phone: '9801234567',
        provider: SmsProvider(),
        onVerified: () async {},
        onChangeNumber: () {},
      ))));
      await t.pump();
      await t.pump();
      expect(find.textContaining('by SMS'), findsOneWidget);
      expect(find.textContaining('Demo SMS'), findsNothing);
      await t.pumpWidget(const SizedBox()); // cancels the resend timer
    });

    testWidgets('the right code from a real SMS is accepted', (t) async {
      var verified = false;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: OtpStep(
        phone: '9801234567',
        provider: SmsProvider(),
        onVerified: () async => verified = true,
        onChangeNumber: () {},
      ))));
      await t.pump();
      await t.pump();
      await t.enterText(find.byType(TextField), '123456');
      await t.tap(find.text('Verify'));
      await t.pump();
      expect(verified, isTrue);
      await t.pumpWidget(const SizedBox());
    });
  });
}
