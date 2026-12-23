import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads the words in a photo on the phone itself: nothing is uploaded and it
/// works without internet (US 3.7).
class PhotoTextReader {
  /// The text in the photo at [path], Nepali and English letters.
  Future<String> read(String path) async {
    final image = InputImage.fromFilePath(path);
    final out = StringBuffer();
    // iOS can only read English letters with this package.
    for (final script in [
      if (Platform.isAndroid) TextRecognitionScript.devanagiri,
      TextRecognitionScript.latin,
    ]) {
      final reader = TextRecognizer(script: script);
      try {
        out.writeln((await reader.processImage(image)).text);
      } finally {
        await reader.close();
      }
    }
    return out.toString();
  }
}
