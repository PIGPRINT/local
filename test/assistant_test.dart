import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/repository/ai_assistant_service.dart';
import 'package:sajilyatra/view/assistant/assistant_screen.dart';

void main() {
  test('context lists routes, fares and discounts', () {
    final c = buildAssistantContext();
    expect(c, contains('Bus 21'));
    expect(c, contains('Rs 24'));
    expect(c, contains('Student'));
  });

  testWidgets('asking shows the answer', (tester) async {
    Map<String, dynamic>? sent;
    final svc = AiAssistantService(sender: (b) async {
      sent = b;
      return 'Take Bus 21.';
    });
    await tester.pumpWidget(MaterialApp(home: AssistantScreen(service: svc)));
    await tester.enterText(find.byKey(const Key('assistant-input')), 'Which bus?');
    await tester.tap(find.byKey(const Key('assistant-send')));
    await tester.pumpAndSettle();
    expect(find.text('Which bus?'), findsOneWidget);
    expect(find.text('Take Bus 21.'), findsOneWidget);
    expect((sent!['messages'] as List).single['role'], 'user');
  });

  testWidgets('an error shows a message, not a crash', (tester) async {
    final svc = AiAssistantService(
        sender: (b) async => throw const AssistantException('Busy, try again soon'));
    await tester.pumpWidget(MaterialApp(home: AssistantScreen(service: svc)));
    await tester.enterText(find.byKey(const Key('assistant-input')), 'hi');
    await tester.tap(find.byKey(const Key('assistant-send')));
    await tester.pumpAndSettle();
    expect(find.text('Busy, try again soon'), findsOneWidget);
  });

  testWidgets('without setup it says so', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AssistantScreen(service: AiAssistantService())));
    expect(find.byKey(const Key('assistant-not-set-up')), findsOneWidget);
  });
}
