import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Avvia e ferma il server locale di RetroTV (Node.js) dalla app desktop.
/// Se RetroTV non è presente, scarica l'ultima release da GitHub e la estrae
/// nella cartella di supporto dell'app.
class RetroTvServer extends ChangeNotifier {
  RetroTvServer._();
  static final RetroTvServer instance = RetroTvServer._();

  static const _port = 7777;
  static const _repo = 'Luke133yt/RetroTV';

  Process? _process;
  String? _installDir;
  String? _lastError;
  bool _busy = false;
  final List<String> _log = [];

  bool get isSupported =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  bool get isRunning => _process != null;
  bool get isBusy => _busy;
  String get url => 'http://127.0.0.1:$_port';
  String? get installDir => _installDir;
  String? get lastError => _lastError;
  List<String> get log => List.unmodifiable(_log);

  Future<bool> checkNode() async {
    try {
      final result = await Process.run('node', ['--version'],
          runInShell: true, stdoutEncoding: utf8, stderrEncoding: utf8);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  void _appendLog(String line) {
    final clean = line.trimRight();
    if (clean.isEmpty) return;
    _log.add(clean);
    if (_log.length > 200) _log.removeRange(0, _log.length - 200);
    notifyListeners();
  }

  /// Cerca RetroTV in [customPath] e nelle posizioni più comuni senza
  /// scaricare nulla. Restituisce la cartella che contiene `server.js`.
  Future<String?> detectExisting({String? customPath}) async {
    final existing = await _findExisting(customPath);
    if (existing != null) {
      _installDir = existing;
      notifyListeners();
    }
    return existing;
  }

  /// Cerca RetroTV in [customPath] e nelle posizioni più comuni. Se non c'è,
  /// scarica la release più recente e la installa. Restituisce la cartella
  /// che contiene `server.js`.
  Future<String> ensureInstalled({String? customPath}) async {
    final existing = await _findExisting(customPath);
    if (existing != null) {
      _installDir = existing;
      notifyListeners();
      return existing;
    }
    return _downloadLatestRelease();
  }

  Future<String?> _findExisting(String? customPath) async {
    final support = await getApplicationSupportDirectory();
    final home = Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        '';
    final candidates = <String>[
      if (customPath != null && customPath.trim().isNotEmpty)
        customPath.trim(),
      p.join(support.path, 'retrotv'),
      p.join(support.path, 'RetroTV'),
      p.join(Directory.current.path, 'RetroTV'),
      p.join(Directory.current.path, '..', 'RetroTV'),
      if (home.isNotEmpty) p.join(home, 'RetroTV'),
      if (home.isNotEmpty) p.join(home, 'Desktop', 'RetroTV'),
      if (home.isNotEmpty) p.join(home, 'Documents', 'RetroTV'),
      if (home.isNotEmpty) p.join(home, 'Downloads', 'RetroTV'),
    ];
    for (final candidate in candidates) {
      final dir = Directory(candidate);
      if (!dir.existsSync()) continue;
      final found = _findServerJs(dir);
      if (found != null) return found;
    }
    return null;
  }

  String? _findServerJs(Directory dir, [int depth = 0]) {
    try {
      if (File(p.join(dir.path, 'server.js')).existsSync()) return dir.path;
      if (depth >= 2) return null;
      for (final entity in dir.listSync(followLinks: false)) {
        if (entity is Directory) {
          final found = _findServerJs(entity, depth + 1);
          if (found != null) return found;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<String> _downloadLatestRelease() async {
    _appendLog('RetroTV non trovato: scarico l’ultima release da GitHub…');
    final support = await getApplicationSupportDirectory();
    final destination = Directory(p.join(support.path, 'retrotv'));
    destination.createSync(recursive: true);

    final api = Uri.parse('https://api.github.com/repos/$_repo/releases/latest');
    final release = await http.get(api, headers: const {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'MediaArchive-RetroTV',
    });
    if (release.statusCode != 200) {
      throw Exception(
          'Impossibile leggere le release di RetroTV (${release.statusCode}).');
    }
    final json = jsonDecode(utf8.decode(release.bodyBytes)) as Map;
    final assets = (json['assets'] as List? ?? const []);
    Map? asset;
    for (final item in assets) {
      final name = (item['name'] ?? '').toString().toLowerCase();
      if (name.endsWith('.tar.gz')) {
        asset = Map<String, dynamic>.from(item as Map);
        break;
      }
    }
    if (asset == null) {
      throw Exception('Nessun archivio .tar.gz trovato nella release RetroTV.');
    }
    final downloadUrl = (asset['browser_download_url'] ?? '').toString();
    _appendLog('Scarico ${asset['name']}…');
    final response = await http.get(Uri.parse(downloadUrl));
    if (response.statusCode != 200) {
      throw Exception('Download RetroTV non riuscito (${response.statusCode}).');
    }

    final tarBytes = const GZipDecoder().decodeBytes(response.bodyBytes);
    final archive = TarDecoder().decodeBytes(tarBytes);
    var extracted = 0;
    for (final file in archive) {
      if (!file.isFile) continue;
      final relative = file.name
          .replaceAll('\\', '/')
          .replaceFirst(RegExp(r'^/+'), '');
      final target = p.normalize(p.join(destination.path, relative));
      if (!p.isWithin(destination.path, target)) continue;
      final out = File(target);
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(file.content);
      extracted++;
    }
    if (extracted == 0) {
      throw Exception('L’archivio RetroTV non conteneva file.');
    }
    final found = _findServerJs(destination);
    if (found == null) {
      throw Exception('server.js non trovato nella release RetroTV.');
    }
    _installDir = found;
    _appendLog('RetroTV installato in $found');
    notifyListeners();
    return found;
  }

  Future<void> start({String? customPath}) async {
    if (_process != null) return;
    _busy = true;
    _lastError = null;
    _log.clear();
    notifyListeners();
    try {
      if (!await checkNode()) {
        throw Exception(
            'Node.js 18 o successivo non è installato. Scaricalo da nodejs.org e riprova.');
      }
      if (await _probe()) {
        throw Exception(
            'RetroTV risulta già attivo su $url. Aprilo dal browser integrato.');
      }
      final dir = await ensureInstalled(customPath: customPath);
      _appendLog('Avvio node server.js in $dir');
      final env = Map<String, String>.from(Platform.environment);
      env['RETROTV_PORT'] = '$_port';
      env['RETROTV_HOST'] = '127.0.0.1';
      // Senza shell, così il processo figlio è davvero `node` e il toggle
      // "Avvia server" può fermarlo chiudendolo.
      final process = await Process.start(
        'node',
        ['server.js'],
        workingDirectory: dir,
        environment: env,
      );
      _process = process;
      process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(_appendLog);
      process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(_appendLog);
      unawaited(process.exitCode.then((code) {
        if (_process == process) _process = null;
        if (code != 0) {
          _lastError = 'Il server RetroTV si è chiuso (codice $code).';
        }
        notifyListeners();
      }));
      notifyListeners();

      if (!await _waitUntilReady()) {
        await stop();
        throw Exception(
            'RetroTV non ha risposto su $url. Controlla il log e che Node.js sia aggiornato.');
      }
      _appendLog('RetroTV pronto su $url');
    } catch (e) {
      _lastError = e.toString();
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> _waitUntilReady() async {
    for (var i = 0; i < 30; i++) {
      if (await _probe()) return true;
      if (_process == null) return false;
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return false;
  }

  Future<bool> _probe() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 2);
    try {
      final request = await client.getUrl(Uri.parse('$url/manifest.json'));
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> stop() async {
    final process = _process;
    _process = null;
    if (process != null) {
      try {
        process.kill(ProcessSignal.sigterm);
        await process.exitCode
            .timeout(const Duration(seconds: 4), onTimeout: () {
          process.kill(ProcessSignal.sigkill);
          return -1;
        });
      } catch (_) {
        try {
          process.kill(ProcessSignal.sigkill);
        } catch (_) {}
      }
    }
    _appendLog('Server RetroTV fermato');
    notifyListeners();
  }

  @override
  void dispose() {
    _process?.kill(ProcessSignal.sigterm);
    super.dispose();
  }
}
