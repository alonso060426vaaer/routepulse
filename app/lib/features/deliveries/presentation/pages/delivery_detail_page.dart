import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/location/location_service.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/evidence_storage.dart';
import '../../../../core/sync/queued_request.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/ui/ui.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/delivery.dart';
import '../../domain/entities/delivery_evidence.dart';
import '../../domain/usecases/delivery_usecases.dart';
import '../controllers/route_controller.dart';
import '../widgets/evidence_photo.dart';
import '../widgets/incident_sheet.dart';
import '../widgets/signature_pad.dart';
import '../widgets/status_badge.dart';

/// Detalle de una parada + evidencia digital (foto y firma) + confirmación a la API.
class DeliveryDetailPage extends ConsumerStatefulWidget {
  const DeliveryDetailPage({super.key, required this.deliveryId});

  final String deliveryId;

  @override
  ConsumerState<DeliveryDetailPage> createState() => _DeliveryDetailPageState();
}

class _DeliveryDetailPageState extends ConsumerState<DeliveryDetailPage> {
  final _formKey = GlobalKey<FormState>();
  final _receivedBy = TextEditingController();
  final _document = TextEditingController();
  final _notes = TextEditingController();
  final _collected = TextEditingController();
  final _signature = SignatureController(penStrokeWidth: 2.5, penColor: const Color(0xFF0F172A), exportBackgroundColor: Colors.white);
  final Set<String> _verified = {};
  String? _photoPath;
  bool _saving = false;

  @override
  void dispose() {
    _receivedBy.dispose();
    _document.dispose();
    _notes.dispose();
    _collected.dispose();
    _signature.dispose();
    super.dispose();
  }

  /// Mensaje breve abajo. Los errores van en terracota sobre su fondo pastel, no en rojo saturado.
  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    final danger = context.tones.danger;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: error ? context.text.bodyMedium?.copyWith(color: danger.fg) : null),
        backgroundColor: error ? danger.bg : null,
        shape: error
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: danger.border))
            : null,
      ),
    );
  }

  Future<void> _navigate(Delivery d) async {
    final destination = d.address.hasCoordinates ? '${d.address.lat},${d.address.lng}' : d.address.full;
    final uri = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': destination, 'travelmode': 'driving'});
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('No se pudo abrir el navegador GPS.', error: true);
    }
  }

  Future<void> _call(String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));
    if (!ok) _toast('No se pudo iniciar la llamada.', error: true);
  }

  Future<void> _scanPackages(Delivery d) async {
    final code = await context.push<String>('/verificar');
    if (code == null || !mounted) return;
    if (!d.matchesCode(code)) {
      _toast('El código $code no pertenece a esta entrega.', error: true);
      return;
    }
    setState(() => _verified.add(code.toUpperCase()));
    final pos = await _positionOrNull();
    try {
      await ref.read(routeControllerProvider.notifier).registerScan(d, code, lat: pos?.$1, lng: pos?.$2);
      _toast('Paquete $code verificado.');
    } on ApiException catch (e) {
      _toast(e.message, error: true);
    }
  }

  /// Coordenadas para la evidencia. Si no hay GPS se registra igual, sin ubicación.
  Future<(double, double)?> _positionOrNull() async {
    try {
      final p = await ref.read(locationServiceProvider).currentOrLast();
      return p == null ? null : (p.latitude, p.longitude);
    } on LocationException catch (e) {
      _toast(e.message, error: true);
      return null;
    }
  }

  Future<void> _confirm(Delivery d) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_signature.isEmpty) {
      _toast('Falta la firma del receptor.', error: true);
      return;
    }
    final needsAll = d.packageCodes.isNotEmpty;
    if (needsAll && _verified.length < d.packageCodes.length) {
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Hay paquetes sin escanear'),
          content: Text('Verificaste ${_verified.length} de ${d.packageCodes.length}. Si confirmas, la entrega se registra igual.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Volver a escanear')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Confirmar igual')),
          ],
        ),
      );
      if (go != true) return;
    }

    setState(() => _saving = true);
    final evidence = ref.read(evidenceStorageProvider);
    final saved = <String>[];
    try {
      final png = await _signature.toPngBytes();
      if (png == null) throw const DeliveryRuleException('No se pudo guardar la firma.');
      final signaturePath = await evidence.saveSignature(png);
      saved.add(signaturePath);
      String? photoPath;
      if (_photoPath != null) {
        photoPath = await evidence.savePhoto(_photoPath!);
        saved.add(photoPath);
      }
      final pos = await _positionOrNull();
      final outcome = await ref.read(routeControllerProvider.notifier).complete(
            d,
            ProofOfDelivery(
              receivedBy: _receivedBy.text.trim(),
              receiverDocument: _document.text.trim().isEmpty ? null : _document.text.trim(),
              notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
              signaturePath: signaturePath,
              photoPath: photoPath,
              lat: pos?.$1,
              lng: pos?.$2,
              collectedAmount: double.tryParse(_collected.text.replaceAll(',', '.')),
              completedAt: DateTime.now(),
            ),
          );
      if (outcome == SendOutcome.sent) await evidence.delete(saved);
      _toast(outcome == SendOutcome.sent ? 'Entrega confirmada.' : 'Sin señal: la entrega se guardó y se enviará sola.');
      if (mounted) context.pop();
    } on DeliveryRuleException catch (e) {
      await evidence.delete(saved);
      _toast(e.message, error: true);
    } on ApiException catch (e) {
      await evidence.delete(saved);
      _toast(e.message, error: true);
    } catch (e) {
      await evidence.delete(saved);
      _toast('No se pudo confirmar: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _incident(Delivery d) async {
    final draft = await showIncidentSheet(context);
    if (draft == null || !mounted) return;
    setState(() => _saving = true);
    final evidence = ref.read(evidenceStorageProvider);
    String? photo;
    try {
      if (_photoPath != null) photo = await evidence.savePhoto(_photoPath!);
      final pos = await _positionOrNull();
      final outcome = await ref.read(routeControllerProvider.notifier).reportIncident(
            d,
            IncidentReport(reason: draft.reason, notes: draft.notes.isEmpty ? null : draft.notes, photoPath: photo, lat: pos?.$1, lng: pos?.$2, reportedAt: DateTime.now()),
          );
      if (outcome == SendOutcome.sent && photo != null) await evidence.delete([photo]);
      _toast(outcome == SendOutcome.sent ? 'Incidencia registrada.' : 'Sin señal: la incidencia se enviará sola.');
      if (mounted) context.pop();
    } on Exception catch (e) {
      if (photo != null) await evidence.delete([photo]);
      _toast(e is ApiException ? e.message : '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delivery = ref.watch(deliveryByIdProvider(widget.deliveryId));
    final loading = ref.watch(routeControllerProvider).isLoading;
    if (delivery == null) {
      return Scaffold(
        appBar: AppBar(),
        body: loading
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : const EmptyState(icon: Symbols.search_off, title: 'No se encontró la entrega', message: 'No está en la ruta cargada de hoy.'),
      );
    }
    final d = delivery;
    final p = context.palette;
    final text = context.text;
    // Tras una incidencia todavía se puede entregar si el cliente aparece.
    final open = !d.status.isClosed;
    final cod = d.codAmount != null && d.codAmount! > 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Parada ${d.sequence}', style: text.titleMedium),
            Text(d.trackingCode, style: text.bodySmall?.copyWith(color: p.textTertiary)),
          ],
        ),
        actions: [
          Center(child: StatusBadge(status: d.status, pendingSync: d.pendingSync)),
          const SizedBox(width: AppSpace.screen),
        ],
      ),
      // La acción principal queda siempre a la vista; la alternativa, debajo y en texto terracota.
      bottomNavigationBar: open
          ? _ActionBar(
              saving: _saving,
              onConfirm: () => _confirm(d),
              onIncident: () => _incident(d),
            )
          : null,
      body: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.x1, AppSpace.screen, AppSpace.x4),
            children: [
              _CustomerCard(delivery: d, onCall: d.customer.phone == null ? null : () => _call(d.customer.phone!)),
              const SizedBox(height: AppSpace.x1_5),
              _AddressCard(delivery: d, onNavigate: () => _navigate(d)),
              const SizedBox(height: AppSpace.x1_5),
              _PackagesCard(delivery: d, verified: _verified, onScan: open ? () => _scanPackages(d) : null),
              const SizedBox(height: AppSpace.x4),
              if (open) ...[
                const SectionHeader(title: 'Prueba de entrega'),
                const SizedBox(height: AppSpace.x1_5),
                AppTextField(
                  label: 'Nombre de quien recibe',
                  hint: 'Nombre y apellido',
                  controller: _receivedBy,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v ?? '').trim().length < 3 ? 'Escribe el nombre completo.' : null,
                ),
                const SizedBox(height: AppSpace.x2),
                AppTextField(
                  label: 'DNI de quien recibe',
                  optional: true,
                  hint: '8 dígitos',
                  controller: _document,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    return RegExp(r'^\d{8,12}$').hasMatch(t) ? null : 'El documento debe tener solo números (8 a 12).';
                  },
                ),
                if (cod) ...[
                  const SizedBox(height: AppSpace.x2),
                  AppTextField(
                    label: 'Monto cobrado',
                    prefixText: 'S/',
                    hint: '0.00',
                    helper: 'A cobrar: ${Fmt.money(d.codAmount!)}',
                    controller: _collected,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (n == null) return 'Escribe el monto cobrado.';
                      return (n - d.codAmount!).abs() > 0.009 ? 'No coincide con ${Fmt.money(d.codAmount!)}.' : null;
                    },
                  ),
                ],
                const SizedBox(height: AppSpace.x3),
                EvidencePhoto(path: _photoPath, enabled: !_saving, onChanged: (path) => setState(() => _photoPath = path)),
                const SizedBox(height: AppSpace.x3),
                SignaturePad(controller: _signature, enabled: !_saving),
                const SizedBox(height: AppSpace.x3),
                AppTextField(
                  label: 'Observaciones',
                  optional: true,
                  hint: 'Ej. dejado con el portero',
                  controller: _notes,
                  maxLines: 2,
                  maxLength: 250,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ] else
                _ClosedNotice(delivery: d),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra inferior fija: superficie, borde superior de 1 px, márgenes 16/12.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.saving, required this.onConfirm, required this.onIncident});
  final bool saving;
  final VoidCallback onConfirm;
  final VoidCallback onIncident;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.border))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.x1_5, AppSpace.screen, AppSpace.x1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(label: 'Confirmar entrega', loading: saving, onPressed: onConfirm),
              const SizedBox(height: AppSpace.x0_5),
              AppButton(
                variant: AppButtonVariant.ghost,
                expand: true,
                compact: true,
                label: 'No se pudo entregar · Reportar incidencia',
                onPressed: saving ? null : onIncident,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.delivery, required this.onCall});
  final Delivery delivery;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final c = delivery.customer;
    final cod = delivery.codAmount != null && delivery.codAmount! > 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: text.titleMedium),
                    if (c.document != null) ...[
                      const SizedBox(height: 2),
                      Text('DNI ${c.document}', style: text.bodySmall),
                    ],
                  ],
                ),
              ),
              if (onCall != null)
                Tooltip(
                  message: 'Llamar a ${c.name}',
                  child: OutlinedButton(
                    onPressed: onCall,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(AppSize.controlCompact, AppSize.controlCompact), padding: EdgeInsets.zero),
                    child: Icon(Symbols.call, size: AppSize.iconSmall, color: p.textPrimary),
                  ),
                ),
            ],
          ),
          if (cod || delivery.notes != null) ...[
            const SizedBox(height: AppSpace.x1_5),
            const Divider(),
            const SizedBox(height: AppSpace.x1_5),
          ],
          if (cod) InfoRow(label: 'Cobro contra entrega', value: Fmt.money(delivery.codAmount!), emphasis: true),
          if (cod && delivery.notes != null) const SizedBox(height: AppSpace.x1_5),
          if (delivery.notes != null) InfoRow(label: 'Indicaciones', value: delivery.notes!),
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.delivery, required this.onNavigate});
  final Delivery delivery;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final a = delivery.address;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoRow(label: 'Dirección', value: a.full),
          if (a.reference != null) ...[const SizedBox(height: AppSpace.x1_5), InfoRow(label: 'Referencia', value: a.reference!)],
          const SizedBox(height: AppSpace.x1_5),
          InfoRow(label: 'Horario', value: Fmt.timeWindow(delivery.windowStart, delivery.windowEnd)),
          const SizedBox(height: AppSpace.x2),
          // Secundaria: el acento queda reservado para "Confirmar entrega".
          AppButton.secondary(label: 'Abrir en Maps', icon: Symbols.near_me, onPressed: onNavigate, compact: true),
        ],
      ),
    );
  }
}

class _PackagesCard extends StatelessWidget {
  const _PackagesCard({required this.delivery, required this.verified, required this.onScan});
  final Delivery delivery;
  final Set<String> verified;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.tones;
    final text = context.text;
    final codes = delivery.packageCodes;
    final total = codes.isEmpty ? delivery.packagesCount : codes.length;
    final checked = codes.where((c) => verified.contains(c.toUpperCase())).length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$total ${total == 1 ? 'paquete' : 'paquetes'}', style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(codes.isEmpty ? 'Escanea la guía para verificar' : 'Verificados $checked de ${codes.length}', style: text.bodySmall),
                  ],
                ),
              ),
              if (onScan != null) AppButton.secondary(label: 'Escanear', icon: Symbols.qr_code_scanner, onPressed: onScan, expand: false, compact: true),
            ],
          ),
          if (codes.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x1_5),
            for (final code in codes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.x0_5),
                child: Row(
                  children: [
                    Icon(
                      verified.contains(code.toUpperCase()) ? Symbols.check_circle : Symbols.radio_button_unchecked,
                      size: AppSize.iconSmall,
                      color: verified.contains(code.toUpperCase()) ? t.success.fg : p.borderStrong,
                    ),
                    const SizedBox(width: AppSpace.x1),
                    Text(code, style: text.bodySmall?.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ClosedNotice extends StatelessWidget {
  const _ClosedNotice({required this.delivery});
  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final when = delivery.deliveredAt;
    final delivered = delivery.status == DeliveryStatus.delivered;
    return Notice(
      tone: toneFor(context, delivery.status),
      icon: delivered ? Symbols.check_circle : Symbols.block,
      title: delivered ? 'Entregado${when != null ? ' a las ${Fmt.time(when)}' : ''}' : delivery.status.label,
      message: delivery.pendingSync
          ? 'Guardado en el teléfono; se enviará al servidor cuando vuelva la señal.'
          : 'Esta parada ya está cerrada en el servidor.',
    );
  }
}
