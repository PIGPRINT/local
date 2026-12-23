import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/trip_question.dart';
import 'package:sajilyatra/repository/ai_assistant_service.dart';
import 'package:sajilyatra/repository/voice_input.dart';
import 'package:sajilyatra/view/routes/route_finder_screen.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';

/// "Ask SajilYatra": chat in English or Nepali about routes, stops and fares.
class AssistantScreen extends StatefulWidget {
  final AiAssistantService? service; // tests pass their own
  final VoiceInput? voice;
  const AssistantScreen({super.key, this.service, this.voice});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  late final AiAssistantService _ai = widget.service ?? AiAssistantService();
  final _msgs = <ChatMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final VoiceInput _voice = widget.voice ?? VoiceInput();
  bool _busy = false;
  bool _listening = false;

  static const _ideas = [
    'Which bus goes from Ratnapark to Koteshwor?',
    'How much is the fare for 8 km?',
    'How much discount do students get?',
  ];

  @override
  void dispose() {
    _voice.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    text = text.trim();
    if (text.isEmpty || _busy) return;
    final nepali = AppLanguage.instance.isNepali;
    final fail = context.tr('The assistant is not available right now.');
    setState(() {
      _msgs.add(ChatMessage(text, fromUser: true));
      _input.clear();
      _busy = true;
    });
    _toEnd();
    try {
      final reply = await _ai.ask(_msgs, nepali: nepali);
      if (mounted) setState(() => _msgs.add(ChatMessage(reply, fromUser: false)));
    } on AssistantException catch (e) {
      if (mounted) {
        setState(() => _msgs.add(ChatMessage(
            e.message.isEmpty ? fail : e.message,
            fromUser: false,
            isError: true)));
      }
    }
    if (mounted) setState(() => _busy = false);
    _toEnd();
  }

  // Tap the mic and speak; the words go in the box to check before sending.
  Future<void> _mic() async {
    if (_listening) return _voice.stop();
    final denied = context.tr('Voice input is not available on this phone.');
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _listening = true);
    final ok = await _voice.listen(
      nepali: AppLanguage.instance.isNepali,
      onText: (text, _) {
        if (mounted) _input.text = text;
      },
      onStop: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (code) {
        if (!mounted) return;
        // Show the code too, so a problem can be told apart from silence.
        final why = code == 'error_no_match' || code == 'error_speech_timeout'
            ? context.tr("I didn't hear anything. Try again.")
            : '${context.tr('Voice input did not work.')} ($code)';
        messenger.showSnackBar(SnackBar(content: Text(why)));
      },
    );
    if (!ok && mounted) {
      setState(() => _listening = false);
      messenger.showSnackBar(SnackBar(content: Text(denied)));
    }
  }

  // The trip named in the latest question, if the answer to it has arrived.
  (String, String)? get _trip {
    if (_busy || _msgs.isEmpty || _msgs.last.isError) return null;
    final asked = _msgs.lastWhere((m) => m.fromUser);
    return stopsInQuestion(asked.text);
  }

  Future<void> _openFinder(String from, String to) async {
    final picked = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => RouteFinderScreen(from: from, to: to)));
    if (picked == null || !mounted) return;
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => LiveTrackingScreen(selectPlate: picked.plate)));
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent + 80,
              duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Ask SajilYatra'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: !_ai.isConfigured
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                          context.tr('The assistant is not set up on this build yet.'),
                          key: const Key('assistant-not-set-up'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kMuted)),
                    ),
                  )
                : _msgs.isEmpty
                    ? _welcome(context)
                    : ListView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [
                          for (final m in _msgs) _bubble(m),
                          if (_busy) _typing(),
                          if (_trip case (final from, final to))
                            Align(
                              alignment: Alignment.centerLeft,
                              child: ActionChip(
                                key: const Key('assistant-open-finder'),
                                avatar: const Icon(Icons.search,
                                    size: 18, color: kText),
                                label: Text(context.tr('Open in Route finder')),
                                backgroundColor: kCard,
                                side: const BorderSide(color: kBorder),
                                onPressed: () => _openFinder(from, to),
                              ),
                            ),
                        ],
                      ),
          ),
          _inputBar(context),
        ]),
      ),
    );
  }

  Widget _welcome(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(context.tr('Ask me about buses, stops and fares.'),
              style: const TextStyle(
                  color: kText, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(context.tr('You can write in English or Nepali.'),
              style: const TextStyle(color: kMuted)),
          const SizedBox(height: 16),
          for (final q in _ideas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ActionChip(
                key: Key('idea-$q'),
                label: Text(context.tr(q)),
                backgroundColor: kCard,
                side: const BorderSide(color: kBorder),
                onPressed: () => _send(context.tr(q)),
              ),
            ),
        ],
      );

  Widget _bubble(ChatMessage m) {
    final user = m.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: user ? kAccent : (m.isError ? const Color(0xFFFBE3E0) : kCard),
          borderRadius: BorderRadius.circular(16),
          border: user ? null : Border.all(color: kBorder),
        ),
        child: Text(m.isError ? context.tr(m.text) : m.text,
            style: const TextStyle(color: kText, height: 1.35)),
      ),
    );
  }

  Widget _typing() => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(context.tr('Thinking...'),
              key: const Key('assistant-thinking'),
              style: const TextStyle(color: kMuted)),
        ),
      );

  Widget _inputBar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(children: [
          Expanded(
            child: TextField(
              key: const Key('assistant-input'),
              controller: _input,
              enabled: _ai.isConfigured,
              textInputAction: TextInputAction.send,
              onSubmitted: _send,
              cursorColor: kText,
              decoration: InputDecoration(
                hintText: context.tr(_listening ? 'Listening...' : 'Ask a question'),
                filled: true,
                fillColor: kCard,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: const BorderSide(color: kBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: const BorderSide(color: kBorder)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: const BorderSide(color: kText, width: 1.5)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('assistant-mic'),
            tooltip: context.tr('Speak'),
            onPressed: _ai.isConfigured && !_busy ? _mic : null,
            icon: Icon(_listening ? Icons.stop_circle : Icons.mic,
                color: _listening ? Colors.red : kText),
          ),
          IconButton.filled(
            key: const Key('assistant-send'),
            style: IconButton.styleFrom(
                backgroundColor: kAccent, foregroundColor: kOnAccent),
            onPressed: _busy ? null : () => _send(_input.text),
            icon: const Icon(Icons.send),
          ),
        ]),
      );
}
