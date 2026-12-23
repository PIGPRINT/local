import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:sajilyatra/model/seat_status_model.dart';
import 'package:sajilyatra/model/shift_model.dart';

/// Who is on a vehicle right now.
class Crew {
  final String? driver;
  final String? conductor;
  final String? issue; // 'Heavy traffic', 'Road blocked', 'Breakdown'...
  const Crew({this.driver, this.conductor, this.issue});
}

/// Shares a vehicle's shift with the other phones: the driver and conductor
/// pair up on the same vehicle, and seat status and problems reach everyone.
/// Firestore document `vehicle_shifts/{plate}`.
abstract class StaffSyncRepo {
  Future<void> join(Shift shift, String role, String name);
  Future<void> leave(Shift shift, String role);
  Future<void> setSeat(Shift shift, SeatStatus status);
  Future<void> setIssue(Shift shift, String? issue);
  Stream<Crew> watchCrew(Shift shift);

  /// Firestore when Firebase started, else one that shares nothing.
  static StaffSyncRepo current() =>
      Firebase.apps.isNotEmpty ? FirestoreStaffSyncRepo() : NoStaffSyncRepo();
}

class NoStaffSyncRepo implements StaffSyncRepo {
  @override
  Future<void> join(Shift shift, String role, String name) async {}
  @override
  Future<void> leave(Shift shift, String role) async {}
  @override
  Future<void> setSeat(Shift shift, SeatStatus status) async {}
  @override
  Future<void> setIssue(Shift shift, String? issue) async {}
  @override
  Stream<Crew> watchCrew(Shift shift) => const Stream.empty();
}

class FirestoreStaffSyncRepo implements StaffSyncRepo {
  static const _wait = Duration(seconds: 6);
  final _docs = FirebaseFirestore.instance.collection('vehicle_shifts');

  DocumentReference<Map<String, dynamic>> _doc(Shift s) =>
      _docs.doc(s.vehicle.plate.replaceAll(' ', '_'));

  Future<void> _run(String what, Future<void> Function() job) async {
    try {
      await job().timeout(_wait);
    } catch (e) {
      debugPrint('Could not $what in Firestore: $e');
    }
  }

  String _field(String role) => role.toLowerCase(); // 'driver' / 'conductor'

  @override
  Future<void> join(Shift shift, String role, String name) => _run(
    'join the shift',
    () => _doc(shift).set({
      _field(role): name,
      'route': '${shift.route.from} - ${shift.route.to}',
      'vehicle': shift.vehicle.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Future<void> leave(Shift shift, String role) => _run(
    'leave the shift',
    () => _doc(shift).set({
      _field(role): FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Future<void> setSeat(Shift shift, SeatStatus status) => _run(
    'save the seat status',
    () => _doc(shift).set({
      'seat': status.name,
      'seatAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Future<void> setIssue(Shift shift, String? issue) => _run(
    'save the problem report',
    () => _doc(shift).set({
      'issue': issue ?? FieldValue.delete(),
      'issueAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Stream<Crew> watchCrew(Shift shift) => _doc(shift).snapshots().map((d) {
    final m = d.data();
    return Crew(
      driver: m?['driver'] as String?,
      conductor: m?['conductor'] as String?,
      issue: m?['issue'] as String?,
    );
  });
}
