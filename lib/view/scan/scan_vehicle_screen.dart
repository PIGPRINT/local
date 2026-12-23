import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/model/plate_match_model.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/photo_text_reader.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// Take a photo of a number plate or a committee's name and see that
/// vehicle's route, driver and fares (US 3.7).
class ScanVehicleScreen extends StatefulWidget {
  // Tests pass their own photo, reader and crew.
  final Future<String?> Function(ImageSource)? pick;
  final Future<String> Function(String path)? read;
  final StaffSyncRepo? staff;
  const ScanVehicleScreen({super.key, this.pick, this.read, this.staff});

  @override
  State<ScanVehicleScreen> createState() => _ScanVehicleScreenState();
}

class _ScanVehicleScreenState extends State<ScanVehicleScreen> {
  bool _busy = false;
  PhotoMatch? _match;
  String? _error;
  late final _staff = widget.staff ?? StaffSyncRepo.current();

  static Future<String?> _pickPhoto(ImageSource from) async =>
      (await ImagePicker().pickImage(source: from, maxWidth: 2000))?.path;

  Future<void> _scan(ImageSource from) async {
    setState(() => _error = null);
    try {
      final path = await (widget.pick ?? _pickPhoto)(from);
      if (path == null || !mounted) return; // the user went back
      setState(() => _busy = true);
      final text = await (widget.read ?? PhotoTextReader().read)(path);
      if (mounted) setState(() => _match = matchPhotoText(text));
    } catch (e) {
      debugPrint('Could not read the photo: $e');
      if (mounted) {
        setState(() {
          _match = null;
          _error = 'Could not read the photo. Try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final match = _match;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Scan a vehicle'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
                context.tr(
                    'Take a photo of the number plate or the committee name. The photo stays on your phone.'),
                style: const TextStyle(color: kMuted, height: 1.4)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('scan-camera'),
                  onPressed: _busy ? null : () => _scan(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(context.tr('Camera')),
                  style: FilledButton.styleFrom(
                      backgroundColor: kAccent,
                      foregroundColor: kOnAccent,
                      minimumSize: const Size.fromHeight(50)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('scan-gallery'),
                  onPressed: _busy ? null : () => _scan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(context.tr('Gallery')),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: kText,
                      side: const BorderSide(color: kBorder, width: 1.5),
                      minimumSize: const Size.fromHeight(50)),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            if (_busy)
              const Center(child: CircularProgressIndicator(color: kViolet))
            else if (_error != null)
              _note(context.tr(_error!), Icons.error_outline)
            else if (match != null) ...[
              if (match.kind == PhotoMatchKind.none)
                _note(
                    context.tr(
                        'Vehicle not found. Move closer, keep the plate straight and try again.'),
                    Icons.search_off,
                    key: const Key('scan-not-found')),
              if (match.kind == PhotoMatchKind.plateNumbers)
                _note(
                    context.tr(
                        'The letters were hard to read. Check that this plate is the same.'),
                    Icons.info_outline),
              if (match.kind == PhotoMatchKind.committee)
                _note(
                    context.tr('Vehicles of {}',
                        [context.tr(match.vehicles.first.operator)]),
                    Icons.groups_outlined),
              for (final r in match.vehicles) _vehicle(context, r),
            ],
          ],
        ),
      ),
    );
  }

  Widget _note(String text, IconData icon, {Key? key}) => Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Icon(icon, color: kMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: kText))),
        ]),
      );

  Widget _vehicle(BuildContext context, BusRoute r) {
    final style = styleOf(r.type);
    final shift = Shift(r, Vehicle(r.vehicleName, r.plate), DateTime.now());
    return Container(
      key: Key('scan-${r.vehicleName}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder, width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SajilVehicleIcon(style.vehicle, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}',
                  style: const TextStyle(
                      color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${context.tr(r.plate)} · ${context.tr(r.operator)}',
                  style: const TextStyle(color: kMuted)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        StreamBuilder<Crew>(
          stream: _staff.watchCrew(shift),
          builder: (context, snap) => Text(
              snap.data?.driver == null
                  ? context.tr('Driver: not on a shift right now')
                  : context.tr('Driver: {}', [snap.data!.driver!]),
              style: const TextStyle(color: kText)),
        ),
        const Divider(height: 24, color: kBorder),
        Text(context.tr('Fares from {}', [context.tr(r.from)]),
            style: const TextStyle(color: kText, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        for (var i = 1; i < r.stops.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(context.tr(r.stops[i].name))),
              Text('Rs ${calculateFare(r, 0, i).fullFare}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => LiveTrackingScreen(selectPlate: r.plate))),
          icon: const Icon(Icons.map_outlined),
          label: Text(context.tr('Track on map')),
          style: OutlinedButton.styleFrom(
              foregroundColor: kText,
              side: const BorderSide(color: kBorder, width: 1.5),
              minimumSize: const Size.fromHeight(46)),
        ),
      ]),
    );
  }
}
