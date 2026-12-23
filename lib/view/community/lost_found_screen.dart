import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/lost_item_model.dart';
import 'package:sajilyatra/repository/lost_found_store.dart';
import 'package:sajilyatra/view/community/sign_up_prompt.dart';

String _day(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// Lost and found: what passengers lost or found, by route (US 7.4).
class LostFoundScreen extends StatefulWidget {
  final LostFoundStore? store; // tests pass their own
  const LostFoundScreen({super.key, this.store});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  late final _store = widget.store ?? LostFoundStore.instance;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _store.connect();
  }

  Future<void> _new() async {
    if (!await hasAccountOrAsk(context) || !mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => NewLostItemScreen(store: _store)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: kText,
          elevation: 0,
          title: Text(context.tr('Lost and found'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('new-lost-item'),
          backgroundColor: kAccent,
          foregroundColor: kOnAccent,
          onPressed: _new,
          icon: const Icon(Icons.add),
          label: Text(context.tr('New post')),
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              final items = searchLostItems(_store.entries, _query);
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                children: [
                  TextField(
                    key: const Key('lost-search'),
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.tr('Search by route or stop'),
                      filled: true,
                      fillColor: kCard,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Text(context.tr('Nothing posted here yet.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kMuted)),
                    ),
                  for (final i in items)
                    _ItemCard(key: Key('lost-${i.entry.id}'), item: i, store: _store),
                ],
              );
            },
          ),
        ),
      );
}

class _ItemCard extends StatelessWidget {
  final LostItem item;
  final LostFoundStore store;
  const _ItemCard({super.key, required this.item, required this.store});

  void _open(BuildContext context) {
    final photo = store.photoOf(item);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.what,
                  style: const TextStyle(
                      color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  '${sheet.tr(item.found ? 'Found' : 'Lost')} · ${sheet.tr(item.vehicleName)} · ${_day(item.date)}',
                  style: const TextStyle(color: kMuted)),
              if (item.hasPhoto)
                FutureBuilder<Uint8List?>(
                  future: photo,
                  builder: (context, snap) => Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: snap.connectionState != ConnectionState.done
                        ? const Center(child: CircularProgressIndicator())
                        : snap.data == null
                            ? Text(context.tr('The photo could not be loaded.'),
                                style: const TextStyle(color: kMuted))
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.memory(snap.data!,
                                    errorBuilder: (_, _, _) => Text(context
                                        .tr('The photo could not be loaded.')))),
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                  item.contact.isEmpty
                      ? sheet.tr('No contact was given.')
                      : sheet.tr('Contact: {}', [item.contact]),
                  style: const TextStyle(color: kText)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mine = store.isMine(item.entry);
    return Card(
      color: kCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: ListTile(
        onTap: () => _open(context),
        leading: Icon(
            item.found ? Icons.volunteer_activism_outlined : Icons.search,
            color: kViolet),
        title: Text(item.what,
            style: TextStyle(
                color: kText,
                fontWeight: FontWeight.w700,
                decoration:
                    item.returned ? TextDecoration.lineThrough : null)),
        subtitle: Text(
            [
              context.tr(item.returned
                  ? 'Returned'
                  : item.found
                      ? 'Found'
                      : 'Lost'),
              context.tr(item.vehicleName),
              _day(item.date),
            ].join(' · '),
            style: const TextStyle(color: kMuted)),
        trailing: mine && !item.returned
            ? TextButton(
                key: Key('returned-${item.entry.id}'),
                onPressed: () => store.markReturned(item),
                child: Text(context.tr('Mark returned')))
            : item.hasPhoto
                ? const Icon(Icons.photo_outlined, color: kMuted)
                : null,
      ),
    );
  }
}

class NewLostItemScreen extends StatefulWidget {
  final LostFoundStore store;
  final Future<Uint8List?> Function(ImageSource)? pick; // for tests
  const NewLostItemScreen({super.key, required this.store, this.pick});

  @override
  State<NewLostItemScreen> createState() => _NewLostItemScreenState();
}

class _NewLostItemScreenState extends State<NewLostItemScreen> {
  bool _found = false;
  BusRoute _route = BusRoute.all.first;
  late DateTime _date = widget.store.now();
  final _what = TextEditingController(), _contact = TextEditingController();
  Uint8List? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _what.dispose();
    _contact.dispose();
    super.dispose();
  }

  static Future<Uint8List?> _pickPhoto(ImageSource from) async =>
      (await ImagePicker().pickImage(
              source: from, maxWidth: 800, maxHeight: 800, imageQuality: 55))
          ?.readAsBytes();

  Future<void> _addPhoto(ImageSource from) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('This photo cannot be used. Try another one.');
    Uint8List? photo;
    try {
      photo = await (widget.pick ?? _pickPhoto)(from);
      if (photo == null) return; // the user went back
    } catch (e) {
      debugPrint('No photo: $e');
    }
    if (photo == null || photo.length > LostFoundStore.maxPhotoBytes) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
      return;
    }
    if (mounted) setState(() => _photo = photo);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.store.add(
        found: _found,
        what: _what.text,
        vehicleName: _route.vehicleName,
        date: _date,
        contact: _contact.text,
        photo: _photo);
    if (mounted) Navigator.pop(context);
  }

  InputDecoration _box(String label, {String? helper}) => InputDecoration(
        labelText: context.tr(label),
        helperText: helper == null ? null : context.tr(helper),
        helperMaxLines: 2,
        filled: true,
        fillColor: kCard,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: kText,
          elevation: 0,
          title: Text(context.tr('New post'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(spacing: 8, children: [
                for (final (f, label) in [
                  (false, 'I lost something'),
                  (true, 'I found something')
                ])
                  ChoiceChip(
                    key: Key('kind-${f ? 'found' : 'lost'}'),
                    label: Text(context.tr(label)),
                    selected: _found == f,
                    selectedColor: kAccent,
                    backgroundColor: kCard,
                    onSelected: (_) => setState(() => _found = f),
                  ),
              ]),
              const SizedBox(height: 14),
              TextField(
                key: const Key('lost-what'),
                controller: _what,
                maxLength: 80,
                onChanged: (_) => setState(() {}),
                decoration: _box('What is it? For example: black bag'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<BusRoute>(
                isExpanded: true,
                initialValue: _route,
                decoration: _box('Route'),
                items: [
                  for (final r in BusRoute.all)
                    DropdownMenuItem(
                        value: r,
                        child: Text(
                            '${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}')),
                ],
                onChanged: (r) => setState(() => _route = r ?? _route),
              ),
              const SizedBox(height: 14),
              ListTile(
                key: const Key('lost-date'),
                tileColor: kCard,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: kBorder)),
                leading: const Icon(Icons.event, color: kViolet),
                title: Text(context.tr('Date: {}', [_day(_date)])),
                onTap: () async {
                  final now = widget.store.now();
                  final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: now.subtract(const Duration(days: 60)),
                      lastDate: now);
                  if (d != null && mounted) setState(() => _date = d);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('lost-contact'),
                controller: _contact,
                maxLength: 60,
                decoration: _box('How can people reach you? (optional)',
                    helper:
                        'Everyone can see this. Write only what you want to share.'),
              ),
              const SizedBox(height: 8),
              if (_photo != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(_photo!,
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined))),
                ),
              Row(children: [
                Expanded(
                    child: OutlinedButton.icon(
                        key: const Key('lost-camera'),
                        onPressed: () => _addPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(context.tr('Camera')))),
                const SizedBox(width: 10),
                Expanded(
                    child: OutlinedButton.icon(
                        key: const Key('lost-gallery'),
                        onPressed: () => _addPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(context.tr('Gallery')))),
              ]),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('lost-save'),
                onPressed: _saving || _what.text.trim().length < 3 ? null : _save,
                style: FilledButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: kOnAccent,
                    minimumSize: const Size.fromHeight(52)),
                child: Text(context.tr('Post')),
              ),
            ],
          ),
        ),
      );
}
