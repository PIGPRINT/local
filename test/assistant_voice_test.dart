import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/trip_question.dart';
import 'package:sajilyatra/repository/ai_assistant_service.dart';
import 'package:sajilyatra/repository/voice_input.dart';
import 'package:sajilyatra/view/assistant/assistant_screen.dart';

class _FakeVoice extends VoiceInput {
  final String? says; // null = no speech service
  _FakeVoice(this.says);

  @override
  Future<bool> listen({
    required bool nepali,
    required void Function(String text, bool done) onText,
    required void Function() onStop,
    required void Function(String code) onError,
  }) async {
    if (says == null) return false;
    onText(says!, true);
    onStop();
    return true;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  test('finds the start and end stop in a question', () {
    expect(stopsInQuestion('Kalanki to Koteshwor by cheapest micro'),
        ('Kalanki', 'Koteshwor'));
    expect(stopsInQuestion('How do I get to Koteshwor from Kalanki?'),
        ('Kalanki', 'Koteshwor'));
    expect(stopsInQuestion('कोटेश्वर जाने कलंकीबाट'), ('Kalanki', 'Koteshwor'));
    expect(stopsInQuestion('Is there a bus to Koteshwor?'), isNull);
  });

  testWidgets('speaking fills the box and only Send asks',
      (tester) async {
    final svc = AiAssistantService(sender: (b) async => 'Take Micro 12.');
    await tester.pumpWidget(MaterialApp(
        home: AssistantScreen(
            service: svc, voice: _FakeVoice('Kalanki to Koteshwor'))));
    await tester.tap(find.byKey(const Key('assistant-mic')));
    await tester.pumpAndSettle();
    expect(find.text('Kalanki to Koteshwor'), findsOneWidget);
    expect(find.text('Take Micro 12.'), findsNothing);
    await tester.tap(find.byKey(const Key('assistant-send')));
    await tester.pumpAndSettle();
    expect(find.text('Take Micro 12.'), findsOneWidget);
    expect(find.byKey(const Key('assistant-open-finder')), findsOneWidget);
  });

  testWidgets('a phone without speech says so', (tester) async {
    final svc = AiAssistantService(sender: (b) async => '');
    await tester.pumpWidget(MaterialApp(
        home: AssistantScreen(service: svc, voice: _FakeVoice(null))));
    await tester.tap(find.byKey(const Key('assistant-mic')));
    await tester.pump();
    expect(find.text('Voice input is not available on this phone.'),
        findsOneWidget);
  });
}
