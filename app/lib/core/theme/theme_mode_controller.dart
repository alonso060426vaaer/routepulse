import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/local_database.dart';

/// Claro / oscuro / según el sistema, recordado en la base local.
class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    Future.microtask(_load);
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final saved = await ref.read(localDatabaseProvider).getSetting(_key);
    final mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
    if (mode != null && mode != state) state = mode;
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(localDatabaseProvider).setSetting(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
