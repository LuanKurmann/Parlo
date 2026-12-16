import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/course.dart';
import '../models/course_tee.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Farbe für den Punkt eines Abschlags.
Color teeColor(TeeColor color) => switch (color) {
  TeeColor.white => AppColors.teeWhite,
  TeeColor.yellow => AppColors.teeYellow,
  TeeColor.blue => AppColors.teeBlue,
  TeeColor.red => AppColors.teeRed,
  TeeColor.black => AppColors.teeBlack,
  TeeColor.orange => AppColors.teeOrange,
  TeeColor.green => AppColors.teeGreen,
};

/// Runder Farbpunkt eines Abschlags, mit feinem Rand (sonst sähe man
/// Weiss auf Weiss nicht).
class TeeDot extends StatelessWidget {
  const TeeDot({super.key, required this.color, this.size = 12});

  final TeeColor color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: teeColor(color),
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.borderMuted),
    ),
  );
}

/// „ABSCHLAG“: die Abschläge des Platzes als Knöpfe, dazu „+ Abschlag“.
/// Nochmals tippen auf den gewählten hebt die Wahl auf (null).
class TeeChoice extends StatelessWidget {
  const TeeChoice({
    super.key,
    required this.tees,
    required this.selected,
    required this.onChanged,
    required this.onAdd,
    this.onEdit,
  });

  final List<CourseTee> tees;

  /// Name des gewählten Abschlags, null = keiner.
  final String? selected;
  final ValueChanged<String?> onChanged;
  final VoidCallback onAdd;

  /// „Bearbeiten“ des gewählten Abschlags (Platzansicht). null = kein
  /// Knopf.
  final ValueChanged<CourseTee>? onEdit;

  @override
  Widget build(BuildContext context) {
    final current = tees.where((t) => selected != null && t.isNamed(selected!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Feste Höhe: Erscheint „bearbeiten“, springt nichts.
        SizedBox(
          height: 36,
          child: Row(
            children: [
              const Expanded(child: Text('ABSCHLAG', style: AppTheme.overline)),
              if ((onEdit, current.firstOrNull) case (final edit?, final tee?))
                TextButton.icon(
                  onPressed: () => edit(tee),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text('„${tee.name}“ bearbeiten'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Wrap: Knöpfe nebeneinander, bei Platzmangel auf die nächste
        // Zeile.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tee in tees)
              ChoicePill(
                selected: current.contains(tee),
                onTap: () => onChanged(current.contains(tee) ? null : tee.name),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (tee.color case final color?) ...[
                      TeeDot(color: color),
                      const SizedBox(width: 6),
                    ],
                    Text(tee.name),
                  ],
                ),
              ),
            ChoicePill(
              selected: false,
              onTap: onAdd,
              semanticLabel: 'Abschlag hinzufügen',
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 18, color: AppColors.green),
                  SizedBox(width: 4),
                  Text('Abschlag', style: TextStyle(color: AppColors.green)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Auswahl-Knopf in einer Reihe (Abschläge, Filter).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.semanticLabel,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // container: ein eigener Knoten für den Bildschirmleser, sonst
    // verschmilzt der Knopf mit der Überschrift darüber.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      // Mit eigenem Label den Text darunter nicht doppelt vorlesen.
      excludeSemantics: semanticLabel != null,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.greenTint : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.green : AppColors.surfaceMuted,
              width: selected ? 2 : 1,
            ),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
            // widthFactor 1: so breit wie der Inhalt. (`alignment` am
            // Container würde die ganze Zeile füllen.)
            child: Align(widthFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}

/// Ergebnis des Abschlag-Dialogs: neuer Name und Farbe, oder löschen.
sealed class TeeEdit {}

class TeeSaved extends TeeEdit {
  TeeSaved(this.name, this.color);
  final String name;
  final TeeColor? color;
}

class TeeDeleted extends TeeEdit {}

/// Dialog „Neuer Abschlag“ bzw. „Abschlag bearbeiten“ ([existing]).
/// [taken]: Abschläge des Platzes, deren Namen schon vergeben sind.
Future<TeeEdit?> showTeeDialog(
  BuildContext context, {
  CourseTee? existing,
  required List<CourseTee> taken,
}) => showDialog<TeeEdit>(
  context: context,
  builder: (_) => _TeeDialog(existing: existing, taken: taken),
);

class _TeeDialog extends StatefulWidget {
  const _TeeDialog({required this.existing, required this.taken});

  final CourseTee? existing;
  final List<CourseTee> taken;

  @override
  State<_TeeDialog> createState() => _TeeDialogState();
}

class _TeeDialogState extends State<_TeeDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late TeeColor? _color = widget.existing?.color;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _trimmed => _name.text.trim();

  /// Name schon vergeben (von einem anderen Abschlag)?
  bool get _taken => widget.taken.any(
    (t) => t.isNamed(_trimmed) && !identical(t, widget.existing),
  );

  bool get _valid => _trimmed.isNotEmpty && !_taken;

  void _save() {
    if (_valid) Navigator.of(context).pop(TeeSaved(_trimmed, _color));
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? 'Neuer Abschlag' : 'Abschlag bearbeiten'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: existing == null,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(20)],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: 'z. B. 58 oder Gelb',
                errorText: _taken ? '„$_trimmed“ gibt es schon.' : null,
              ),
            ),
            const SizedBox(height: 18),
            const Text('FARBE (FREIWILLIG)', style: AppTheme.overline),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ColorOption(
                  label: 'Keine',
                  selected: _color == null,
                  onTap: () => setState(() => _color = null),
                  child: const Icon(
                    Icons.block_rounded,
                    size: 20,
                    color: AppColors.textSubtle,
                  ),
                ),
                for (final c in TeeColor.values)
                  _ColorOption(
                    label: c.label,
                    selected: _color == c,
                    onTap: () => setState(() => _color = c),
                    child: TeeDot(color: c, size: 24),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (existing != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(TeeDeleted()),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Löschen'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        TextButton(
          onPressed: _valid ? _save : null,
          child: const Text('Speichern'),
        ),
      ],
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.green : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// „+ Abschlag“: Dialog zeigen und den Platz mit dem neuen Abschlag
/// zurückgeben, dazu dessen Namen. null = abgebrochen.
Future<(CourseLayout, String)?> addTee(
  BuildContext context,
  CourseLayout layout,
) async {
  final edit = await showTeeDialog(context, taken: layout.tees);
  if (edit is! TeeSaved) return null;
  final tee = CourseTee(name: edit.name, color: edit.color);
  return (layout.withTee(tee), tee.name);
}

/// „Bearbeiten“: umbenennen, Farbe ändern oder löschen. Gibt den neuen
/// Platz und den Namen des danach gewählten Abschlags zurück (null nach
/// dem Löschen). null = nichts geändert.
Future<(CourseLayout, String?)?> editTee(
  BuildContext context,
  CourseLayout layout,
  CourseTee tee,
) async {
  final edit = await showTeeDialog(context, existing: tee, taken: layout.tees);
  switch (edit) {
    case null:
      return null;
    case TeeSaved(:final name, :final color):
      return (
        layout.withTee(tee.renamed(name, color), oldName: tee.name),
        name,
      );
    case TeeDeleted():
      // Mit Längen oder Lagen lieber nachfragen: Die wären weg.
      if (tee.lengths.isNotEmpty || tee.positions.isNotEmpty) {
        if (!context.mounted) return null;
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('„${tee.name}“ löschen?'),
            content: const Text(
              'Längen und Lage dieses Abschlags gehen verloren. '
              'Gespielte Runden bleiben.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Abbrechen'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Löschen'),
              ),
            ],
          ),
        );
        if (ok != true) return null;
      }
      return (layout.withoutTee(tee.name), null);
  }
}
