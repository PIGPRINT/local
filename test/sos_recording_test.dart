import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/sos_recording_model.dart';
import 'package:sajilyatra/repository/emergency_contacts_store.dart';
import 'package:sajilyatra/repository/panic_channel.dart';
import 'package:sajilyatra/repository/evidence_repo.dart';
import 'package:sajilyatra/repository/sos_recorder.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/view/safety/sos_button.dart';
import 'package:sajilyatra/view/safety/sos_recordings_screen.dart';

class FakeChannel extends PanicChannel {
  FakeChannel({this.allowAudio = true, this.serviceStarts = true}) : super.fake();
  final bool allowAudio;
  final bool serviceStarts;
  final started = <({String session, int intervalMs})>[];
  int stopped = 0;

  @override
  Future<bool> requestAudioPermission() async => allowAudio;

  @override
  Future<bool> startSosRecording(String session, int gpsIntervalMs) async {
    if (!serviceStarts) return false;
    started.add((session: session, intervalMs: gpsIntervalMs));
    return true;
  }

  @override
  Future<bool> stopSosRecording() async {
    stopped++;
    return true;
  }
}

class FakeUploader implements EvidenceUploader {
  FakeUploader(this.works);
  final bool works;
  final tried = <String>[];
  @override
  Future<bool> upload(SosRecording recording) async {
    tried.add(recording.id);
    return works;
  }
}

class FakeSos extends SosService {
  @override
  Future<SosOutcome> trigger({
    required List<EmergencyContact> contacts,
    required String name,
    bool silent = false,
  }) async =>
      SosOutcome(List.of(contacts), true, const LatLng(27.69, 85.31));
}

/// Builds `files/sos/ID/...` in a temp folder, like the Android service does.
Future<Directory> makeSession(Directory base, String id,
    {int audioBytes = 0, int gpsLines = 0, DateTime? audioEnds}) async {
  final dir = Directory('${base.path}/sos/$id')..createSync(recursive: true);
  if (audioBytes > 0) {
    final f = File('${dir.path}/audio.m4a')..writeAsBytesSync(List.filled(audioBytes, 1));
    if (audioEnds != null) f.setLastModifiedSync(audioEnds);
  }
  if (gpsLines >= 0) {
    final rows = List.generate(
        gpsLines, (i) => '2026-12-05T12:00:0${i}Z,27.69,85.31,5.0,0.0\n').join();
    File('${dir.path}/gps.csv')
        .writeAsStringSync('time,latitude,longitude,accuracy_m,speed_ms\n$rows');
  }
  return dir;
}

void main() {
  late Directory base;
  late FakeChannel channel;
  late SosRecorder recorder;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.instance.isNepali = false;
    base = Directory.systemTemp.createTempSync('sos_test_');
    channel = FakeChannel();
    recorder = SosRecorder(
      channel: channel,
      baseDir: () async => base,
      clock: () => DateTime(2026, 12, 5, 18, 30, 12),
    );
  });

  tearDown(() => base.deleteSync(recursive: true));

  group('session ids', () {
    test('are made from the time and read back', () {
      final t = DateTime(2026, 12, 5, 18, 30, 12);
      expect(newSessionId(t), '20261205-183012');
      expect(parseSessionId('20261205-183012'), t);
      expect(parseSessionId('not-a-session'), isNull);
    });
  });

  group('recording', () {
    test('starts the Android service with a session and the GPS interval',
        () async {
      expect(await recorder.start(), isTrue);
      expect(recorder.isRecording, isTrue);
      expect(channel.started.single.session, '20261205-183012');
      expect(channel.started.single.intervalMs, 3000); // more often than normal
    });

    test('starting twice does not start a second recording', () async {
      await recorder.start();
      await recorder.start();
      expect(channel.started.length, 1);
    });

    test('without the microphone permission nothing starts', () async {
      recorder = SosRecorder(
          channel: FakeChannel(allowAudio: false), baseDir: () async => base);
      expect(await recorder.start(), isFalse);
      expect(recorder.isRecording, isFalse);
    });

    test('if the service cannot start, it is not "recording"', () async {
      final c = FakeChannel(serviceStarts: false);
      recorder = SosRecorder(channel: c, baseDir: () async => base);
      expect(await recorder.start(), isFalse);
      expect(recorder.isRecording, isFalse);
    });

    test('stopping tells the service once', () async {
      await recorder.start();
      await recorder.stop();
      await recorder.stop();
      expect(recorder.isRecording, isFalse);
      expect(channel.stopped, 1);
    });

    test('it stops by itself after the time limit', () async {
      recorder = SosRecorder(
          channel: channel,
          baseDir: () async => base,
          maxDuration: const Duration(milliseconds: 30));
      await recorder.start();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(recorder.isRecording, isFalse);
      expect(channel.stopped, 1);
    });
  });

  group('saved recordings', () {
    test('are listed newest first with their audio size and GPS points',
        () async {
      await makeSession(base, '20261205-100000',
          audioBytes: 2048,
          gpsLines: 3,
          audioEnds: DateTime(2026, 12, 5, 10, 2, 30));
      await makeSession(base, '20261205-190000', gpsLines: 0); // no audio
      Directory('${base.path}/sos/junk').createSync(recursive: true);

      final list = await recorder.recordings();
      expect(list.map((r) => r.id), ['20261205-190000', '20261205-100000']);

      final old = list.last;
      expect(old.audioBytes, 2048);
      expect(old.gpsPoints, 3);
      expect(old.length, const Duration(minutes: 2, seconds: 30));

      expect(list.first.audioBytes, 0);
      expect(list.first.gpsPoints, 0);
    });

    test('no folder means no recordings', () async {
      expect(await recorder.recordings(), isEmpty);
    });

    test('a recording can be deleted, but not while it is recording', () async {
      await makeSession(base, '20261205-183012', audioBytes: 10, gpsLines: 1);
      await makeSession(base, '20261205-100000', audioBytes: 10, gpsLines: 1);
      await recorder.start(); // session 20261205-183012 is live

      var list = await recorder.recordings();
      await recorder.delete(list.firstWhere((r) => r.id == '20261205-183012'));
      expect((await recorder.recordings()).length, 2); // still there

      await recorder.delete(list.firstWhere((r) => r.id == '20261205-100000'));
      list = await recorder.recordings();
      expect(list.single.id, '20261205-183012');
    });
  });

  group('upload', () {
    test('nothing goes up until an uploader exists', () async {
      await makeSession(base, '20261205-100000', audioBytes: 10, gpsLines: 1);
      expect(await recorder.uploadPending(), 0);
      expect((await recorder.recordings()).single.uploaded, isFalse);
    });

    test('finished recordings go up once; a live one waits', () async {
      await makeSession(base, '20261205-100000', audioBytes: 10, gpsLines: 1);
      await makeSession(base, '20261205-183012', audioBytes: 10, gpsLines: 1);
      await recorder.start(); // 183012 is still recording

      final up = FakeUploader(true);
      expect(await recorder.uploadPending(up), 1);
      expect(up.tried, ['20261205-100000']);

      expect(await recorder.uploadPending(up), 0); // already uploaded
      final done = (await recorder.recordings()).firstWhere((r) => r.id == '20261205-100000');
      expect(done.uploaded, isTrue);
    });

    test('a failed upload is tried again later', () async {
      await makeSession(base, '20261205-100000', audioBytes: 10, gpsLines: 1);
      expect(await recorder.uploadPending(FakeUploader(false)), 0);
      expect(await recorder.uploadPending(FakeUploader(true)), 1);
    });
  });

  group('SOS button', () {
    Future<void> openSos(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            floatingActionButton:
                SosButton(service: FakeSos(), recorder: recorder)),
      ));
      await tester.tap(find.text('SOS'));
      await tester.pump();
    }

    testWidgets('cancelling the countdown records nothing', (tester) async {
      await openSos(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle(const Duration(seconds: 4));
      expect(channel.started, isEmpty);
    });

    testWidgets('the SOS starts recording and the button becomes Stop',
        (tester) async {
      await openSos(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(channel.started.length, 1);
      expect(recorder.isRecording, isTrue);
      expect(find.text('Recording audio and GPS. Tap Stop recording on the map when you are safe.'),
          findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Stop recording'), findsOneWidget);

      await tester.tap(find.text('Stop recording'));
      await tester.pumpAndSettle();
      expect(recorder.isRecording, isFalse);
      expect(channel.stopped, 1);
      expect(find.text('SOS'), findsOneWidget);
    });

    testWidgets('without the microphone the alert still goes and says so',
        (tester) async {
      recorder = SosRecorder(
          channel: FakeChannel(allowAudio: false), baseDir: () async => base);
      await openSos(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(recorder.isRecording, isFalse);
      expect(find.text('SOS alert prepared'), findsOneWidget);
      expect(find.text('Could not start recording. Allow the microphone to record during an SOS.'),
          findsOneWidget);
    });
  });

  group('recordings screen', () {
    testWidgets('lists what was saved', (tester) async {
      await makeSession(base, '20261205-100000', audioBytes: 2048, gpsLines: 3);
      await tester.runAsync(() async {
        await tester.pumpWidget(
            MaterialApp(home: SosRecordingsScreen(recorder: recorder)));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      expect(find.textContaining('2026-12-05 10:00'), findsOneWidget);
      expect(find.textContaining('3 GPS points'), findsOneWidget);
    });

    testWidgets('says so when there are none', (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
            MaterialApp(home: SosRecordingsScreen(recorder: recorder)));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
      expect(find.text('No SOS recordings yet.'), findsOneWidget);
    });
  });
}
