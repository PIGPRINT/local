import 'package:flutter/material.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/model/shift_record_model.dart';
import 'package:sajilyatra/repository/shift_history_store.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/profile/id_verification_screen.dart';
import 'package:sajilyatra/viewmodel/shift_view_model.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/view/staff/conductor_dashboard.dart';
import 'package:sajilyatra/view/staff/driver_dashboard.dart';

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key});

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  var _vm = ShiftViewModel(
    isVerified: ProfileStore.instance.isVerifiedConductor,
  );
  final _sync = StaffSyncRepo.current();
  Shift? _joined; // the shift this phone has told the others about
  Stream<Crew>? _crew;

  String get _role => ProfileStore.instance.staffRole ?? 'Driver';

  @override
  void initState() {
    super.initState();
    _vm.addListener(_shareShift);
  }

  /// Tells the server when this phone starts or ends a shift, so the driver and
  /// conductor of one vehicle can see each other.
  void _shareShift() {
    final s = _vm.shift;
    if (s != null && _joined == null) {
      _joined = s;
      _crew = _sync.watchCrew(s);
      _sync.join(s, _role, AccountStore.instance.name ?? _role);
    } else if (s == null && _joined != null) {
      _sync.leave(_joined!, _role);
      _sync.setIssue(_joined!, null);
      _joined = null;
      _crew = null;
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const IdVerificationScreen()),
    );
    if (!mounted) return;
    // A shift cannot be running here (it needs a verified conductor), so a fresh view model is safe.
    setState(() {
      _vm.removeListener(_shareShift);
      _vm.dispose();
      _vm = ShiftViewModel(
        isVerified: ProfileStore.instance.isVerifiedConductor,
      );
      _vm.addListener(_shareShift);
    });
  }

  /// Ends the shift and keeps it in the Activity list.
  Future<void> _endShift() async {
    final s = _vm.shift;
    await _vm.end();
    if (s == null) return;
    await ShiftHistoryStore.instance.add(ShiftRecord(
      vehicleName: s.vehicle.name,
      plate: s.vehicle.plate,
      from: s.route.from,
      to: s.route.to,
      role: _role,
      startedAt: s.startedAt,
      endedAt: DateTime.now(),
    ));
  }

  @override
  void dispose() {
    _vm.removeListener(_shareShift);
    _vm.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: kMuted),
    floatingLabelStyle: const TextStyle(color: kViolet),
    filled: true,
    fillColor: kCard,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder, width: 1.5),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder, width: 1.5),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kViolet, width: 2),
    ),
  );

  String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final p = _vm.lastPoint;
        return PopScope(
          canPop: !_vm.isActive,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(context.tr('End your shift before leaving.')),
                ),
              );
            }
          },
          child: Scaffold(
            backgroundColor: kBg,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: kText,
              elevation: 0,
              title: Text(
                context.tr(
                  _role == 'Driver' ? 'Driver shift' : 'Conductor shift',
                ),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (!_vm.isVerified)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: kCardActive,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kAccent, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Only verified conductors can start a shift.',
                            ),
                            style: const TextStyle(
                              color: kText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr(
                              'Choose the Conductor / Driver profile and upload your ID to get verified.',
                            ),
                            style: const TextStyle(color: kMuted),
                          ),
                          TextButton(
                            onPressed: _openProfile,
                            child: Text(context.tr('Verify my ID')),
                          ),
                        ],
                      ),
                    ),
                  DropdownButtonFormField<BusRoute>(
                    initialValue: _vm.route,
                    decoration: _decoration(context.tr('Route')),
                    items: [
                      for (final r in BusRoute.all)
                        DropdownMenuItem(
                          value: r,
                          child: Text(
                            '${context.tr(r.from)} → ${context.tr(r.to)}',
                          ),
                        ),
                    ],
                    onChanged: _vm.isActive ? null : (r) => _vm.selectRoute(r!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<Vehicle>(
                    initialValue: _vm.vehicle,
                    decoration: _decoration(context.tr('Vehicle')),
                    items: [
                      for (final v in Vehicle.all)
                        DropdownMenuItem(
                          value: v,
                          child: Text(
                            '${context.tr(v.name)} · ${context.tr(v.plate)}',
                          ),
                        ),
                    ],
                    onChanged: _vm.isActive
                        ? null
                        : (v) => _vm.selectVehicle(v!),
                  ),
                  const SizedBox(height: 24),
                  if (_vm.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _vm.error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  if (_vm.isActive)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: kCardActive,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kAccent, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('Shift is live'),
                            style: TextStyle(
                              color: kText,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr('Since {} · {} updates sent', [
                              _hhmm(_vm.shift!.startedAt),
                              _vm.broadcastCount,
                            ]),
                            style: const TextStyle(color: kMuted),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p == null
                                ? context.tr('Waiting for GPS…')
                                : '${p.position.latitude.toStringAsFixed(5)}, ${p.position.longitude.toStringAsFixed(5)} · ${context.tr('{} km/h', [p.speedKmh.round()])}',
                            style: const TextStyle(color: kText),
                          ),
                          if (_vm.correctedMetres > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              context.tr('Corrected to the road ({} m)', [
                                _vm.correctedMetres,
                              ]),
                              style: const TextStyle(color: kMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  if (_vm.isActive && _crew != null)
                    StreamBuilder<Crew>(
                      stream: _crew,
                      builder: (context, snap) {
                        final c = snap.data;
                        final other = _role == 'Driver'
                            ? c?.conductor
                            : c?.driver;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            other == null
                                ? context.tr(
                                    _role == 'Driver'
                                        ? 'No conductor on this vehicle yet'
                                        : 'No driver on this vehicle yet',
                                  )
                                : context.tr(
                                    _role == 'Driver'
                                        ? 'Conductor on board: {}'
                                        : 'Driver on board: {}',
                                    [other],
                                  ),
                            style: const TextStyle(color: kMuted),
                          ),
                        );
                      },
                    ),
                  if (_vm.isActive)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: _role == 'Driver'
                          ? DriverDashboard(shift: _vm.shift!, sync: _sync)
                          : ConductorDashboard(shift: _vm.shift!, sync: _sync),
                    ),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _vm.isActive ? _endShift : _vm.start,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _vm.isActive ? kText : kAccent,
                        foregroundColor: _vm.isActive
                            ? Colors.white
                            : kOnAccent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Text(
                        context.tr(_vm.isActive ? 'End shift' : 'Start shift'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
