import 'package:flutter/material.dart';

import '../models/penalty.dart';
import '../theme/app_colors.dart';
import 'pfiff.dart';
import 'speech_bubble.dart';

/// Die Arten, die man wählen kann (ohne das allgemeine "Strafschlag").
const choosablePenalties = [
  PenaltyType.water,
  PenaltyType.outOfBounds,
  PenaltyType.lostBall,
  PenaltyType.unplayable,
  PenaltyType.ruleBreach,
];

/// Symbol je Art. Gehört zur Anzeige, deshalb hier und nicht im Modell.
IconData penaltyIcon(PenaltyType type) => switch (type) {
  PenaltyType.water => Icons.water_drop_rounded,
  PenaltyType.outOfBounds => Icons.fence_rounded,
  PenaltyType.lostBall => Icons.search_off_rounded,
  PenaltyType.unplayable => Icons.block_rounded,
  PenaltyType.ruleBreach => Icons.gavel_rounded,
  PenaltyType.other => Icons.add_rounded,
  PenaltyType.outOfBoundsDrop => Icons.fence_rounded,
};

/// Öffnet das Blatt "Strafschlag". Gibt die gewählte Art zurück, null =
/// nichts gewählt (weggewischt oder ×).
///
/// [penalties] sind die Strafen auf diesem Loch; antippen entfernt eine
/// über [onRemove] (das Blatt bleibt dabei offen).
Future<PenaltyType?> showPenaltySheet(
  BuildContext context, {
  required List<PenaltyType> penalties,
  required ValueChanged<int> onRemove,
}) => showModalBottomSheet<PenaltyType>(
  context: context,
  isScrollControlled: true,
  // Weiss wie im Prototyp (Material 3 würde die Fläche grünlich tönen).
  backgroundColor: AppColors.surface,
  builder: (context) => PenaltySheet(penalties: penalties, onRemove: onRemove),
);

/// Inhalt des Blatts: Pfiff, fünf Arten, Liste der Strafen auf dem Loch.
class PenaltySheet extends StatefulWidget {
  const PenaltySheet({
    super.key,
    required this.penalties,
    required this.onRemove,
  });

  final List<PenaltyType> penalties;
  final ValueChanged<int> onRemove;

  @override
  State<PenaltySheet> createState() => _PenaltySheetState();
}

class _PenaltySheetState extends State<PenaltySheet> {
  // Eigene Kopie: Das Blatt ist ein eigener Bildschirm-Teil und bekommt
  // Änderungen am Loch nicht automatisch mit. Beim Entfernen passen wir
  // die Kopie selbst an und melden es nach aussen.
  late final List<PenaltyType> _penalties = [...widget.penalties];

  void _remove(int index) {
    setState(() => _penalties.removeAt(index));
    widget.onRemove(index);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Pfiff(mood: PfiffMood.sad, size: 64),
                const SizedBox(width: 8),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: SpeechBubble(
                      text: 'Passiert den Besten. Was war es?',
                      color: AppColors.background,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Schliessen',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceMuted,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // 3 Kacheln pro Zeile; Wrap bricht selbst um.
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 8.0;
                final width = (constraints.maxWidth - 2 * gap) / 3;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final type in choosablePenalties)
                      SizedBox(
                        width: width,
                        child: _TypeTile(
                          type: type,
                          onTap: () => Navigator.pop(context, type),
                        ),
                      ),
                  ],
                );
              },
            ),
            if (_penalties.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Auf diesem Loch:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  for (final (i, p) in _penalties.indexed)
                    Semantics(
                      label: '${p.label} entfernen',
                      button: true,
                      excludeSemantics: true,
                      child: ActionChip(
                        onPressed: () => _remove(i),
                        backgroundColor: AppColors.dangerTint,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        label: Text(
                          '${p.label} +${p.strokes}  ×',
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({required this.type, required this.onTap});

  final PenaltyType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strokes = type.strokes == 1
        ? '+1 Schlag'
        : '+${type.strokes} Schläge';
    return Semantics(
      label: '${type.label}, $strokes',
      button: true,
      excludeSemantics: true,
      child: _tile(strokes),
    );
  }

  Widget _tile(String strokes) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.dangerTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(penaltyIcon(type), color: AppColors.danger),
              ),
              const SizedBox(height: 6),
              Text(
                type.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                strokes,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
