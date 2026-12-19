import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

const crtodiRepoUrl = 'https://github.com/Luke133yt/CRTodi';
const crtodiReleasesUrl = 'https://github.com/Luke133yt/CRTodi/releases';

/// Apre CRTodi se è già installato sul dispositivo; in caso contrario va
/// sulla pagina delle release GitHub da cui scaricarlo.
Future<bool> openCrtodiOrReleases() async {
  if (await openInstalledCrtodi()) return true;
  try {
    return await launchUrl(
      Uri.parse(crtodiReleasesUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// Prova ad avviare CRTodi se presente. Restituisce false se non trovato.
Future<bool> openInstalledCrtodi() async {
  // Se in futuro CRTodi registrerà uno schema URI, lo preferiamo.
  try {
    final scheme = Uri.parse('crtodi://');
    if (await canLaunchUrl(scheme)) {
      if (await launchUrl(scheme, mode: LaunchMode.externalApplication)) {
        return true;
      }
    }
  } catch (_) {}

  try {
    if (Platform.isWindows) return await _openWindows();
    if (Platform.isMacOS) return await _openMacOS();
    if (Platform.isLinux) return await _openLinux();
  } catch (_) {}
  return false;
}

Future<bool> _startDetached(String executable, List<String> args,
    {String? workingDirectory}) async {
  try {
    await Process.start(
      executable,
      args,
      workingDirectory: workingDirectory,
      mode: ProcessStartMode.detached,
    );
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> _openWindows() async {
  final env = Platform.environment;
  final candidates = <String>[];
  void add(String? base, String relative) {
    if (base == null || base.isEmpty) return;
    candidates.add('$base\\$relative');
  }

  add(env['ProgramFiles'], r'CRTodi\crtodi.exe');
  add(env['ProgramFiles(x86)'], r'CRTodi\crtodi.exe');
  add(env['LOCALAPPDATA'], r'Programs\CRTodi\crtodi.exe');
  add(env['LOCALAPPDATA'], r'CRTodi\crtodi.exe');

  for (final path in candidates) {
    if (File(path).existsSync()) {
      final dir = File(path).parent.path;
      if (await _startDetached(path, const [], workingDirectory: dir)) {
        return true;
      }
    }
  }

  // Eseguibile nel PATH.
  try {
    final where = await Process.run('where', ['crtodi.exe']);
    if (where.exitCode == 0) {
      for (final line in where.stdout.toString().split(RegExp(r'\r?\n'))) {
        final path = line.trim();
        if (path.isEmpty || !File(path).existsSync()) continue;
        if (await _startDetached(path, const [],
            workingDirectory: File(path).parent.path)) {
          return true;
        }
      }
    }
  } catch (_) {}

  // Registrazioni App Paths / disinstallazione.
  final regQueries = <List<String>>[
    [
      'query',
      r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\crtodi.exe',
      '/ve',
    ],
    [
      'query',
      r'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\crtodi.exe',
      '/ve',
    ],
    [
      'query',
      r'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{CRTodi}_is1',
      '/v',
      'InstallLocation',
    ],
    [
      'query',
      r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{CRTodi}_is1',
      '/v',
      'InstallLocation',
    ],
    [
      'query',
      r'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{CRTodi}_is1',
      '/v',
      'InstallLocation',
    ],
  ];
  for (final args in regQueries) {
    try {
      final r = await Process.run('reg', args);
      if (r.exitCode != 0) continue;
      final out = r.stdout.toString();
      final match = RegExp(r'REG_(?:EXPAND_)?SZ\s+(.+)').firstMatch(out);
      final value = match?.group(1)?.trim();
      if (value == null || value.isEmpty) continue;
      final exe = value.toLowerCase().endsWith('.exe')
          ? value
          : '$value\\crtodi.exe';
      if (!File(exe).existsSync()) continue;
      if (await _startDetached(exe, const [],
          workingDirectory: File(exe).parent.path)) {
        return true;
      }
    } catch (_) {}
  }
  return false;
}

Future<bool> _openMacOS() async {
  final home = Platform.environment['HOME'];
  final apps = [
    '/Applications/CRTodi.app',
    if (home != null && home.isNotEmpty) '$home/Applications/CRTodi.app',
  ];
  for (final app in apps) {
    if (Directory(app).existsSync()) {
      if (await _startDetached('open', [app])) return true;
    }
  }
  return false;
}

Future<bool> _openLinux() async {
  final home = Platform.environment['HOME'];
  final candidates = [
    '/usr/bin/crtodi',
    '/usr/local/bin/crtodi',
    '/opt/CRTodi/crtodi',
    if (home != null && home.isNotEmpty) '$home/.local/bin/crtodi',
    if (home != null && home.isNotEmpty) '$home/Applications/CRTodi/crtodi',
  ];
  for (final path in candidates) {
    if (File(path).existsSync()) {
      if (await _startDetached(path, const [],
          workingDirectory: File(path).parent.path)) {
        return true;
      }
    }
  }
  try {
    final which = await Process.run('which', ['crtodi']);
    if (which.exitCode == 0) {
      final path = which.stdout.toString().trim();
      if (path.isNotEmpty && File(path).existsSync()) {
        return await _startDetached(path, const [],
            workingDirectory: File(path).parent.path);
      }
    }
  } catch (_) {}
  return false;
}
