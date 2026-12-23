import 'package:speech_to_text/speech_to_text.dart';

/// Speech to text for the assistant, using the phone's own speech service.
class VoiceInput {
  final _speech = SpeechToText();
  void Function()? _onStop;
  void Function(String code)? _onError;

  /// Starts listening. [onText] gets the words so far; [done] is true for the
  /// last one. [onError] gets the speech service's code, such as
  /// "error_no_match" when it heard no words. Returns false if the phone has no speech service or the
  /// microphone was refused.
  Future<bool> listen({
    required bool nepali,
    required void Function(String text, bool done) onText,
    required void Function() onStop,
    required void Function(String code) onError,
  }) async {
    _onStop = onStop;
    _onError = onError;
    try {
      final ok = await _speech.initialize(
        onStatus: (s) {
          if (s == SpeechToText.doneStatus) _onStop?.call();
        },
        onError: (e) {
          _onError?.call(e.errorMsg);
          _onStop?.call();
        },
      );
      if (!ok) return false;
      await _speech.listen(
        onResult: (r) => onText(r.recognizedWords, r.finalResult),
        listenOptions:
            SpeechListenOptions(localeId: nepali ? 'ne_NP' : 'en_US'),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }
}
