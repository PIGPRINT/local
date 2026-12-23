import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/sos_recording_model.dart';
import 'package:sajilyatra/repository/sos_recorder.dart';
import 'package:sajilyatra/repository/sos_service.dart';

String _size(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).round()} KB'
    : '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';

String _length(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// The audio and GPS recordings made during SOS (US 2.6). They live in the
/// app's private folder, so only this app, and so only the user, can open them.
class SosRecordingsScreen extends StatefulWidget {
  final SosRecorder? recorder; // tests pass their own
  const SosRecordingsScreen({super.key, this.recorder});

  @override
  State<SosRecordingsScreen> createState() => _SosRecordingsScreenState();
}

class _SosRecordingsScreenState extends State<SosRecordingsScreen> {
  SosRecorder get _rec => widget.recorder ?? SosRecorder.instance;
  late Future<List<SosRecording>> _list = _rec.recordings();

  void _reload() => setState(() => _list = _rec.recordings());

  Future<void> _delete(SosRecording r) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete this recording?')),
        content: Text(context.tr('The audio and the GPS log will be erased from this phone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('Delete'))),
        ],
      ),
    );
    if (yes != true) return;
    await _rec.delete(r);
    _reload();
  }

  Future<void> _share(SosRecording r) => SharePlus.instance.share(ShareParams(
        text: 'SOS recording ${r.id}',
        files: [
          if (r.audioBytes > 0) XFile(r.audioFile.path),
          if (r.gpsPoints > 0) XFile(r.gpsFile.path),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('SOS recordings'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: FutureBuilder<List<SosRecording>>(
          future: _list,
          builder: (context, snap) {
            final items = snap.data;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                    context.tr(
                        'Saved only on this phone, where no other app can open them. Uploading to secure cloud storage is not set up yet.'),
                    style: const TextStyle(color: kMuted)),
                const SizedBox(height: 12),
                if (items == null)
                  const Center(child: CircularProgressIndicator(color: kViolet))
                else if (items.isEmpty)
                  Text(context.tr('No SOS recordings yet.'))
                else
                  for (final r in items)
                    Card(
                      color: kCard,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: kBorder, width: 1.5),
                      ),
                      child: ListTile(
                        leading: Icon(
                            r.audioBytes > 0 ? Icons.mic : Icons.mic_off,
                            color: kViolet),
                        title: Text(
                            '${r.startedAt.year}-${r.startedAt.month.toString().padLeft(2, '0')}-${r.startedAt.day.toString().padLeft(2, '0')} ${hhmm(r.startedAt)}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(context.tr(
                            'Audio {} · {} · {} GPS points',
                            [r.audioBytes > 0 ? _size(r.audioBytes) : context.tr('none'), _length(r.length), r.gpsPoints])),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              tooltip: context.tr('Share'),
                              icon: const Icon(Icons.ios_share),
                              onPressed: () => _share(r)),
                          IconButton(
                              tooltip: context.tr('Delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(r)),
                        ]),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
