import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'wifi_transfer_models.dart';

/// Trasferisce il CSV della libreria tra due dispositivi sulla stessa rete
/// Wi-Fi/LAN, come la sincronizzazione della cronologia di CRTodi.
///
/// Il server resta attivo solo mentre la finestra di trasferimento è aperta,
/// quindi entrambi i dispositivi devono tenerla aperta. Ogni dispositivo mostra
/// un codice di 4 cifre; chi invia o scarica deve digitare il codice mostrato
/// sull'altro dispositivo.
class WifiTransferService extends ChangeNotifier {
  WifiTransferService({
    required String Function() csvProvider,
    required int Function() itemCountProvider,
    this.httpPort = defaultHttpPort,
    this.udpPort = defaultUdpPort,
  })  : _csvProvider = csvProvider,
        _itemCountProvider = itemCountProvider;

  static const defaultHttpPort = 48767;
  static const defaultUdpPort = 48768;

  final String Function() _csvProvider;
  final int Function() _itemCountProvider;
  final int httpPort;
  final int udpPort;

  HttpServer? _http;
  RawDatagramSocket? _udp;
  bool running = false;
  String? error;
  String code = '';
  List<WifiTransferDevice> devices = [];
  List<String> localAddresses = [];
  bool scanning = false;
  String lastEvent = '';
  WifiReceivedCsv? _pending;

  final String _deviceId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

  late final String deviceName = _buildDeviceName();

  String _buildDeviceName() {
    final platform = _platformLabel();
    String host = '';
    try {
      host = Platform.localHostname.trim();
    } catch (_) {}
    if (host.isEmpty ||
        host.toLowerCase() == 'localhost' ||
        host.toLowerCase() == 'unknown') {
      return 'Media Archive · $platform';
    }
    return '$host · $platform';
  }

  String _platformLabel() {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isLinux) return 'Linux';
    return Platform.operatingSystem;
  }

  WifiReceivedCsv? takePending() {
    final value = _pending;
    _pending = null;
    return value;
  }

  // ----------------------------------------------------------------- server
  Future<void> start() async {
    if (running) return;
    error = null;
    _pending = null;
    lastEvent = '';
    code = (1000 + Random.secure().nextInt(9000)).toString();
    try {
      _http = await HttpServer.bind(InternetAddress.anyIPv4, httpPort,
          shared: false);
      _http!.listen(_onRequest, onError: (_) {});
    } catch (e) {
      error = 'Impossibile aprire la porta $httpPort: $e';
      notifyListeners();
      return;
    }
    try {
      _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort,
          reuseAddress: true);
      _udp!.broadcastEnabled = true;
      _udp!.listen(_onDatagram, onError: (_) {});
    } catch (_) {
      // La scoperta automatica è opzionale: resta l'aggiunta manuale per IP.
      _udp = null;
    }
    running = true;
    await _refreshAddresses();
    notifyListeners();
  }

  Future<void> stop() async {
    running = false;
    _udp?.close();
    _udp = null;
    await _http?.close(force: true);
    _http = null;
    devices = [];
    scanning = false;
    lastEvent = '';
    notifyListeners();
  }

  Future<void> _refreshAddresses() async {
    try {
      final ifs = await NetworkInterface.list(
          type: InternetAddressType.IPv4, includeLoopback: false);
      localAddresses = [
        for (final i in ifs)
          for (final a in i.addresses) a.address,
      ];
    } catch (_) {
      localAddresses = [];
    }
  }

  Map<String, dynamic> _hello() => {
        'app': 'media_archive',
        'id': _deviceId,
        'name': deviceName,
        'port': _http?.port ?? httpPort,
        'platform': _platformLabel(),
      };

  void _onDatagram(RawSocketEvent e) {
    if (e != RawSocketEvent.read) return;
    final d = _udp?.receive();
    if (d == null) return;
    if (utf8.decode(d.data, allowMalformed: true).trim() !=
        'MEDIAARCHIVE_CSV?') {
      return;
    }
    _udp?.send(utf8.encode(jsonEncode(_hello())), d.address, d.port);
  }

  Future<void> _onRequest(HttpRequest req) async {
    final res = req.response;
    try {
      if (req.method == 'GET' && req.uri.path == '/hello') {
        _json(res, 200, _hello());
        return;
      }
      if (req.headers.value('x-transfer-code') != code) {
        _json(res, 403, {'error': 'wrong code'});
        return;
      }
      if (req.method == 'GET' && req.uri.path == '/export-csv') {
        _json(res, 200, _payload());
        lastEvent = 'Un altro dispositivo ha scaricato la tua libreria';
        notifyListeners();
        return;
      }
      if (req.method == 'POST' && req.uri.path == '/import-csv') {
        final body = await utf8.decoder.bind(req).join();
        final data = Map<String, dynamic>.from(jsonDecode(body) as Map);
        final received = _deliver(data, req.connectionInfo?.remoteAddress.address);
        _json(res, 200, {
          'ok': true,
          'titles': received.titles,
        });
        return;
      }
      _json(res, 404, {'error': 'not found'});
    } catch (e) {
      try {
        _json(res, 500, {'error': '$e'});
      } catch (_) {}
    }
  }

  void _json(HttpResponse res, int status, Object body) {
    res.statusCode = status;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(body));
    res.close();
  }

  Map<String, dynamic> _payload() {
    final now = DateTime.now();
    final stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    return {
      'app': 'media_archive',
      'from': deviceName,
      'fileName': 'media_archive_export_$stamp.csv',
      'titles': _itemCountProvider(),
      'csv': _csvProvider(),
    };
  }

  WifiReceivedCsv _deliver(Map<String, dynamic> data, String? fallbackFrom) {
    final csv = data['csv'];
    if (csv is! String || csv.trim().isEmpty) {
      throw const FormatException('CSV mancante');
    }
    final from = (data['from'] ?? '').toString().trim();
    final fileName = (data['fileName'] ?? '').toString().trim();
    final received = WifiReceivedCsv(
      fileName: fileName.isEmpty ? 'media_archive_export.csv' : fileName,
      content: csv,
      from: from.isEmpty ? (fallbackFrom ?? 'dispositivo') : from,
      titles: (data['titles'] as num?)?.toInt() ?? 0,
    );
    _pending = received;
    lastEvent = 'CSV ricevuto da ${received.from}';
    notifyListeners();
    return received;
  }

  // --------------------------------------------------------------- discovery
  Future<void> discover() async {
    if (scanning) return;
    scanning = true;
    notifyListeners();
    final found = <String, WifiTransferDevice>{};
    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      sock.broadcastEnabled = true;
      sock.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = sock?.receive();
        if (d == null) return;
        try {
          final j = Map<String, dynamic>.from(
              jsonDecode(utf8.decode(d.data)) as Map);
          if (j['app'] != 'media_archive') return;
          final id = (j['id'] ?? '').toString();
          if (id.isEmpty || id == _deviceId) return;
          found[id] = WifiTransferDevice(
            id: id,
            name: (j['name'] ?? d.address.address).toString(),
            host: d.address.address,
            port: (j['port'] as num?)?.toInt() ?? httpPort,
            platform: (j['platform'] ?? '').toString(),
          );
        } catch (_) {}
      });
      final msg = utf8.encode('MEDIAARCHIVE_CSV?');
      sock.send(msg, InternetAddress('255.255.255.255'), udpPort);
      // Broadcast diretto della /24 locale: alcuni router bloccano 255.255.255.255.
      for (final a in localAddresses) {
        final p = a.split('.');
        if (p.length == 4) {
          sock.send(msg, InternetAddress('${p[0]}.${p[1]}.${p[2]}.255'), udpPort);
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 2500));
    } catch (_) {
      // La scoperta automatica è best effort.
    } finally {
      sock?.close();
    }
    for (final d in devices) {
      found.putIfAbsent(d.id, () => d); // mantiene i dispositivi aggiunti a mano
    }
    devices = found.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    scanning = false;
    notifyListeners();
  }

  /// Aggiunge un dispositivo tramite indirizzo IP (o IP:porta) quando il
  /// broadcast è bloccato dal router.
  Future<String?> addByAddress(String address) async {
    final a = address.trim();
    if (a.isEmpty) return 'Inserisci un indirizzo';
    final host = a.contains(':') ? a.split(':').first : a;
    final port =
        a.contains(':') ? int.tryParse(a.split(':').last) ?? httpPort : httpPort;
    try {
      final r = await http
          .get(Uri.parse('http://$host:$port/hello'))
          .timeout(const Duration(seconds: 4));
      final j = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
      if (j['app'] != 'media_archive') {
        return 'Quel dispositivo non usa Media Archive';
      }
      final id = (j['id'] ?? '').toString();
      devices = [
        ...devices.where((d) => d.id != id),
        WifiTransferDevice(
          id: id,
          name: (j['name'] ?? host).toString(),
          host: host,
          port: port,
          platform: (j['platform'] ?? '').toString(),
        ),
      ];
      notifyListeners();
      return null;
    } catch (_) {
      return 'Nessun dispositivo Media Archive trovato a $host. '
          'Apri il trasferimento Wi-Fi sull’altro dispositivo.';
    }
  }

  // ------------------------------------------------------------------ actions
  /// Invia il CSV di questo dispositivo a [device].
  Future<WifiTransferResult> push(
      WifiTransferDevice device, String theirCode) async {
    try {
      final payload = _payload();
      final r = await http
          .post(device.uri('/import-csv'),
              headers: {
                'X-Transfer-Code': theirCode.trim(),
                'Content-Type': 'application/json',
              },
              body: jsonEncode(payload))
          .timeout(const Duration(seconds: 60));
      if (r.statusCode == 403) {
        return const WifiTransferResult(false, 'Codice errato');
      }
      if (r.statusCode != 200) {
        return WifiTransferResult(false, 'Errore ${r.statusCode}');
      }
      final j = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
      return WifiTransferResult(
        true,
        'ok',
        titles: (j['titles'] as num?)?.toInt() ??
            (payload['titles'] as num?)?.toInt() ??
            0,
      );
    } catch (e) {
      return WifiTransferResult(false, 'Impossibile raggiungere ${device.name}');
    }
  }

  /// Scarica il CSV di [device] e lo mette a disposizione della UI.
  Future<WifiTransferResult> pull(
      WifiTransferDevice device, String theirCode) async {
    try {
      final r = await http.get(device.uri('/export-csv'), headers: {
        'X-Transfer-Code': theirCode.trim(),
      }).timeout(const Duration(seconds: 60));
      if (r.statusCode == 403) {
        return const WifiTransferResult(false, 'Codice errato');
      }
      if (r.statusCode != 200) {
        return WifiTransferResult(false, 'Errore ${r.statusCode}');
      }
      final data = Map<String, dynamic>.from(
          jsonDecode(utf8.decode(r.bodyBytes)) as Map);
      final received = _deliver(data, device.host);
      return WifiTransferResult(true, 'ok', titles: received.titles);
    } catch (e) {
      return WifiTransferResult(false, 'Impossibile raggiungere ${device.name}');
    }
  }
}
