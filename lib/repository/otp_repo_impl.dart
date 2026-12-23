import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sajilyatra/repository/otp_repo.dart';
import 'package:sajilyatra/repository/otp_service.dart';

/// The code is made on the phone and shown on screen. For tests and for when
/// SMS is not available.
class DemoOtpProvider implements OtpProvider {
  final OtpService _service;
  DemoOtpProvider([OtpService? service]) : _service = service ?? OtpService.instance;

  @override
  Future<String?> send(String phone) async => _service.send(phone);
  @override
  Future<OtpResult> verify(String phone, String code) async =>
      _service.verify(phone, code);
  @override
  int get resendWaitSeconds => _service.resendWaitSeconds;
}

/// Real SMS codes with Firebase Phone sign-in. If Firebase cannot send one
/// (Phone sign-in not switched on in the console, no billing plan, no
/// internet), it falls back to the demo code so sign-up never gets stuck.
/// shortcut: the fallback means a demo code can unlock an account; remove it
/// before a real launch.
class FirebaseOtpProvider implements OtpProvider {
  final _demo = DemoOtpProvider();
  String? _verificationId;
  String? _phone;
  DateTime? _sentAt;
  bool _useDemo = false;

  @override
  Future<String?> send(String phone) async {
    _phone = phone;
    _useDemo = false;
    final sent = Completer<void>();
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+977$phone',
        timeout: const Duration(seconds: 60),
        verificationCompleted: (_) {}, // the user types the code anyway
        verificationFailed: (e) {
          if (!sent.isCompleted) sent.completeError(e);
        },
        codeSent: (id, _) {
          _verificationId = id;
          if (!sent.isCompleted) sent.complete();
        },
        codeAutoRetrievalTimeout: (id) => _verificationId ??= id,
      );
      await sent.future.timeout(const Duration(seconds: 25));
      _sentAt = DateTime.now();
      return null; // a real SMS is on its way
    } catch (e) {
      debugPrint('SMS not sent, using the demo code: $e');
      _useDemo = true;
      return _demo.send(phone);
    }
  }

  @override
  Future<OtpResult> verify(String phone, String code) async {
    if (_useDemo) return _demo.verify(phone, code);
    final id = _verificationId;
    if (id == null || _phone != phone) return OtpResult.none;
    try {
      await FirebaseAuth.instance.signInWithCredential(
          PhoneAuthProvider.credential(verificationId: id, smsCode: code));
      return OtpResult.ok;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'session-expired' || e.code == 'code-expired') {
        return OtpResult.expired;
      }
      return OtpResult.wrong;
    } catch (_) {
      return OtpResult.wrong;
    }
  }

  @override
  int get resendWaitSeconds {
    if (_useDemo) return _demo.resendWaitSeconds;
    if (_sentAt == null) return 0;
    final left = OtpService.resendAfter - DateTime.now().difference(_sentAt!);
    return left.isNegative ? 0 : left.inSeconds + 1;
  }
}
