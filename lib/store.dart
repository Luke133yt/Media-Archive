import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'formats.dart';
import 'localization.dart';
import 'models.dart';
import 'tmdb.dart';

class ImportResult {
  final int added;
  final int duplicates;

  const ImportResult({required this.added, required this.duplicates});
}

class AppState extends ChangeNotifier {
  /// Ogni quanti avvii viene ricontrollato il catalogo streaming del paese.
  static const streamingRefreshLaunches = 10;
  static const _streamingCacheKey = 'streamingProviders';

  /// Identificatori dei filtri configurabili dalla sezione Impostazioni → Filtri.
  static const filterTypeMovie = 'type_movie';
  static const filterTypeTv = 'type_tv';
  static const filterLoan = 'loan';
  static const filterNotArchived = 'not_archived';
  static const filterLostMedia = 'lost_media';
  static String filterFormat(String format) => 'format:$format';

  List<MediaItem> items = [];
  List<String> formats = List.of(defaultFormats);
  String apiKey = '';
  String appLanguage = 'en';
  String tmdbLang = 'it-IT';
  String mediaLanguage = 'Italiano';
  String streamingCountry = 'IT';
  bool reduceResources = false;
  bool darkTheme = true;
  int launchCount = 0;
  Map<String, dynamic> _streamingCache = {};
  /// Filtri disattivati in Impostazioni → Filtri (per impostazione predefinita
  /// sono tutti attivi, compresi i formati aggiunti in seguito).
  Set<String> disabledFilters = {};

  late SharedPreferences _p;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    apiKey = _p.getString('apiKey') ?? '';
    appLanguage = _p.getString('appLanguage') ?? 'en';
    AppStrings.language = appLanguage;
    reduceResources = _p.getBool('reduceResources') ?? false;
    darkTheme = _p.getBool('darkTheme') ?? true;

    launchCount = (_p.getInt('launchCount') ?? 0) + 1;
    await _p.setInt('launchCount', launchCount);

    final sysCode = ui.PlatformDispatcher.instance.locale.languageCode;
    tmdbLang = _p.getString('tmdbLang') ?? _defaultTmdbLang(sysCode);
    mediaLanguage =
        _p.getString('mediaLanguage') ?? languageNameFromCode(sysCode);
    streamingCountry = _p.getString('streamingCountry') ??
        _defaultCountryFromLanguage(tmdbLang);
    disabledFilters =
        (_p.getStringList('disabledFilters') ?? const []).toSet();

    final rawCache = _p.getString(_streamingCacheKey);
    if (rawCache != null && rawCache.isNotEmpty) {
      try {
        _streamingCache =
            Map<String, dynamic>.from(jsonDecode(rawCache) as Map);
      } catch (e) {
        debugPrint('Errore lettura cache streaming: $e');
      }
    }
    _pruneStreamingCache();

    final f = _p.getStringList('formats');
    if (f != null && f.isNotEmpty) formats = f;

    final raw = _p.getString('items');
    if (raw != null) {
      try {
        items = (jsonDecode(raw) as List)
            .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (e) {
        debugPrint('Errore lettura archivio: $e');
      }
    }
  }

  String _defaultTmdbLang(String code) {
    const m = {
      'it': 'it-IT',
      'en': 'en-US',
      'fr': 'fr-FR',
      'de': 'de-DE',
      'es': 'es-ES',
      'pt': 'pt-BR',
      'ja': 'ja-JP',
    };
    return m[code] ?? 'en-US';
  }

  String _defaultCountryFromLanguage(String lang) {
    final parts = lang.split(RegExp(r'[-_]'));
    if (parts.length >= 2 && parts[1].length == 2) {
      return parts[1].toUpperCase();
    }
    const m = {
      'it': 'IT',
      'en': 'US',
      'fr': 'FR',
      'de': 'DE',
      'es': 'ES',
      'pt': 'BR',
      'ja': 'JP',
    };
    return m[parts.first.toLowerCase()] ?? 'US';
  }

  Future<void> _save() async {
    await _p.setString(
        'items', jsonEncode(items.map((e) => e.toJson()).toList()));
    await _p.setStringList('formats', formats);
    await _p.setString('apiKey', apiKey);
    await _p.setString('appLanguage', appLanguage);
    await _p.setString('tmdbLang', tmdbLang);
    await _p.setString('mediaLanguage', mediaLanguage);
    await _p.setString('streamingCountry', streamingCountry);
    await _p.setStringList('disabledFilters', disabledFilters.toList());
    await _p.setBool('reduceResources', reduceResources);
    await _p.setBool('darkTheme', darkTheme);
    await _saveStreamingCache();
  }

  void _commit() {
    notifyListeners();
    _save();
  }

  TmdbClient? get tmdb => apiKey.trim().isEmpty
      ? null
      : TmdbClient(apiKey.trim(), tmdbLang, country: streamingCountry);

  // ---------- Cache piattaforme streaming ----------

  String _cacheKey(int tmdbId, String type) =>
      '$type:$tmdbId:${streamingCountry.toLowerCase()}';

  /// Restituisce i provider in cache solo se appartengono al paese scelto e
  /// sono stati verificati negli ultimi [streamingRefreshLaunches] avvii.
  WatchProvidersResult? cachedProviders(int tmdbId, String type) {
    final entry = _streamingCache[_cacheKey(tmdbId, type)];
    if (entry is! Map) return null;
    final country = (entry['country'] ?? '').toString().toUpperCase();
    if (country != streamingCountry.toUpperCase()) return null;
    final checkedAtLaunch = (entry['launch'] as num?)?.toInt() ?? 0;
    if (launchCount - checkedAtLaunch >= streamingRefreshLaunches) return null;
    final providers = <WatchProviderInfo>[];
    for (final p in (entry['providers'] as List? ?? const [])) {
      if (p is! Map) continue;
      providers.add(WatchProviderInfo(
        id: (p['id'] as num?)?.toInt() ?? 0,
        name: (p['name'] ?? '').toString(),
        logoPath: p['logoPath'] as String?,
        offerType: (p['offerType'] ?? 'flatrate').toString(),
      ));
    }
    return WatchProvidersResult(
      country: country,
      justWatchUrl: entry['link']?.toString(),
      providers: providers,
    );
  }

  Future<void> cacheProviders(
      int tmdbId, String type, WatchProvidersResult result) async {
    _streamingCache[_cacheKey(tmdbId, type)] = {
      'country': result.country.toUpperCase(),
      'link': result.justWatchUrl,
      'launch': launchCount,
      'providers': [
        for (final p in result.providers)
          {
            'id': p.id,
            'name': p.name,
            'logoPath': p.logoPath,
            'offerType': p.offerType,
          },
      ],
    };
    await _saveStreamingCache();
  }

  Future<void> _saveStreamingCache() async {
    try {
      await _p.setString(_streamingCacheKey, jsonEncode(_streamingCache));
    } catch (e) {
      debugPrint('Errore salvataggio cache streaming: $e');
    }
  }

  /// Al decimo avvio elimina le verifiche vecchie: alla prossima apertura del
  /// titolo i provider vengono richiesti di nuovo a TMDB.
  void _pruneStreamingCache() {
    if (launchCount % streamingRefreshLaunches != 0) return;
    _streamingCache.removeWhere((key, value) {
      if (value is! Map) return true;
      final country = (value['country'] ?? '').toString().toUpperCase();
      final checkedAtLaunch = (value['launch'] as num?)?.toInt() ?? 0;
      return country != streamingCountry.toUpperCase() ||
          launchCount - checkedAtLaunch >= streamingRefreshLaunches;
    });
  }

  MediaItem? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  void upsert(MediaItem item) {
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.add(item);
    }
    _ensureFormat(item.format);
    _commit();
  }

  Future<void> saveLoan(String id, LoanInfo? loan) async {
    final index = items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    items[index] = items[index].clone()..loan = loan;
    notifyListeners();
    await _save();
  }

  void remove(String id) {
    items.removeWhere((e) => e.id == id);
    _commit();
  }

  void _ensureFormat(String f) {
    final t = f.trim();
    if (t.isEmpty) return;
    if (!formats.any((e) => e.toLowerCase() == t.toLowerCase())) {
      formats.add(t);
    }
  }

  void addFormat(String f) {
    _ensureFormat(f);
    _commit();
  }

  void removeFormat(String f) {
    formats.remove(f);
    disabledFilters.remove(AppState.filterFormat(f));
    _commit();
  }

  /// True se il filtro deve essere mostrato nella barra dell'archivio.
  bool isFilterEnabled(String id) => !disabledFilters.contains(id);

  void setFilterEnabled(String id, bool enabled) {
    if (enabled) {
      disabledFilters.remove(id);
    } else {
      disabledFilters.add(id);
    }
    _commit();
  }

  void enableAllFilters() {
    if (disabledFilters.isEmpty) return;
    disabledFilters.clear();
    _commit();
  }

  void updateSettings({
    String? key,
    String? appLanguage,
    String? lang,
    String? mediaLang,
    String? country,
    bool? reduceResources,
    bool? darkTheme,
  }) {
    if (key != null) apiKey = key;
    if (appLanguage != null) {
      this.appLanguage = appLanguage;
      AppStrings.language = appLanguage;
    }
    if (lang != null) tmdbLang = lang;
    if (mediaLang != null) mediaLanguage = mediaLang;
    if (country != null && country.toUpperCase() != streamingCountry) {
      streamingCountry = country.toUpperCase();
      // I provider del paese precedente non valgono più.
      _streamingCache.clear();
    }
    if (reduceResources != null) this.reduceResources = reduceResources;
    if (darkTheme != null) this.darkTheme = darkTheme;
    _commit();
  }

  // ---------- Backup / import ----------

  Map<String, dynamic> exportMap() => {
        'app': 'media_archive',
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'formats': formats,
        'items': items.map((e) => e.toJson()).toList(),
      };

  /// Importa un elenco di elementi. Con [replace] sostituisce l'archivio;
  /// normalmente l'unione salta duplicati per ID TMDB o dati del titolo.
  /// [allowDuplicates] conserva invece tutti gli elementi del file importato.
  ImportResult importItems(List<MediaItem> incoming,
      {List<String> extraFormats = const [],
      bool replace = false,
      bool allowDuplicates = false}) {
    if (replace) items = [];
    String normalize(String value) {
      var result = value.trim().toLowerCase();
      const accents = {
        'à': 'a',
        'á': 'a',
        'â': 'a',
        'ä': 'a',
        'ã': 'a',
        'å': 'a',
        'è': 'e',
        'é': 'e',
        'ê': 'e',
        'ë': 'e',
        'ì': 'i',
        'í': 'i',
        'î': 'i',
        'ï': 'i',
        'ò': 'o',
        'ó': 'o',
        'ô': 'o',
        'ö': 'o',
        'õ': 'o',
        'ù': 'u',
        'ú': 'u',
        'û': 'u',
        'ü': 'u',
        'ç': 'c',
        'ñ': 'n',
      };
      for (final entry in accents.entries) {
        result = result.replaceAll(entry.key, entry.value);
      }
      return String.fromCharCodes(result.runes.where((rune) =>
          rune > 127 ||
          (rune >= 48 && rune <= 57) ||
          (rune >= 97 && rune <= 122)));
    }

    Set<String> titleKeys(MediaItem item) {
      final year = item.year?.toString() ?? '';
      final keys = <String>{};
      for (final title in {item.title, item.originalTitle}) {
        final normalizedTitle = normalize(title);
        if (normalizedTitle.isEmpty) continue;
        keys.add('title:${item.type}:$normalizedTitle|$year');
      }
      return keys;
    }

    String formatKey(MediaItem item) => normalize(item.format);
    bool isUnspecified(MediaItem item) =>
        formatKey(item) == normalize('Non Specificato');
    Set<String> duplicateKeys(MediaItem item) => {
          if (item.tmdbId != null) 'tmdb:${item.type}:${item.tmdbId}',
          for (final title in titleKeys(item)) '$title|${formatKey(item)}',
        };

    final ids = items.map((item) => item.id).toSet();
    final keys = <String>{for (final item in items) ...duplicateKeys(item)};
    final byTitle = <String, List<MediaItem>>{};
    for (final item in items) {
      for (final title in titleKeys(item)) {
        byTitle.putIfAbsent(title, () => []).add(item);
      }
    }
    var added = 0;
    var duplicates = 0;
    for (final original in incoming) {
      // Re-importing a backup may repeat its internal UUID. Give that copy a
      // fresh local ID so both records remain independently editable.
      final i = allowDuplicates && ids.contains(original.id)
          ? MediaItem.fromJson(original.toJson()..['id'] = null)
          : original;
      final incomingKeys = duplicateKeys(i);
      final hasUnspecifiedFormatMatch = titleKeys(i).any((title) =>
          (isUnspecified(i) && byTitle.containsKey(title)) ||
          (byTitle[title]?.any(isUnspecified) ?? false));
      if (!allowDuplicates &&
          (ids.contains(i.id) ||
              incomingKeys.any(keys.contains) ||
              hasUnspecifiedFormatMatch)) {
        duplicates++;
        continue;
      }
      items.add(i);
      ids.add(i.id);
      keys.addAll(incomingKeys);
      for (final title in titleKeys(i)) {
        byTitle.putIfAbsent(title, () => []).add(i);
      }
      _ensureFormat(i.format);
      added++;
    }
    for (final f in extraFormats) {
      _ensureFormat(f);
    }
    _commit();
    return ImportResult(added: added, duplicates: duplicates);
  }

  void clearAll() {
    items = [];
    _commit();
  }
}
