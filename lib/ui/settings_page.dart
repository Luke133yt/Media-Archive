import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import '../localization.dart' show AppStrings, Text;
import 'app_snack.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../formats.dart';
import '../io_service.dart';
import '../models.dart';
import '../nuvio_addon.dart';
import '../store.dart';
import '../streaming_countries.dart';
import '../tmdb.dart';
import '../update_service.dart';
import '../wifi_transfer.dart' show WifiReceivedCsv;
import 'format_icon.dart';
import 'glass.dart';
import 'wifi_transfer_dialog.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _key;
  late final TextEditingController _mediaLang;
  final _newFormat = TextEditingController();
  bool _testing = false;
  List<MediaItem> _unmatched = [];
  bool _matching = false;
  bool _checkingUpdates = false;
  bool _nuvioBusy = false;
  String? _nuvioManifest;

  static const _langs = {
    'it-IT': 'Italiano',
    'en-US': 'English',
    'fr-FR': 'Français',
    'de-DE': 'Deutsch',
    'es-ES': 'Español',
    'pt-BR': 'Português (BR)',
    'ja-JP': '日本語',
  };

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _key = TextEditingController(text: s.apiKey);
    _mediaLang = TextEditingController(text: s.mediaLanguage);
  }

  @override
  void dispose() {
    _key.dispose();
    _mediaLang.dispose();
    _newFormat.dispose();
    super.dispose();
  }

  void _snack(String t) => showAppSnack(context, t);

  Future<void> _checkUpdates() async {
    setState(() => _checkingUpdates = true);
    await UpdateService.checkAndPrompt(context, showUpToDate: true);
    if (mounted) setState(() => _checkingUpdates = false);
  }

  Future<void> _openCreatorLink() async {
    final opened = await launchUrl(
      Uri.parse('https://beacons.ai/luke133'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) _snack('Impossibile aprire il link.');
  }

  Future<void> _saveKey() async {
    final s = context.read<AppState>();
    s.updateSettings(key: _key.text.trim());
    final tmdb = s.tmdb;
    if (tmdb == null) {
      _snack('Chiave rimossa');
      return;
    }
    setState(() => _testing = true);
    try {
      await tmdb.test();
      _snack('Chiave TMDB valida ✔');
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _exportJson() async {
    final s = context.read<AppState>();
    final ok = await IoService.saveText(
        'media_archive_backup', 'json', IoService.toJson(s.exportMap()));
    if (ok) _snack('Backup salvato');
  }

  Future<void> _uploadToNuvio() async {
    final s = context.read<AppState>();
    if (s.items.isEmpty) {
      _snack('La collezione è vuota.');
      return;
    }
    setState(() => _nuvioBusy = true);
    try {
      final ok = await IoService.saveText(
          'media_archive_nuvio', 'json', IoService.toJson(s.exportMap()));
      if (ok) {
        _snack(
            'Backup pronto per Nuvio. Caricalo su Drive o nell’addon, oppure avvia il server locale.');
      }
      try {
        final url = await NuvioAddonServer.instance.start(() => s.items);
        if (mounted) setState(() => _nuvioManifest = url);
        await Clipboard.setData(ClipboardData(text: url));
        final stremio = url.replaceFirst(RegExp(r'^https?://'), 'stremio://');
        await launchUrl(Uri.parse(stremio),
            mode: LaunchMode.externalApplication);
        _snack('Manifest copiato. Su Nuvio: Addons → incolla l’URL.');
      } on UnsupportedError catch (e) {
        _snack(e.message ?? e.toString());
      }
    } catch (e) {
      _snack('Upload to Nuvio non riuscito: $e');
    } finally {
      if (mounted) setState(() => _nuvioBusy = false);
    }
  }

  Future<void> _toggleNuvioServer() async {
    final s = context.read<AppState>();
    setState(() => _nuvioBusy = true);
    try {
      final server = NuvioAddonServer.instance;
      if (server.isRunning) {
        await server.stop();
        if (mounted) setState(() => _nuvioManifest = null);
        _snack('Server addon fermato');
      } else {
        final url = await server.start(() => s.items);
        if (mounted) setState(() => _nuvioManifest = url);
        await Clipboard.setData(ClipboardData(text: url));
        _snack('Server addon attivo. Manifest copiato negli appunti.');
      }
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _nuvioBusy = false);
    }
  }

  Future<void> _copyNuvioManifest() async {
    final url = _nuvioManifest ?? NuvioAddonServer.instance.manifestUrl;
    if (url == null) {
      _snack('Avvia prima il server addon.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    _snack('URL manifest copiato');
  }

  Future<void> _openAddonReadme() async {
    final opened = await launchUrl(
      Uri.parse(
          'https://github.com/Luke133yt/Media-Archive/tree/main/stremio_addon'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) _snack('Impossibile aprire il link.');
  }

  Future<void> _exportCsv() async {
    final s = context.read<AppState>();
    final ok = await IoService.saveText(
        'media_archive_export', 'csv', IoService.toCsv(s.items));
    if (ok) _snack('CSV esportato');
  }

  Future<void> _import() async {
    final picked = await IoService.pickText();
    if (picked == null) return;
    await _importContent(picked.$1, picked.$2);
  }

  Future<void> _openWifiTransfer() async {
    final received = await showDialog<WifiReceivedCsv>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const WifiTransferDialog(),
    );
    if (received == null || !mounted) return;
    await _importContent(received.fileName, received.content);
  }

  Future<void> _importContent(String fileName, String content) async {
    final s = context.read<AppState>();
    try {
      final parsed = IoService.parseAny(fileName, content);
      if (parsed.items.isEmpty) {
        _snack('Nessun titolo trovato nel file.');
        return;
      }
      final mode = parsed.isTmdbJson
          ? 'merge'
          : await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('Importare ${parsed.items.length} titoli?'),
                content: Text('Origine rilevata: ${parsed.source}.\n\n'
                    'Puoi unirli alla collezione attuale (i duplicati vengono saltati) '
                    'oppure sostituirla del tutto.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Annulla')),
                  OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, 'replace'),
                      child: const Text('Sostituisci')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, 'merge'),
                      child: const Text('Unisci')),
                ],
              ),
            );
      if (mode == null) return;
      final searchTmdb = parsed.isNativeBackup || parsed.isTmdbJson
          ? false
          : await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Collegare i titoli a TMDB?'),
                content: const Text(
                    'Puoi cercare i corrispondenti su TMDB e importare i dati arricchiti, oppure importare direttamente i dati del file senza cercare corrispondenze.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Annulla')),
                  OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx, false),
                      icon: const Icon(Icons.file_download_outlined),
                      label: const Text('Importa senza TMDB')),
                  FilledButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(Icons.search),
                      label: const Text('Cerca su TMDB')),
                ],
              ),
            );
      if (searchTmdb == null) return;
      if (searchTmdb && s.tmdb == null) {
        _snack(
            'Configura prima la chiave TMDB oppure scegli l’import senza TMDB.');
        return;
      }
      final formatMap = parsed.isNativeBackup
          ? {
              for (final format in {
                ...parsed.formats,
                ...parsed.items.map((item) => item.format),
              })
                format.toLowerCase(): format,
            }
          : await _resolveImportedFormats(parsed.items, s.formats);
      if (formatMap == null) return;
      for (final item in parsed.items) {
        item.format = formatMap[item.format.toLowerCase()] ?? item.format;
      }
      final tmdb = s.tmdb;
      final matched = <MediaItem>[];
      final unmatched = <MediaItem>[];
      if (searchTmdb) {
        final client = tmdb!;
        setState(() => _matching = true);
        for (final source in parsed.items) {
          if (source.tmdbId != null) {
            matched.add(source);
            continue;
          }
          try {
            final norm = (String x) =>
                x.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
            final results =
                await _searchAcrossLanguages(client, source.title, s.tmdbLang);
            final candidates = results
                .where((r) =>
                    (norm(r.title) == norm(source.title) ||
                        norm(r.originalTitle) == norm(source.title)) &&
                    (source.year == null ||
                        r.year == null ||
                        source.year == r.year))
                .toList();
            if (candidates.length == 1) {
              final fresh = await client.details(
                  candidates.single.id, candidates.single.type);
              fresh
                ..format = source.format
                ..region = source.region
                ..mediaLanguage = source.mediaLanguage
                ..price = source.price
                ..barcode = source.barcode
                ..archived = source.archived
                ..archivedAt = source.archivedAt
                ..lostMedia = source.lostMedia
                ..watched = source.watched
                ..watchedAt = source.watchedAt
                ..notes = source.notes
                ..myRating = source.myRating
                ..qualityRating = source.qualityRating
                ..myReview = source.myReview
                ..loan = source.loan;
              matched.add(fresh);
            } else {
              unmatched.add(source);
            }
          } catch (_) {
            unmatched.add(source);
          }
        }
        if (mounted) setState(() => _matching = false);
      }
      final toImport = searchTmdb ? matched : parsed.items;
      final importResult = s.importItems(toImport,
          extraFormats: {
            ...parsed.formats.map((f) => formatMap[f.toLowerCase()] ?? f),
            ...formatMap.values,
          }.toList(),
          replace: mode == 'replace',
          allowDuplicates:
              fileName.toLowerCase().endsWith('.json') || parsed.isTmdbJson);
      if (mounted) setState(() => _unmatched = unmatched);
      final isJsonImport =
          fileName.toLowerCase().endsWith('.json') || parsed.isTmdbJson;
      final summary = isJsonImport
          ? 'Importati ${importResult.added} titoli dal ${parsed.isTmdbJson ? 'JSON TMDB' : 'file JSON'}.'
          : searchTmdb
              ? 'Importati ${importResult.added} titoli. ${unmatched.length} senza corrispondenza TMDB. ${importResult.duplicates} duplicati ignorati.'
              : 'Importati ${importResult.added} titoli senza collegamento TMDB. ${importResult.duplicates} duplicati ignorati.';
      _snack(summary);
    } catch (e) {
      _snack('Import non riuscito: $e');
    }
  }

  Future<List<TmdbResult>> _searchAcrossLanguages(
      TmdbClient tmdb, String query, String primaryLanguage) async {
    final norm =
        (String x) => x.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final byId = <String, TmdbResult>{};
    for (final language in {primaryLanguage, 'it-IT'}) {
      final localized = await tmdb.search(query, language: language);
      for (final result in localized) {
        final key = '${result.type}:${result.id}';
        final previous = byId[key];
        if (previous == null ||
            ((norm(result.title) == norm(query) ||
                    norm(result.originalTitle) == norm(query)) &&
                norm(previous.title) != norm(query) &&
                norm(previous.originalTitle) != norm(query))) {
          byId[key] = result;
        }
      }
    }
    return byId.values.toList();
  }

  Future<Map<String, String>?> _resolveImportedFormats(
      List<MediaItem> items, List<String> existingFormats) async {
    final choices = {...defaultFormats, ...existingFormats}.toList();
    final groups = <String, String>{};
    for (final item in items) {
      final raw = item.format.trim();
      final key = raw.toLowerCase();
      if (key.isEmpty || groups.containsKey(key)) continue;
      final canonical = choices.cast<String?>().firstWhere(
            (f) => f!.toLowerCase() == key,
            orElse: () => null,
          );
      if (canonical != null) {
        groups[key] = canonical;
        continue;
      }
      final guessed = _guessFormat(raw, choices);
      final formatChoices = {...choices, raw}.toList();
      final selected = await showDialog<String>(
        context: context,
        builder: (ctx) {
          var value =
              guessed ?? (choices.contains('DVD') ? 'DVD' : choices.first);
          return StatefulBuilder(
            builder: (ctx, setDlg) => AlertDialog(
              title: const Text('Converti tipologia media'),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Nel file il formato "$raw" compare ${items.where((i) => i.format.trim().toLowerCase() == key).length} volte.'),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: value,
                      isExpanded: true,
                      items: formatChoices
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(f == raw
                                    ? '$f (nuovo formato dal file)'
                                    : f),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDlg(() => value = v);
                      },
                      decoration: InputDecoration(
                          labelText: AppStrings.translate('Formato nell’app')),
                    ),
                  ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Annulla import')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, value),
                    child: const Text('Applica a tutti')),
              ],
            ),
          );
        },
      );
      if (selected == null) return null;
      groups[key] = selected;
    }
    return {for (final e in groups.entries) e.key: e.value};
  }

  String? _guessFormat(String raw, List<String> choices) {
    final normalized = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    const aliases = <String, String>{
      'dvd': 'DVD',
      'digitalversatiledisc': 'DVD',
      'bluray': 'Blu-ray',
      'bd': 'Blu-ray',
      'uhd': 'Blu-ray 4K',
      '4kbluray': 'Blu-ray 4K',
      'bluray4k': 'Blu-ray 4K',
      'hddvd': 'HD-DVD',
      'vhs': 'VHS',
      'v2000': 'Video 2000',
      'video2000': 'Video 2000',
      'betamax': 'Betamax',
      'beta': 'Betamax',
      'laserdisc': 'LaserDisc',
      'ld': 'LaserDisc',
      'vcd': 'Video CD',
      'videocd': 'Video CD',
      'cdvideo': 'CD Video',
      'video8': 'Video8',
      'hi8': 'Hi8',
      'super8': 'Super 8',
      '8mm': '8mm',
      '16mm': '16mm',
      '35mm': '35mm',
    };
    final alias = aliases[normalized];
    if (alias != null && choices.contains(alias)) return alias;
    for (final format in choices) {
      if (format.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '') ==
          normalized) return format;
    }
    return null;
  }

  Future<void> _exportUnmatched() async {
    final ok = await IoService.saveText(
        'film_non_trovati_tmdb', 'csv', IoService.toCsv(_unmatched));
    if (ok) _snack('Elenco dei non trovati salvato');
  }

  Future<void> _importUnmatchedAsIs(MediaItem source, int index) async {
    final state = context.read<AppState>();
    final seenFormats = <String>{};
    final formats = <String>[
      ...defaultFormats,
      ...state.formats,
      source.format,
    ].where((format) => seenFormats.add(format.toLowerCase())).toList();
    var selected = formats.firstWhere(
      (format) => format.toLowerCase() == source.format.toLowerCase(),
      orElse: () => 'Non Specificato',
    );
    final newFormat = TextEditingController();
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Importa senza TMDB'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(source.title, localize: false),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selected,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: AppStrings.translate('Supporto'),
                ),
                items: formats
                    .map((format) => DropdownMenuItem(
                          value: format,
                          child: Text(format, localize: false),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialog(() => selected = value);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newFormat,
                decoration: InputDecoration(
                  labelText: AppStrings.translate('Nuovo formato facoltativo'),
                  hintText: AppStrings.translate('es. DIVX'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                newFormat.text.trim().isEmpty
                    ? selected
                    : newFormat.text.trim(),
              ),
              child: const Text('Aggiungi'),
            ),
          ],
        ),
      ),
    );
    newFormat.dispose();
    if (chosen == null) return;

    final importedData = source.toJson()..['id'] = null;
    final item = MediaItem.fromJson(importedData)..format = chosen;
    final result = state.importItems([item]);
    if (mounted) {
      setState(() {
        if (index < _unmatched.length) _unmatched.removeAt(index);
      });
      _snack(result.added == 0
          ? 'Questo titolo è già presente nella collezione.'
          : 'Titolo importato senza TMDB');
    }
  }

  Future<void> _searchUnmatched(MediaItem source, int index) async {
    final tmdb = context.read<AppState>().tmdb;
    if (tmdb == null) {
      _snack('Configura prima la chiave TMDB');
      return;
    }
    final ctrl = TextEditingController(text: source.title);
    List<TmdbResult> results = [];
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDlg) => AlertDialog(
                  title: Text('Cerca “${source.title}” su TMDB'),
                  content: SizedBox(
                      width: 520,
                      height: 400,
                      child: Column(children: [
                        TextField(
                            controller: ctrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) async {
                              results = await _searchAcrossLanguages(
                                  tmdb, ctrl.text, tmdb.lang);
                              setDlg(() {});
                            },
                            decoration: InputDecoration(
                                suffixIcon: IconButton(
                                    icon: const Icon(Icons.search),
                                    onPressed: () async {
                                      results = await _searchAcrossLanguages(
                                          tmdb, ctrl.text, tmdb.lang);
                                      setDlg(() {});
                                    }))),
                        Expanded(
                            child: ListView(children: [
                          for (final r in results)
                            ListTile(
                                title: Text(r.title, localize: false),
                                subtitle: Text('${r.year ?? ''} · ${r.type}'),
                                onTap: () async {
                                  final fresh =
                                      await tmdb.details(r.id, r.type);
                                  fresh
                                    ..format = source.format
                                    ..region = source.region
                                    ..mediaLanguage = source.mediaLanguage
                                    ..price = source.price
                                    ..barcode = source.barcode
                                    ..archived = source.archived
                                    ..archivedAt = source.archivedAt
                                    ..lostMedia = source.lostMedia
                                    ..watched = source.watched
                                    ..watchedAt = source.watchedAt
                                    ..notes = source.notes
                                    ..myRating = source.myRating
                                    ..qualityRating = source.qualityRating
                                    ..myReview = source.myReview
                                    ..loan = source.loan;
                                  context.read<AppState>().upsert(fresh);
                                  setState(() => _unmatched.removeAt(index));
                                  if (ctx.mounted) Navigator.pop(ctx);
                                })
                        ]))
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Chiudi'))
                  ],
                )));
    ctrl.dispose();
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Svuotare tutto l\'archivio?'),
        content: const Text(
            'Verranno eliminati tutti i titoli. Esporta prima un backup se non sei sicuro.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annulla')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Svuota')),
        ],
      ),
    );
    if (ok == true) context.read<AppState>().clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final filterFormats = <String>{
      ...s.formats,
      ...s.items.map((e) => e.format),
    }.where((e) => e.trim().isNotEmpty).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Text('Impostazioni',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        GlassCard(
          child: DropdownButtonFormField<String>(
            initialValue: s.appLanguage,
            decoration: InputDecoration(
              labelText: AppStrings.translate('Lingua dell’interfaccia'),
            ),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'it', child: Text('Italiano')),
            ],
            onChanged: (value) => s.updateSettings(appLanguage: value),
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('TMDB'),
              Text(
                'Crea un account gratuito su themoviedb.org → Impostazioni → API, '
                'poi incolla qui la "API Key" oppure il "Read Access Token".',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _key,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: AppStrings.translate('Chiave TMDB')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue:
                    _langs.containsKey(s.tmdbLang) ? s.tmdbLang : 'en-US',
                decoration: InputDecoration(
                    labelText: AppStrings.translate('Lingua dei dati TMDB')),
                items: [
                  for (final e in _langs.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => s.updateSettings(lang: v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _mediaLang,
                onChanged: (v) => s.updateSettings(mediaLang: v),
                decoration: InputDecoration(
                  labelText:
                      AppStrings.translate('Lingua predefinita dei media'),
                  helperText:
                      AppStrings.translate('Precompilata nei nuovi titoli'),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _testing ? null : _saveKey,
                icon: _testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.verified_outlined),
                label: const Text('Salva e verifica chiave'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Streaming'),
              Text(
                'Scegli il paese in cui vivi: TMDB mostrerà solo le piattaforme '
                'che hanno davvero il titolo nel catalogo di quel paese. '
                'Nuvio e Stremio restano sempre disponibili per i titoli '
                'verificati su TMDB.',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: streamingCountries.containsKey(s.streamingCountry)
                    ? s.streamingCountry
                    : 'IT',
                isExpanded: true,
                menuMaxHeight: 420,
                decoration: InputDecoration(
                  labelText: AppStrings.translate('Paese dello streaming'),
                  helperText: AppStrings.translate(
                      'Le disponibilità vengono ricontrollate ogni 10 avvii'),
                ),
                items: [
                  for (final entry in sortedStreamingCountries())
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text('${entry.value} (${entry.key})',
                          localize: false),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) s.updateSettings(country: value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: SwitchListTile(
            secondary: Icon(s.darkTheme ? Icons.dark_mode : Icons.light_mode),
            title: const Text('Tema scuro'),
            subtitle: Text(s.darkTheme
                ? 'Tema scuro attivo (predefinito)'
                : 'Tema chiaro attivo'),
            value: s.darkTheme,
            onChanged: (value) => s.updateSettings(darkTheme: value),
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: SwitchListTile(
            secondary: const Icon(Icons.speed_outlined),
            title: const Text('Riduci risorse'),
            subtitle: const Text(
                'Disattiva le macchie animate e mantiene solo lo sfondo a gradiente.'),
            value: s.reduceResources,
            onChanged: (value) => s.updateSettings(reduceResources: value),
          ),
        ),
        if (_matching) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Ricerca corrispondenze su TMDB…')),
        ],
        if (_unmatched.isNotEmpty) ...[
          const SizedBox(height: 16),
          GlassCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                SectionTitle('Non trovati su TMDB (${_unmatched.length})',
                    trailing: IconButton(
                        onPressed: _exportUnmatched,
                        tooltip: AppStrings.translate('Scarica CSV'),
                        icon: const Icon(Icons.download))),
                Text(
                    'Cerca manualmente ciascun titolo e seleziona il risultato corretto.',
                    style: TextStyle(
                        color: adaptiveTextColor(context, opacity: .7),
                        fontSize: 13)),
                const SizedBox(height: 8),
                for (var i = 0; i < _unmatched.length; i++)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_unmatched[i].title, localize: false),
                      subtitle: Text(
                        '${_unmatched[i].year ?? AppStrings.translate('Anno sconosciuto')} · ${_unmatched[i].format}',
                        localize: false,
                      ),
                      trailing: Wrap(
                        spacing: 0,
                        children: [
                          IconButton(
                            tooltip: AppStrings.translate('Cerca su TMDB'),
                            icon: const Icon(Icons.search),
                            onPressed: () => _searchUnmatched(_unmatched[i], i),
                          ),
                          IconButton(
                            tooltip: AppStrings.translate('Importa così com’è'),
                            icon: const Icon(Icons.playlist_add),
                            onPressed: () =>
                                _importUnmatchedAsIs(_unmatched[i], i),
                          ),
                        ],
                      )),
              ])),
        ],
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Aggiornamenti'),
              Text(
                'Controlla le release pubblicate su GitHub e installa la versione più recente disponibile per questo dispositivo.',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _checkingUpdates ? null : _checkUpdates,
                icon: _checkingUpdates
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.system_update_alt),
                label: const Text('Controlla aggiornamenti'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Backup e importazione'),
              Text(
                'Il backup JSON contiene tutto (titoli, recensioni, prestiti, formati). '
                'L\'import accetta backup JSON, CSV e XML (anche da Filmotech). '
                'Con il trasferimento Wi-Fi CSV puoi passare la tua libreria tra '
                'PC e cellulare sulla stessa rete usando il codice a 4 cifre.',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(
                  onPressed: s.items.isEmpty ? null : _exportJson,
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text('Backup JSON'),
                ),
                FilledButton.tonalIcon(
                  onPressed: s.items.isEmpty ? null : _exportCsv,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Esporta CSV'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _import,
                  icon: const Icon(Icons.file_open_outlined),
                  label: const Text('Importa file'),
                ),
                OutlinedButton.icon(
                  onPressed: _openWifiTransfer,
                  icon: const Icon(Icons.wifi_tethering),
                  label: const Text('Trasferimento Wi-Fi CSV'),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Nuvio / Stremio'),
              Text(
                'Esporta il database e installa l’addon per vedere in Nuvio/Stremio '
                'se un film è nella tua collezione fisica (con icona del formato). '
                'Puoi anche avviare un server addon locale dalla app, oppure usare '
                'la cartella stremio_addon con drag-and-drop / link Google Drive.',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(
                  onPressed:
                      s.items.isEmpty || _nuvioBusy ? null : _uploadToNuvio,
                  icon: _nuvioBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Upload to Nuvio'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _nuvioBusy ? null : _toggleNuvioServer,
                  icon: Icon(NuvioAddonServer.instance.isRunning
                      ? Icons.stop_circle_outlined
                      : Icons.dns_outlined),
                  label: Text(NuvioAddonServer.instance.isRunning
                      ? 'Ferma server addon'
                      : 'Avvia server addon'),
                ),
                OutlinedButton.icon(
                  onPressed: _copyNuvioManifest,
                  icon: const Icon(Icons.link),
                  label: const Text('Copia manifest'),
                ),
                TextButton.icon(
                  onPressed: _openAddonReadme,
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Guida addon'),
                ),
              ]),
              if (_nuvioManifest != null) ...[
                const SizedBox(height: 10),
                SelectableText(
                  _nuvioManifest!,
                  style: TextStyle(
                    fontSize: 12,
                    color: adaptiveTextColor(context, opacity: .75),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Stremio: apri stremio://… automaticamente da Upload. '
                  'Nuvio: Impostazioni → Addons → incolla l’URL sopra.',
                  style: TextStyle(
                      color: adaptiveTextColor(context, opacity: .6),
                      fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Formati dei media'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in s.formats)
                  InputChip(
                    avatar: FormatIcon(format: f, size: 22),
                    label: Text(f),
                    onDeleted: () => s.removeFormat(f),
                  ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _newFormat,
                    onSubmitted: (_) => _addFormat(s),
                    decoration: InputDecoration(
                      labelText: AppStrings.translate('Nuovo formato'),
                      hintText: AppStrings.translate('es. CED, Video CD, UMD…'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                    onPressed: () => _addFormat(s),
                    icon: const Icon(Icons.add)),
              ]),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  for (final f in defaultFormats) {
                    s.addFormat(f);
                  }
                },
                child: const Text('Ripristina formati predefiniti'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Filtri'),
              Text(
                'Scegli quali filtri mostrare nella barra di ricerca dell’archivio. '
                'I nuovi formati aggiunti compaiono qui automaticamente.',
                style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .7),
                    fontSize: 13),
              ),
              const SizedBox(height: 8),
              _filterCheck(s, AppState.filterTypeMovie, 'Film'),
              _filterCheck(s, AppState.filterTypeTv, 'Serie TV'),
              _filterCheck(s, AppState.filterLoan, 'In prestito'),
              _filterCheck(s, AppState.filterNotArchived, 'Non archiviati'),
              _filterCheck(s, AppState.filterLostMedia, 'Lost Media'),
              const SizedBox(height: 8),
              Text(
                'Formati',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              for (final f in filterFormats)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  secondary: FormatIcon(format: f, size: 24),
                  title: Text(f, localize: false),
                  value: s.isFilterEnabled(AppState.filterFormat(f)),
                  onChanged: (v) =>
                      s.setFilterEnabled(AppState.filterFormat(f), v ?? false),
                ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed:
                    s.disabledFilters.isEmpty ? null : s.enableAllFilters,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Mostra tutti i filtri'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Zona pericolosa'),
              OutlinedButton.icon(
                onPressed: s.items.isEmpty ? null : _clearAll,
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Svuota archivio'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Media Archive 1.18\nQuesto prodotto usa l\'API di TMDB ma non è approvato o certificato da TMDB.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: adaptiveTextColor(context, opacity: .38), fontSize: 11),
          ),
        ),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Made With Love By',
                  style: TextStyle(
                      color: adaptiveTextColor(context, opacity: .54),
                      fontSize: 12)),
              TextButton(
                onPressed: _openCreatorLink,
                child: const Text('Luke133'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterCheck(AppState s, String id, String label) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label),
        value: s.isFilterEnabled(id),
        onChanged: (v) => s.setFilterEnabled(id, v ?? false),
      );

  void _addFormat(AppState s) {
    final f = _newFormat.text.trim();
    if (f.isEmpty) return;
    s.addFormat(f);
    _newFormat.clear();
  }
}
