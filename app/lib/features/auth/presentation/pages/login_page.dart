import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/ui/ui.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../domain/usecases/login_user.dart';
import '../controllers/auth_controller.dart';

/// Ingreso. Composición (márgenes 24, ancho máx. 400, alineado arriba-izquierda):
///   48  · marca (32)
///   48  · título 24/SemiBold · 8 · subtítulo 15 gris
///   32  · Correo · 16 · Contraseña
///   16  · aviso de error (solo si hay)
///   24  · botón Ingresar (48)
///   24  · nota de seguridad 13 gris claro, centrada
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(authControllerProvider.notifier).login(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final busy = auth.status == AuthStatus.signingIn;
    final p = context.palette;
    final t = context.tones;
    final text = context.text;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpace.screenWide, AppSpace.x6, AppSpace.screenWide, AppSpace.x4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: AppLogo()),
                      const SizedBox(height: AppSpace.x6),
                      Text('Ingresa a tu cuenta', style: text.headlineSmall),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'Usa el correo y la contraseña que te dio tu empresa.',
                        style: text.bodyMedium?.copyWith(color: p.textSecondary),
                      ),
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        label: 'Correo',
                        hint: 'nombre@empresa.com',
                        controller: _email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        autocorrect: false,
                        validator: Credentials.validateEmail,
                        onSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      AppTextField(
                        label: 'Contraseña',
                        controller: _password,
                        focusNode: _passwordFocus,
                        enabled: !busy,
                        password: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: Credentials.validatePassword,
                        onSubmitted: (_) => _submit(),
                      ),
                      if (auth.error != null) ...[
                        const SizedBox(height: AppSpace.x2),
                        Notice(message: auth.error!, tone: t.danger, icon: Symbols.error),
                      ],
                      if (!Env.isConfigured) ...[
                        const SizedBox(height: AppSpace.x2),
                        Notice(
                          message: 'Esta compilación no tiene la dirección del servidor. Compila con --dart-define=API_URL=…',
                          tone: t.warning,
                          icon: Symbols.warning,
                        ),
                      ],
                      const SizedBox(height: AppSpace.x3),
                      AppButton(label: 'Ingresar', loading: busy, onPressed: _submit),
                      const SizedBox(height: AppSpace.x3),
                      Text(
                        'La sesión se guarda cifrada en este teléfono.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: p.textTertiary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
