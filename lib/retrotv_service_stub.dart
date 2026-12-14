import 'package:flutter/foundation.dart';

/// Stub per web: il server RetroTV è disponibile solo nelle versioni desktop.
class RetroTvServer extends ChangeNotifier {
  RetroTvServer._();
  static final RetroTvServer instance = RetroTvServer._();

  bool get isSupported => false;
  bool get isRunning => false;
  bool get isBusy => false;
  String get url => 'http://127.0.0.1:7777';
  String? get installDir => null;
  String? get lastError => null;
  List<String> get log => const [];

  Future<bool> checkNode() async => false;

  Future<String?> detectExisting({String? customPath}) async => null;

  Future<String> ensureInstalled({String? customPath}) async =>
      throw UnsupportedError('RetroTV è disponibile solo nell’app desktop.');

  Future<void> start({String? customPath}) async =>
      throw UnsupportedError('RetroTV è disponibile solo nell’app desktop.');

  Future<void> stop() async {}
}
