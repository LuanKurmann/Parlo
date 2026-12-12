import 'package:flutter/material.dart';

import '../models/club.dart';
import '../models/settings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';

/// Bildschirm "Mein Bag": Schläger an- und abwählen, eigene anlegen.
///
/// Speichern erledigt der Aufrufer über die Callbacks; der Bildschirm
/// hält nur seine eigene Kopie für die Anzeige.
class BagScreen extends StatefulWidget {
  const BagScreen({
    super.key,
    required this.bag,
    required this.customClubs,
    required this.onBagChanged,
    required this.onAddCustom,
    required this.onDeleteCustom,
    this.distanceUnit = DistanceUnit.meters,
  });

  final List<Club> bag;
  final List<Club> customClubs;
  final ValueChanged<List<Club>> onBagChanged;

  /// Legt einen eigenen Schläger an (Name, Meter) und gibt ihn zurück.
  final Future<Club> Function(String name, int meters) onAddCustom;
  final Future<void> Function(Club club) onDeleteCustom;
  final DistanceUnit distanceUnit;

  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  late List<Club> _bag = [...widget.bag];
  late final List<Club> _custom = [...widget.customClubs];
  final _name = TextEditingController();
  final _distance = TextEditingController();

  @override
  void dispose() {
    // Controller halten Listener; ohne dispose bleiben sie im Speicher.
    _name.dispose();
    _distance.dispose();
    super.dispose();
  }

  bool get _full => _bag.length >= Club.maxInBag;

  /// Alle Schläger, sortiert von lang nach kurz.
  List<Club> get _all =>
      [...Club.standard, ..._custom]
        ..sort((a, b) => b.defaultMeters.compareTo(a.defaultMeters));

  void _setBag(List<Club> bag) {
    // Bag immer von lang nach kurz, wie die Auswahl auf der Karte.
    bag.sort((a, b) => b.defaultMeters.compareTo(a.defaultMeters));
    setState(() => _bag = bag);
    widget.onBagChanged(bag);
  }

  void _toggle(Club club) {
    if (_bag.contains(club)) {
      if (_bag.length == 1) {
        _say('Mindestens ein Schläger bleibt im Bag.');
      } else {
        _setBag([..._bag]..remove(club));
      }
    } else if (_full) {
      _say('Höchstens ${Club.maxInBag} Schläger im Bag.');
    } else {
      _setBag([..._bag, club]);
    }
  }

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Eingegebene Distanz in Metern, null wenn ungültig.
  int? get _enteredMeters {
    final value = int.tryParse(_distance.text.trim());
    if (value == null || value < 1 || value > 350) return null;
    return widget.distanceUnit == DistanceUnit.yards
        ? (value * 0.9144).round()
        : value;
  }

  bool get _canAdd => _name.text.trim().isNotEmpty && _enteredMeters != null;

  Future<void> _add() async {
    final club = await widget.onAddCustom(_name.text.trim(), _enteredMeters!);
    if (!mounted) return;
    setState(() => _custom.add(club));
    _name.clear();
    _distance.clear();
    FocusScope.of(context).unfocus(); // Tastatur zu
    if (!_full) _setBag([..._bag, club]);
  }

  Future<void> _delete(Club club) async {
    await widget.onDeleteCustom(club);
    if (!mounted) return;
    setState(() => _custom.remove(club));
    if (_bag.contains(club)) _setBag([..._bag]..remove(club));
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.distanceUnit;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                const CircleBackButton(),
                const SizedBox(width: 12),
                Text('PROFIL', style: AppTheme.overline),
              ],
            ),
            const SizedBox(height: 14),
            Text('Mein Bag', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            const Text(
              'Diese Schläger stehen auf der Karte zur Wahl.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'IM BAG · ${_bag.length} VON ${Club.maxInBag}',
              style: AppTheme.overline,
            ),
            const SizedBox(height: 10),
            for (final club in _all)
              _ClubTile(
                club: club,
                inBag: _bag.contains(club),
                distance: formatDistance(club.defaultMeters, unit),
                onTap: () => _toggle(club),
                onDelete: club.isCustom ? () => _delete(club) : null,
              ),
            const SizedBox(height: 20),
            Text('EIGENER SCHLÄGER', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _name,
                    maxLength: 14,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      hintText: 'z. B. Holz 5',
                    ),
                    // setState: Der Knopf soll sofort an- oder ausgehen.
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(
                    controller: _distance,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Distanz',
                      suffixText: unit.label,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _canAdd ? _add : null,
                    child: const Text('Hinzufügen'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eine Zeile: Haken, Name, Distanz, bei eigenen ein Löschknopf.
class _ClubTile extends StatelessWidget {
  const _ClubTile({
    required this.club,
    required this.inBag,
    required this.distance,
    required this.onTap,
    this.onDelete,
  });

  final Club club;
  final bool inBag;
  final String distance;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: inBag ? AppColors.greenTint : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          // Feste Höhe: Zeilen mit und ohne Löschknopf (48 px Tippfläche)
          // sind gleich hoch.
          child: Container(
            height: 52,
            padding: const EdgeInsets.fromLTRB(14, 0, 2, 0),
            child: Row(
              children: [
                // Semantics: Bildschirmleser sagen "Eisen 7, ausgewählt".
                Semantics(
                  label: club.label,
                  checked: inBag,
                  excludeSemantics: true,
                  child: Icon(
                    inBag
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: inBag ? AppColors.green : AppColors.textSubtle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    club.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  distance,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    tooltip: '${club.label} löschen',
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: AppColors.danger,
                  )
                else
                  const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
