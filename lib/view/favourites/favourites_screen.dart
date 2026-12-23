import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';

/// "My favourites": the saved routes and stops, with a way to rename or remove
/// each one (US 4.6). Tapping one closes the screen and returns it, so the map
/// can open it.
class FavouritesScreen extends StatelessWidget {
  final FavouritesStore? store; // tests pass their own
  const FavouritesScreen({super.key, this.store});

  Future<void> _rename(BuildContext context, FavouritesStore s, Favourite f) async {
    final name = await showDialog<String>(
        context: context, builder: (_) => _RenameDialog(f.name));
    if (name != null) await s.rename(f, name);
  }

  @override
  Widget build(BuildContext context) {
    final s = store ?? FavouritesStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('My favourites'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => s.items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                        context.tr('No favourites yet. Tap the heart on a vehicle or a stop to save it.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kMuted, height: 1.4)),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    for (final f in s.items)
                      Card(
                        color: kCard,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: kBorder, width: 1.5),
                        ),
                        child: ListTile(
                          key: Key('fav-${f.id}'),
                          leading: f.route != null
                              ? SajilVehicleIcon(sajilVehicleOf(f.route!.type), size: 28)
                              : const Icon(Icons.place_outlined, color: kViolet),
                          title: Text(context.tr(f.name),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(context.tr(f.kind == FavouriteKind.route
                              ? 'Route'
                              : 'Stop')),
                          onTap: () => Navigator.pop(context, f),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              key: Key('rename-${f.id}'),
                              tooltip: context.tr('Rename'),
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _rename(context, s, f),
                            ),
                            IconButton(
                              key: Key('remove-${f.id}'),
                              tooltip: context.tr('Remove from favourites'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => s.remove(f),
                            ),
                          ]),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Owns its text box, so the box is only thrown away once the dialog is gone.
class _RenameDialog extends StatefulWidget {
  final String current;
  const _RenameDialog(this.current);

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Rename favourite')),
      content: TextField(
        key: const Key('rename-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration:
            InputDecoration(hintText: context.tr('For example: Home to college')),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('Cancel'))),
        TextButton(
            key: const Key('rename-save'),
            onPressed: () => Navigator.pop(context, _controller.text),
            child: Text(context.tr('Save'))),
      ],
    );
  }
}
