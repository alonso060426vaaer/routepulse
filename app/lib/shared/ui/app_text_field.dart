import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_theme.dart';

/// Campo con la etiqueta ARRIBA (no flotante): se lee igual vacío, lleno o con error.
/// Etiqueta 13/Medium en gris, "Opcional" en gris más claro, campo de 48 px,
/// ayuda o error debajo en 13 px.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.optional = false,
    this.password = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
    this.onChanged,
    this.focusNode,
    this.prefixText,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.autocorrect = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final bool optional;

  /// Oculta el texto y agrega el botón para mostrarlo.
  final bool password;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  /// Texto fijo antes del valor, ej. "S/".
  final String? prefixText;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool autocorrect;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: widget.label,
            children: [
              if (widget.optional) TextSpan(text: '  Opcional', style: text.labelMedium?.copyWith(color: p.textTertiary, fontWeight: FontWeight.w400)),
            ],
          ),
          style: text.labelMedium,
        ),
        const SizedBox(height: AppSpace.x1),
        TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          enabled: widget.enabled,
          obscureText: widget.password && _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.autofillHints,
          autocorrect: widget.autocorrect && !widget.password,
          enableSuggestions: !widget.password,
          validator: widget.validator,
          onFieldSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          maxLines: widget.password ? 1 : widget.maxLines,
          minLines: widget.maxLines > 1 ? widget.maxLines : null,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          style: text.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: widget.helper,
            helperMaxLines: 2,
            errorMaxLines: 2,
            // prefixIcon y no prefixText: el prefijo se ve siempre, no solo al escribir.
            prefixIcon: widget.prefixText == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: AppSpace.x1_5, right: AppSpace.x0_5),
                    child: Text(widget.prefixText!, style: text.bodyLarge?.copyWith(color: p.textTertiary)),
                  ),
            prefixIconConstraints: widget.prefixText == null ? null : const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: _obscured ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    onPressed: () => setState(() => _obscured = !_obscured),
                    icon: Icon(_obscured ? Symbols.visibility : Symbols.visibility_off, size: AppSize.icon),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
