import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localization.dart' show AppStrings, Text;
import '../retrotv_service.dart';
import '../store.dart';
import 'crt_icon.dart';
import 'glass.dart';
import 'retrotv_webview.dart';

class RetroTvPage extends StatefulWidget {
  const RetroTvPage({super.key});

  @override
  State<RetroTvPage> createState() => _RetroTvPageState();
}

class _RetroTvPageState extends State<RetroTvPage> {
  final _url = TextEditingController();
  final _server = RetroTvServer.instance;
  bool _installing = false;
  String? _detectedPath;

  @override
  void initState() {
    super.initState();
    _url.text = context.read<AppState>().retroTvUrl;
    _server.addListener(_onServerChanged);
    _detect();
  }

  @override
  void dispose() {
    _server.removeListener(_onServerChanged);
    _url.dispose();
    super.dispose();
  }

  void _onServerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _detect() async {
    final state = context.read<AppState>();
    final path = await _server.detectExisting(customPath: state.retroTvPath);
    if (!mounted || path == null) return;
    setState(() => _detectedPath = path);
    if (state.retroTvPath != path) {
      state.updateSettings(retroPath: path);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, localize: false)),
    );
  }

  Future<void> _toggleServer(bool value) async {
    final state = context.read<AppState>();
    if (!value) {
      await _server.stop();
      return;
    }
    try {
      await _server.start(customPath: state.retroTvPath);
      if (!mounted) return;
      final dir = _server.installDir;
      if (dir != null) {
        state.updateSettings(retroPath: dir);
        setState(() => _detectedPath = dir);
      }
      if (_url.text.trim().isEmpty) {
        _url.text = _server.url;
        state.updateSettings(retroUrl: _server.url);
      }
      _snack('Server RetroTV avviato su ${_server.url}');
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _install() async {
    final state = context.read<AppState>();
    setState(() => _installing = true);
    try {
      final path =
          await _server.ensureInstalled(customPath: state.retroTvPath);
      if (!mounted) return;
      state.updateSettings(retroPath: path);
      setState(() => _detectedPath = path);
      _snack('RetroTV pronto in $path');
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _installing = false);
    }
  }

  Future<void> _chooseFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Cartella di RetroTV (deve contenere server.js)',
    );
    if (dir == null || !mounted) return;
    context.read<AppState>().updateSettings(retroPath: dir);
    await _detect();
  }

  Future<void> _openAddress({bool integrated = true}) async {
    final state = context.read<AppState>();
    final url = _normalizeAddress(_url.text);
    if (url == null) {
      _snack('Inserisci un indirizzo IP o un dominio valido.');
      return;
    }
    state.updateSettings(retroUrl: url);
    if (integrated && integratedBrowserSupported) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => _RetroTvBrowserPage(url: url)),
      );
      return;
    }
    final opened = await launchUrl(Uri.parse(url),
        mode: LaunchMode.externalApplication);
    if (!opened) {
      _snack('Impossibile aprire $url');
    } else if (integrated && !integratedBrowserSupported) {
      _snack(
          'Browser integrato disponibile su Windows: aperto nel browser esterno.');
    }
  }

  String? _normalizeAddress(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return null;
    if (!value.contains('://')) value = 'http://$value';
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri.toString();
  }

  Future<void> _openExternal(String url) async {
    final opened = await launchUrl(Uri.parse(url),
        mode: LaunchMode.externalApplication);
    if (!opened) _snack('Impossibile aprire $url');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final server = _server;
    final running = server.isRunning;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CrtSmiley(size: 30),
            SizedBox(width: 10),
            Text('RetroTV'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.translate('Guida RetroTV'),
            onPressed: () => _openExternal(
                'https://github.com/Luke133yt/RetroTV#quick-start'),
            icon: const Icon(Icons.menu_book_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Server RetroTV'),
                Text(
                  'Accendi la TV di RetroTV direttamente da Media Archive. '
                  'Il server usa Node.js e resta in esecuzione finché il toggle '
                  'è attivo.',
                  style: TextStyle(
                      color: adaptiveTextColor(context, opacity: .7),
                      fontSize: 13),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const CrtSmiley(size: 30),
                  title: const Text('Avvia server'),
                  subtitle: Text(
                    running
                        ? 'Attivo su ${server.url}'
                        : server.isBusy
                            ? 'Avvio in corso…'
                            : 'Scarica RetroTV se manca e avvia node server.js',
                    localize: running || server.isBusy,
                  ),
                  value: running,
                  onChanged: server.isBusy ? null : _toggleServer,
                ),
                if (server.isBusy) const LinearProgressIndicator(),
                if (!server.isSupported) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Il server locale è disponibile solo nelle versioni desktop '
                    '(Windows, macOS, Linux). Da telefono puoi comunque aprire '
                    'un RetroTV già attivo sulla rete di casa.',
                    style: TextStyle(
                        color: Colors.orange.shade300, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                    onPressed:
                        running ? () => _openAddress(integrated: true) : null,
                    icon: const Icon(Icons.live_tv_outlined),
                    label: const Text('Apri RetroTV'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _installing ? null : _install,
                    icon: _installing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.download_outlined),
                    label: const Text('Installa / aggiorna RetroTV'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _chooseFolder,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: const Text('Scegli cartella'),
                  ),
                ]),
                if (_detectedPath != null) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'Cartella: $_detectedPath',
                    style: TextStyle(
                        fontSize: 12,
                        color: adaptiveTextColor(context, opacity: .65)),
                  ),
                ],
                if (server.lastError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    server.lastError!,
                    style: const TextStyle(color: Colors.orange, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Apri un indirizzo'),
                Text(
                  'Inserisci l’IP del computer che esegue RetroTV oppure un '
                  'dominio web. Il browser Chromium integrato si apre dentro '
                  'Media Archive (su Windows).',
                  style: TextStyle(
                      color: adaptiveTextColor(context, opacity: .7),
                      fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _openAddress(),
                  decoration: const InputDecoration(
                    labelText: 'Indirizzo IP o dominio',
                    hintText: 'es. 192.168.1.20:7777 oppure retrotv.casa.it',
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                    onPressed: () => _openAddress(integrated: true),
                    icon: const Icon(Icons.open_in_browser),
                    label: const Text('Apri browser integrato'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openAddress(integrated: false),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Browser esterno'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _url.text = server.url;
                      state.updateSettings(retroUrl: server.url);
                    },
                    icon: const Icon(Icons.my_location),
                    label: const Text('Usa 127.0.0.1'),
                  ),
                ]),
                if (!integratedBrowserSupported) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Su questo dispositivo il browser integrato non è '
                    'disponibile: il link verrà aperto nel browser di sistema.',
                    style: TextStyle(
                        color: adaptiveTextColor(context, opacity: .62),
                        fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              leading: const Icon(Icons.checklist_rtl),
              title: const Text('Tutti i passaggi per eseguirlo'),
              children: [
                _step(
                  context,
                  '1',
                  'Installa Node.js 18 o successivo da nodejs.org. '
                      'Serve solo la prima volta.',
                ),
                _step(
                  context,
                  '2',
                  'Attiva “Avvia server”: Media Archive cerca RetroTV sul '
                      'computer e, se non lo trova, scarica l’ultima release '
                      'da GitHub e la estrae nella cartella dell’app.',
                ),
                _step(
                  context,
                  '3',
                  'Apri http://127.0.0.1:7777 con il browser integrato. '
                      'La prima configurazione di RetroTV richiede circa '
                      '5 minuti (sorgenti, canali, pubblicità).',
                ),
                _step(
                  context,
                  '4',
                  'Per telefono o TV sulla stessa rete avvia RetroTV in '
                      'modalità LAN e usa l’IP del computer, per esempio '
                      'http://192.168.1.20:7777. Il server avviato da qui '
                      'ascolta solo su 127.0.0.1.',
                ),
                _step(
                  context,
                  '5',
                  'Per fermarlo disattiva il toggle: il processo Node viene '
                      'chiuso. I dati di RetroTV restano nella sua cartella data/.',
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  TextButton.icon(
                    onPressed: () => _openExternal(
                        'https://github.com/Luke133yt/RetroTV/releases/latest'),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Release RetroTV'),
                  ),
                  TextButton.icon(
                    onPressed: () => _openExternal(
                        'https://github.com/Luke133yt/RetroTV#quick-start'),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Guida RetroTV'),
                  ),
                ]),
              ],
            ),
          ),
          if (server.log.isNotEmpty) ...[
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(child: SectionTitle('Log server')),
                    IconButton(
                      tooltip: 'Copia log',
                      onPressed: () async {
                        await Clipboard.setData(
                            ClipboardData(text: server.log.join('\n')));
                        _snack('Log copiato');
                      },
                      icon: const Icon(Icons.copy),
                    ),
                  ]),
                  SelectableText(
                    server.log.reversed.take(12).toList().reversed.join('\n'),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: adaptiveTextColor(context, opacity: .72),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _step(BuildContext context, String number, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(number, localize: false),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .78),
                    height: 1.35),
              ),
            ),
          ],
        ),
      );
}

class _RetroTvBrowserPage extends StatefulWidget {
  final String url;
  const _RetroTvBrowserPage({required this.url});

  @override
  State<_RetroTvBrowserPage> createState() => _RetroTvBrowserPageState();
}

class _RetroTvBrowserPageState extends State<_RetroTvBrowserPage> {
  Key _browserKey = UniqueKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CrtSmiley(size: 26),
            SizedBox(width: 8),
            Text('RetroTV'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ricarica',
            onPressed: () => setState(() => _browserKey = UniqueKey()),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Apri nel browser esterno',
            onPressed: () => launchUrl(Uri.parse(widget.url),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
      body: buildIntegratedBrowser(widget.url, key: _browserKey),
    );
  }
}
