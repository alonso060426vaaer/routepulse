import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../deliveries/presentation/controllers/route_controller.dart';

/// Fondo del visor: carbón profundo, no negro puro.
const _viewfinder = Color(0xFF0F172A);

/// Escáner de QR y códigos de barras.
///  - Modo ruta (pestaña Escanear): busca el código en la ruta del día y abre la entrega.
///  - Modo verificar (desde una entrega): devuelve el código leído a la pantalla anterior.
class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key, this.verifyMode = false});

  final bool verifyMode;

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.qrCode,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.ean13,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.pdf417,
    ],
  );
  bool _handling = false;
  bool _visible = true;
  String? _last;

  /// La pestaña sigue viva en segundo plano: la cámara se apaga cuando no se ve
  /// (otra pestaña o una entrega abierta encima) y se vuelve a prender al regresar.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _controller.start().catchError((Object _) {});
    } else {
      _controller.stop().catchError((Object _) {});
    }
  }

  @override
  void initState() {
    super.initState();
    // Con un controlador propio, MobileScanner no vigila el ciclo de vida de la app: lo hacemos aquí.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_visible) _controller.start().catchError((Object _) {});
      case AppLifecycleState.inactive:
        _controller.stop().catchError((Object _) {});
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    final code = capture.barcodes.map((b) => b.rawValue).whereType<String>().where((v) => v.trim().isNotEmpty).firstOrNull;
    if (code == null) return;
    await _handleCode(code);
  }

  /// Guía con la etiqueta dañada, cámara que no enfoca o laptop sin cámara: el código se escribe a mano.
  Future<void> _typeCode() async {
    if (_handling) return;
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escribir código'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Guía o código del bulto', hintText: 'RP-001001 o PKG-…'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: const Text('Buscar')),
        ],
      ),
    );
    controller.dispose();
    if (code != null && code.trim().isNotEmpty && mounted) await _handleCode(code);
  }

  Future<void> _handleCode(String code) async {
    if (_handling) return;
    _handling = true;
    HapticFeedback.mediumImpact();
    setState(() => _last = code.trim());

    if (widget.verifyMode) {
      if (mounted) context.pop(code.trim());
      return;
    }

    final delivery = ref.read(routeControllerProvider.notifier).findByCode(code);
    if (!mounted) return;
    if (delivery == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('El código ${code.trim()} no está en tu ruta de hoy.')));
      await Future<void>.delayed(const Duration(seconds: 2));
      _handling = false;
      return;
    }
    try {
      // Queda registrado que el paquete pasó por las manos del conductor (o en la cola si no hay señal).
      await ref.read(routeControllerProvider.notifier).registerScan(delivery, code.trim());
    } catch (_) {
      // Si el servidor rechaza el escaneo igual se abre la entrega: el conductor no debe quedar trabado.
    }
    if (!mounted) return;
    await context.push('/entrega/${delivery.id}');
    _handling = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: _viewfinder,
      appBar: AppBar(
        backgroundColor: _viewfinder,
        foregroundColor: Colors.white,
        // El tema define el color del título para fondos claros: aquí el fondo es negro.
        titleTextStyle: (theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge)?.copyWith(color: Colors.white),
        title: Text(widget.verifyMode ? 'Verificar paquete' : 'Escanear paquete'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) => IconButton(
              tooltip: 'Linterna',
              onPressed: state.isInitialized ? _controller.toggleTorch : null,
              icon: Icon(state.torchState == TorchState.on ? Symbols.flash_on : Symbols.flash_off),
            ),
          ),
          IconButton(tooltip: 'Cambiar cámara', onPressed: _controller.switchCamera, icon: const Icon(Symbols.cameraswitch)),
          IconButton(tooltip: 'Escribir código', onPressed: _typeCode, icon: const Icon(Symbols.keyboard)),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      error.errorCode == MobileScannerErrorCode.permissionDenied
                          ? 'Permite el uso de la cámara en Ajustes para escanear.'
                          : 'No se pudo abrir la cámara (${error.errorCode.name}).',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _typeCode,
                      icon: const Icon(Symbols.keyboard),
                      label: const Text('Escribir el código'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // El recuadro de enfoque solo si la cámara funciona; si no, taparía el aviso y el botón de escribir.
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) => state.error != null
                ? const SizedBox.shrink()
                : IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                    ),
                  ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: _viewfinder.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Text(
                _last == null ? 'Apunta al QR o código de barras de la guía' : 'Último código: $_last',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
