import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/ui/ui.dart';
import '../../domain/entities/delivery_evidence.dart';

class IncidentDraft {
  const IncidentDraft(this.reason, this.notes);
  final IncidentReason reason;
  final String notes;
}

/// Hoja inferior para reportar por qué no se pudo entregar.
/// Motivos como lista de opciones de 48 px (más fácil de acertar que chips), comentario y
/// botón de confirmación en terracota.
Future<IncidentDraft?> showIncidentSheet(BuildContext context) {
  return showModalBottomSheet<IncidentDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _IncidentSheet(),
  );
}

class _IncidentSheet extends StatefulWidget {
  const _IncidentSheet();

  @override
  State<_IncidentSheet> createState() => _IncidentSheetState();
}

class _IncidentSheetState extends State<_IncidentSheet> {
  IncidentReason? _reason;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final needsText = _reason == IncidentReason.other;
    final valid = _reason != null && (!needsText || _notes.text.trim().length >= 5);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSpace.x3, 0, AppSpace.x3, AppSpace.x3 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Reportar incidencia', style: text.titleMedium),
          const SizedBox(height: AppSpace.x0_5),
          Text('La parada queda marcada y tu supervisor lo ve al instante.', style: text.bodySmall),
          const SizedBox(height: AppSpace.x2),
          Text('Motivo', style: text.labelMedium),
          const SizedBox(height: AppSpace.x1),
          DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: p.border), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Column(
              children: [
                for (final (i, r) in IncidentReason.values.indexed) ...[
                  if (i > 0) const Divider(),
                  _ReasonOption(reason: r, selected: _reason == r, onTap: () => setState(() => _reason = r)),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          AppTextField(
            label: needsText ? 'Describe qué pasó' : 'Comentario',
            optional: !needsText,
            controller: _notes,
            maxLines: 3,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.x1),
          AppButton(
            variant: AppButtonVariant.destructiveFilled,
            label: 'Registrar incidencia',
            onPressed: valid ? () => Navigator.of(context).pop(IncidentDraft(_reason!, _notes.text.trim())) : null,
          ),
        ],
      ),
    );
  }
}

class _ReasonOption extends StatelessWidget {
  const _ReasonOption({required this.reason, required this.selected, required this.onTap});
  final IncidentReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSize.control,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1_5),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    reason.label,
                    style: context.text.bodyMedium?.copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
                  ),
                ),
                Icon(
                  selected ? Symbols.radio_button_checked : Symbols.radio_button_unchecked,
                  color: selected ? p.accentText : p.borderStrong,
                  size: AppSize.icon,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
