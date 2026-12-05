import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/ui/ui.dart';

/// Firma táctil. Encabezado con la etiqueta y "Borrar" a la derecha; lienzo de 160 px
/// como una hoja: fondo claro, borde de 1 px (de acento cuando ya hay firma) y una línea base.
/// Se exporta como PNG con fondo blanco.
class SignaturePad extends StatefulWidget {
  const SignaturePad({super.key, required this.controller, this.height = 160, this.enabled = true});

  final SignatureController controller;
  final double height;
  final bool enabled;

  @override
  State<SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<SignaturePad> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final empty = widget.controller.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Firma de quien recibe', style: text.labelMedium)),
            AppButton.ghost(label: 'Borrar', onPressed: empty || !widget.enabled ? null : widget.controller.clear),
          ],
        ),
        const SizedBox(height: AppSpace.x0_5),
        Semantics(
          label: empty ? 'Recuadro de firma, vacío' : 'Recuadro de firma, firmado',
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              // La firma es un documento: siempre sobre fondo claro, también en modo oscuro.
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: empty ? p.borderStrong : p.accentText,
                width: empty ? AppSize.border : AppSize.focusBorder,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (empty)
                  Center(
                    child: Text('Firme aquí', style: text.bodyMedium?.copyWith(color: const Color(0xFF94A3B8))),
                  ),
                Positioned(left: AppSpace.x3, right: AppSpace.x3, bottom: AppSpace.x4, child: Container(height: 1, color: const Color(0xFFE2E8F0))),
                IgnorePointer(
                  ignoring: !widget.enabled,
                  child: Signature(controller: widget.controller, height: widget.height, backgroundColor: Colors.transparent),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
