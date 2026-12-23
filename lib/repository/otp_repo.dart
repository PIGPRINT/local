import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:sajilyatra/repository/otp_service.dart';
import 'package:sajilyatra/repository/otp_repo_impl.dart';

/// How a login / sign-up code is sent and checked.
abstract class OtpProvider {
  /// Sends a code to the 10-digit [phone]. Returns the code when it could not
  /// be texted (so the screen can show it as a demo SMS), or null when a real
  /// SMS was sent.
  Future<String?> send(String phone);
  Future<OtpResult> verify(String phone, String code);
  int get resendWaitSeconds;

  /// Real SMS through Firebase when it is running, else the on-screen demo code.
  static OtpProvider current() =>
      Firebase.apps.isNotEmpty ? _firebase : DemoOtpProvider();
  static final _firebase = FirebaseOtpProvider();
}
