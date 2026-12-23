import 'dart:io';

import 'package:share_plus/share_plus.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/sos_service.dart';

/// The text that goes to the authorities. Always English so any office can read it.
String reportSummary(HarassmentReport r) {
  final when = '${r.createdAt.year}-${r.createdAt.month.toString().padLeft(2, '0')}-'
      '${r.createdAt.day.toString().padLeft(2, '0')} ${hhmm(r.createdAt)}';
  final lat = r.latitude, lng = r.longitude;
  final where = (lat == null || lng == null)
      ? 'Location not available'
      : 'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
  return [
    'Harassment report ${r.id}',
    'Time: $when',
    'Route: ${r.routeName}',
    'Vehicle: ${r.vehicleName} (${r.plate})',
    'Location: $where',
    if (r.description.trim().isNotEmpty) 'What happened: ${r.description.trim()}',
    '${r.mediaPaths.length} photo/video file(s) attached',
    'Sent from Sajil Yatra',
  ].join('\n');
}

/// Opens the phone's share sheet with the report text and the photos/videos,
/// so the user can send it to the transit authorities or the transport
/// committee by email or any messaging app. shortcut: the user picks the
/// recipient; a backend could deliver it automatically.
Future<void> shareReport(HarassmentReport r) {
  final files = [
    for (final p in r.mediaPaths)
      if (File(p).existsSync()) XFile(p),
  ];
  return SharePlus.instance.share(ShareParams(
    text: reportSummary(r),
    subject: 'Harassment report ${r.id}',
    files: files,
  ));
}
