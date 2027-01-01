import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../io_service.dart';
import '../localization.dart' show AppStrings, Text;
import '../store.dart';
import '../wifi_transfer.dart';
import 'glass.dart';

/// Finestra per inviare o ricevere il CSV della libreria tra due dispositivi
/// sulla stessa rete Wi-Fi, usando il codice a 4 cifre mostrato dall'altro.
class WifiTransferDialog extends StatefulWidget {
  const WifiTransferDialog({super.key});

  @override
  State<WifiTransferDialog> createState() => _WifiTransferDialogState();
}

class _WifiTransferDialogState extends State<WifiTransferDialog> {
  late final WifiTransferService _service;
  bool _busy = false;
  bool _closing = false;
  String _status = '';

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _service = WifiTransferService(
      csvProvider: () => IoService.toCsv(state.items),
      itemCountProvider: () => state.items.length,
    );
    _service.addListener(_onServiceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _service.start();
      if (mounted && _service.running) {
        await _service.discover();
      }
    });
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    _service.stop();
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted || _closing) return;
    final pending = _service.takePending();
    if (pending != null) {
      _closing = true;
      Navigator.of(context).pop(pending);
      return;
    }
    setState(() {});
  }

  Future<String?> _promptCode(String deviceName) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Codice mostrato su $deviceName'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(hintText: '1234'),
          onSubmitted: (value) => Navigator.pop(ctx, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<String?> _promptAddress() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Indirizzo IP dell’altro dispositivo'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: '192.168.1.20'),
          onSubmitted: (value) => Navigator.pop(ctx, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _do(WifiTransferDevice device, bool send) async {
    final code = await _promptCode(device.name);
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() {
      _busy = true;
      _status = '';
    });
    final r = send
        ? await _service.push(device, code.trim())
        : await _service.pull(device, code.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = r.ok
          ? (send
              ? 'CSV inviato: ${r.titles} titoli'
              : 'CSV scaricato: ${r.titles} titoli')
          : r.message;
    });
  }

  Future<void> _manual() async {
    final address = await _promptAddress();
    if (address == null || address.trim().isEmpty || !mounted) return;
    setState(() {
      _busy = true;
      _status = '';
    });
    final err = await _service.addByAddress(address);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err != null) _status = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    final muted = TextStyle(
      color: adaptiveTextColor(context, opacity: .7),
      fontSize: 13,
      height: 1.4,
    );
    final primary = Theme.of(context).colorScheme.primary;
    final errorColor = Theme.of(context).colorScheme.error;

    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * .84,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.wifi_tethering),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Trasferimento CSV via Wi-Fi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.translate('Chiudi'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ]),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.deviceName,
                              localize: false,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              service.localAddresses.isEmpty
                                  ? 'Rete non disponibile'
                                  : service.localAddresses.join('  ·  '),
                              localize: false,
                              style: muted,
                            ),
                            const SizedBox(height: 10),
                            Text('Il tuo codice', style: muted),
                            Text(
                              service.running ? service.code : '----',
                              localize: false,
                              style: TextStyle(
                                fontSize: 38,
                                letterSpacing: 8,
                                fontWeight: FontWeight.w900,
                                color: primary,
                              ),
                            ),
                            if (service.error != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                service.error!,
                                style: TextStyle(color: errorColor, fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Apri questa finestra su entrambi i dispositivi. '
                        'Seleziona l’altro dispositivo, digita il codice mostrato '
                        'su QUEL dispositivo e scegli se inviare o ricevere il CSV.',
                        style: muted,
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        const Expanded(
                          child: Text(
                            'Dispositivi sulla stessa rete',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (service.scanning)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        else
                          IconButton(
                            tooltip: AppStrings.translate('Cerca'),
                            onPressed: _busy ? null : service.discover,
                            icon: const Icon(Icons.radar),
                          ),
                        IconButton(
                          tooltip:
                              AppStrings.translate('Aggiungi per indirizzo IP'),
                          onPressed: _busy ? null : _manual,
                          icon: const Icon(Icons.add_link),
                        ),
                      ]),
                      if (service.devices.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            'Nessun altro dispositivo trovato.',
                            style: muted,
                          ),
                        ),
                      for (final d in service.devices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GlassCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name,
                                  localize: false,
                                  style: const TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${d.host}  ${d.platform}',
                                  localize: false,
                                  style: muted.copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _do(d, true),
                                      icon: const Icon(Icons.send_outlined),
                                      label: const Text('Invia il mio CSV'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _do(d, false),
                                      icon: const Icon(Icons.download_outlined),
                                      label: const Text('Scarica il loro CSV'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: LinearProgressIndicator(),
                        ),
                      if (_status.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(_status, style: const TextStyle(fontSize: 13)),
                        ),
                      if (service.lastEvent.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            service.lastEvent,
                            style: muted.copyWith(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
