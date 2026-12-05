import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/ui/ui.dart';

/// Foto de evidencia. Vacía: un recuadro de 88 px con borde y la acción "Tomar foto".
/// Con foto: miniatura 4:3 con radio 8 y, debajo, "Repetir" y "Quitar" como texto.
class EvidencePhoto extends StatelessWidget {
  const EvidencePhoto({super.key, required this.path, required this.onChanged, this.enabled = true});

  final String? path;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  Future<void> _take(BuildContext context) async {
    try {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 72,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (shot != null) onChanged(shot.path);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo abrir la cámara: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final label = Text.rich(
      TextSpan(text: 'Foto del paquete', children: [
        TextSpan(text: '  Opcional', style: text.labelMedium?.copyWith(color: p.textTertiary, fontWeight: FontWeight.w400)),
      ]),
      style: text.labelMedium,
    );

    if (path == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          const SizedBox(height: AppSpace.x1),
          Material(
            color: p.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: p.borderStrong)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? () => _take(context) : null,
              child: SizedBox(
                height: 88,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Symbols.photo_camera, color: p.textSecondary),
                    const SizedBox(height: AppSpace.x0_5),
                    Text('Tomar foto', style: text.labelLarge?.copyWith(fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        label,
        const SizedBox(height: AppSpace.x1),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            // En el navegador la foto es un blob: URL; en el teléfono, un archivo.
            child: kIsWeb ? Image.network(path!, fit: BoxFit.cover) : Image.file(File(path!), fit: BoxFit.cover),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton.ghost(label: 'Repetir', onPressed: enabled ? () => _take(context) : null),
            AppButton.ghost(label: 'Quitar', onPressed: enabled ? () => onChanged(null) : null),
          ],
        ),
      ],
    );
  }
}
