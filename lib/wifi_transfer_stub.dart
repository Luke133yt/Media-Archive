import 'package:flutter/foundation.dart';

import 'wifi_transfer_models.dart';

/// Stub per piattaforme senza `dart:io` (web).
class WifiTransferService extends ChangeNotifier {
  WifiTransferService({
    required String Function() csvProvider,
    required int Function() itemCountProvider,
    this.httpPort = defaultHttpPort,
    this.udpPort = defaultUdpPort,
  });

  static const defaultHttpPort = 48767;
  static const defaultUdpPort = 48768;

  final int httpPort;
  final int udpPort;

  bool running = false;
  String? error;
  String code = '';
  List<WifiTransferDevice> devices = [];
  List<String> localAddresses = [];
  bool scanning = false;
  String lastEvent = '';
  WifiReceivedCsv? _pending;

  String get deviceName => 'Media Archive';
  WifiReceivedCsv? takePending() {
    final value = _pending;
    _pending = null;
    return value;
  }

  Future<void> start() async {
    error = 'Il trasferimento Wi-Fi non è disponibile su questa piattaforma.';
    notifyListeners();
  }

  Future<void> stop() async {
    running = false;
    devices = [];
    scanning = false;
  }

  Future<void> discover() async {}

  Future<String?> addByAddress(String address) async =>
      'Il trasferimento Wi-Fi non è disponibile su questa piattaforma.';

  Future<WifiTransferResult> push(
          WifiTransferDevice device, String theirCode) async =>
      const WifiTransferResult(
          false, 'Il trasferimento Wi-Fi non è disponibile su questa piattaforma.');

  Future<WifiTransferResult> pull(
          WifiTransferDevice device, String theirCode) async =>
      const WifiTransferResult(
          false, 'Il trasferimento Wi-Fi non è disponibile su questa piattaforma.');
}
