import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/profile/id_verification_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final role in ['Student', 'Senior Citizen', 'Person with disability']) {
    testWidgets('$role sees only the ID, no profile type choices', (t) async {
      await ProfileStore.instance.setRole('Commuter');
      await ProfileStore.instance.setRole(role);
      await t.pumpWidget(const MaterialApp(home: IdVerificationScreen()));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byKey(const Key('profile-type-label')), findsOneWidget);
      expect(find.text('ID photo'), findsOneWidget);
      await ProfileStore.instance.setRole('Commuter');
    });
  }

  testWidgets('a commuter can still choose a profile type', (t) async {
    await ProfileStore.instance.setRole('Commuter');
    await t.pumpWidget(const MaterialApp(home: IdVerificationScreen()));
    expect(find.byType(ChoiceChip), findsWidgets);
  });
}
