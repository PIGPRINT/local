import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/view/safety/reports_screen.dart';

const _videoEndings = ['.mp4', '.mov', '.3gp', '.mkv', '.webm', '.avi'];
bool isVideoPath(String path) =>
    _videoEndings.any((e) => path.toLowerCase().endsWith(e));

/// Report harassment with photo or video evidence (US 2.5). The route,
/// vehicle and GPS time are filled in; the user only describes what happened.
class ReportScreen extends StatefulWidget {
  final BusRoute? route; // the vehicle the user was looking at, if any
  final SosService? sos; // tests pass a fake one
  final ReportStore? store;
  const ReportScreen({super.key, this.route, this.sos, this.store});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _maxFiles = 6;

  final _description = TextEditingController();
  final _picker = ImagePicker();
  final _media = <XFile>[];
  late BusRoute _route = widget.route ?? BusRoute.all.first;
  final _startedAt = DateTime.now(); // the GPS timestamp
  LatLng? _position;
  bool _findingLocation = true;
  bool _saving = false;
  String? _error; // a key into the translation table

  ReportStore get _store => widget.store ?? ReportStore.instance;

  @override
  void initState() {
    super.initState();
    (widget.sos ?? SosService()).currentPosition().then((p) {
      if (mounted) {
        setState(() {
          _position = p;
          _findingLocation = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _add(Future<List<XFile>> Function() pick) async {
    try {
      final files = await pick();
      if (!mounted || files.isEmpty) return;
      setState(() {
        for (final f in files) {
          if (_media.length < _maxFiles) _media.add(f);
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr('Could not open the photo picker.'))));
    }
  }

  Future<List<XFile>> _single(Future<XFile?> Function() pick) async {
    final f = await pick();
    return f == null ? [] : [f];
  }

  /// Copies the evidence into the app's own folder so it is still there when
  /// the picker's temporary files are cleaned up.
  Future<List<String>> _keepMedia(String id) async {
    if (_media.isEmpty) return [];
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/reports/$id');
    await dir.create(recursive: true);
    final kept = <String>[];
    for (var i = 0; i < _media.length; i++) {
      final name = _media[i].path.split(RegExp(r'[\\/]')).last;
      final target = '${dir.path}/${i + 1}_$name';
      await File(_media[i].path).copy(target);
      kept.add(target);
    }
    return kept;
  }

  Future<void> _submit() async {
    if (_description.text.trim().length < 10 && _media.isEmpty) {
      return setState(() =>
          _error = 'Describe what happened, or add a photo or video.');
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      var id = newReportId(_startedAt, Random.secure());
      while (_store.byId(id) != null) {
        id = newReportId(_startedAt, Random.secure());
      }
      final report = HarassmentReport(
        id: id,
        createdAt: _startedAt,
        routeName: '${_route.from} → ${_route.to}',
        vehicleName: _route.vehicleName,
        plate: _route.plate,
        latitude: _position?.latitude,
        longitude: _position?.longitude,
        description: _description.text.trim(),
        mediaPaths: await _keepMedia(id),
      );
      await _store.add(report);
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  ReportDetailScreen(reportId: id, justSubmitted: true, store: _store)));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save the report. Try again.';
      });
    }
  }

  Widget _thumb(XFile f) {
    final video = isVideoPath(f.path);
    return Stack(
      children: [
        Container(
          width: 84,
          height: 84,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: video
              ? const Icon(Icons.videocam_outlined, size: 32, color: kMuted)
              : Image.file(File(f.path),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.image_outlined, color: kMuted)),
        ),
        Positioned(
          right: 8,
          top: 0,
          child: InkWell(
            onTap: () => setState(() => _media.remove(f)),
            child: const CircleAvatar(
                radius: 11,
                backgroundColor: kText,
                child: Icon(Icons.close, size: 14, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _pickerButton(IconData icon, String label, VoidCallback onTap) =>
      Expanded(
        child: OutlinedButton(
          onPressed: _media.length >= _maxFiles ? null : onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: kText,
            side: const BorderSide(color: kBorder, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          child: Column(children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = _position;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Report harassment'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
                context.tr(
                    'Tell us what happened. The route, vehicle and time are filled in for you.'),
                style: const TextStyle(color: kMuted)),
            const SizedBox(height: 16),
            DropdownButtonFormField<BusRoute>(
              initialValue: _route,
              decoration: InputDecoration(
                labelText: context.tr('Vehicle'),
                filled: true,
                fillColor: kCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: [
                for (final r in BusRoute.all)
                  DropdownMenuItem(
                      value: r,
                      child: Text(
                          '${context.tr(r.vehicleName)} · ${context.tr(r.plate)}')),
              ],
              onChanged: (r) => setState(() => _route = r!),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      context.tr('Route: {}', [
                        '${context.tr(_route.from)} → ${context.tr(_route.to)}'
                      ]),
                      style: const TextStyle(color: kText)),
                  const SizedBox(height: 4),
                  Text(
                      context.tr('Time: {}', [
                        '${_startedAt.year}-${_startedAt.month.toString().padLeft(2, '0')}-${_startedAt.day.toString().padLeft(2, '0')} ${hhmm(_startedAt)}'
                      ]),
                      style: const TextStyle(color: kText)),
                  const SizedBox(height: 4),
                  Text(
                      _findingLocation
                          ? context.tr('Getting your location…')
                          : p == null
                              ? context.tr('Location not available')
                              : context.tr('Location: {}', [
                                  '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}'
                                ]),
                      style: const TextStyle(color: kText)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _description,
              maxLines: 4,
              style: const TextStyle(color: kText),
              cursorColor: kViolet,
              decoration: InputDecoration(
                hintText: context.tr('What happened?'),
                hintStyle: const TextStyle(color: kMuted),
                filled: true,
                fillColor: kCard,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kBorder, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kViolet, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(context.tr('Photos and videos'),
                style: const TextStyle(
                    color: kText, fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Row(children: [
              _pickerButton(
                  Icons.photo_camera_outlined,
                  context.tr('Take photo'),
                  () => _add(() => _single(
                      () => _picker.pickImage(source: ImageSource.camera, imageQuality: 85)))),
              const SizedBox(width: 8),
              _pickerButton(
                  Icons.videocam_outlined,
                  context.tr('Record video'),
                  () => _add(() => _single(
                      () => _picker.pickVideo(source: ImageSource.camera)))),
              const SizedBox(width: 8),
              _pickerButton(Icons.photo_library_outlined,
                  context.tr('Choose from gallery'),
                  () => _add(() => _picker.pickMultipleMedia(limit: _maxFiles))),
            ]),
            if (_media.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [for (final f in _media) _thumb(f)]),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(context.tr(_error!),
                    style: TextStyle(color: Colors.red.shade700)),
              ),
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAccent,
                  foregroundColor: kOnAccent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28)),
                ),
                child: Text(context.tr('Submit report'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
