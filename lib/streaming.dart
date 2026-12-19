import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'tmdb.dart';

/// Destinazione streaming cliccabile (app o sito).
class StreamingTarget {
  final String id;
  final String label;
  final Uri uri;
  final String? logoUrl;
  final bool alwaysAvailable;

  const StreamingTarget({
    required this.id,
    required this.label,
    required this.uri,
    this.logoUrl,
    this.alwaysAvailable = false,
  });
}

class StreamingLinks {
  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Uri? youtubeTrailer(List<TmdbVideo> videos) {
    for (final v in videos) {
      if (v.isYoutubeTrailer) return Uri.parse(v.youtubeUrl);
    }
    for (final v in videos) {
      if (v.site.toLowerCase() == 'youtube') {
        return Uri.parse(v.youtubeUrl);
      }
    }
    return null;
  }

  static List<StreamingTarget> buildTargets({
    required String title,
    required String type,
    required int? tmdbId,
    String? imdbId,
    WatchProvidersResult? providers,
    Uri? trailerUri,
  }) {
    final encoded = Uri.encodeComponent(title);
    final mediaType = type == 'tv' ? 'series' : 'movie';
    final stremioId = imdbId?.isNotEmpty == true
        ? imdbId!
        : (tmdbId == null ? null : 'tmdb:$tmdbId');

    // Nuvio registra lo schema `nuvio://`: apriamo direttamente la scheda del
    // titolo nell'app, senza passare da IMDb o dal sito web.
    final nuvioUri = Uri.parse(
      imdbId?.isNotEmpty == true
          ? 'nuvio://$mediaType/$imdbId'
          : (tmdbId != null
              ? 'nuvio://tmdb/$mediaType/$tmdbId'
              : 'https://nuvio.tv'),
    );

    final targets = <StreamingTarget>[
      StreamingTarget(
        id: 'nuvio',
        label: 'Nuvio',
        alwaysAvailable: true,
        uri: nuvioUri,
      ),
      StreamingTarget(
        id: 'stremio',
        label: 'Stremio',
        alwaysAvailable: true,
        uri: Uri.parse(
          stremioId == null
              ? 'https://www.stremio.com/downloads'
              : 'stremio:///detail/$mediaType/$stremioId',
        ),
      ),
      // CRTodi e Kodi sono sempre proposti insieme a Nuvio e Stremio.
      // L'apertura di CRTodi è gestita dall'interfaccia: apre l'app se
      // installata, altrimenti la pagina delle release GitHub.
      StreamingTarget(
        id: 'crtodi',
        label: 'CRTodi',
        alwaysAvailable: true,
        uri: Uri.parse('https://github.com/Luke133yt/CRTodi/releases'),
      ),
      StreamingTarget(
        id: 'kodi',
        label: 'Kodi',
        alwaysAvailable: true,
        uri: Uri.parse('https://kodi.tv/'),
      ),
    ];

    if (trailerUri != null) {
      targets.add(StreamingTarget(
        id: 'youtube-trailer',
        label: 'YouTube (trailer)',
        uri: trailerUri,
        alwaysAvailable: true,
      ));
    }

    final known = <String, Uri Function(String)>{
      'netflix': (q) => Uri.parse('https://www.netflix.com/search?q=$q'),
      'amazon prime video': (q) =>
          Uri.parse('https://www.primevideo.com/search?phrase=$q'),
      'amazon video': (q) =>
          Uri.parse('https://www.primevideo.com/search?phrase=$q'),
      'disney plus': (q) =>
          Uri.parse('https://www.disneyplus.com/search?q=$q'),
      'disney+': (q) => Uri.parse('https://www.disneyplus.com/search?q=$q'),
      'apple tv': (q) => Uri.parse('https://tv.apple.com/search?term=$q'),
      'apple tv plus': (q) => Uri.parse('https://tv.apple.com/search?term=$q'),
      'paramount plus': (q) =>
          Uri.parse('https://www.paramountplus.com/search/?q=$q'),
      'paramount+': (q) =>
          Uri.parse('https://www.paramountplus.com/search/?q=$q'),
      'hulu': (q) => Uri.parse('https://www.hulu.com/search?q=$q'),
      'max': (q) => Uri.parse('https://www.max.com/search?q=$q'),
      'hbo max': (q) => Uri.parse('https://www.max.com/search?q=$q'),
      'now': (q) => Uri.parse('https://www.nowtv.com/search?q=$q'),
      'rakuten tv': (q) => Uri.parse('https://www.rakuten.tv/it/search?q=$q'),
      'chili': (q) => Uri.parse('https://it.chili.com/search?q=$q'),
      'youtube': (q) => Uri.parse(
          'https://www.youtube.com/results?search_query=$q+full+movie'),
      'google play movies': (q) => Uri.parse(
          'https://play.google.com/store/search?q=$q&c=movies'),
      'microsoft store': (q) => Uri.parse(
          'https://www.microsoft.com/store/search/movies?q=$q'),
    };

    final seen = <String>{
      'nuvio',
      'stremio',
      'crtodi',
      'kodi',
      'youtube-trailer',
    };
    if (providers != null) {
      for (final p in providers.providers) {
        final key = p.name.toLowerCase().trim();
        final id = 'provider-${p.id}';
        if (!seen.add(id)) continue;
        final builder = known[key];
        final logo =
            p.logoPath == null ? null : TmdbClient.img(p.logoPath, size: 'w92');
        if (builder != null) {
          targets.add(StreamingTarget(
            id: id,
            label: p.name,
            uri: builder(encoded),
            logoUrl: logo,
          ));
        } else if (providers.justWatchUrl != null) {
          targets.add(StreamingTarget(
            id: id,
            label: p.name,
            uri: Uri.parse(providers.justWatchUrl!),
            logoUrl: logo,
          ));
        }
      }
      if (providers.justWatchUrl != null &&
          providers.providers.isNotEmpty &&
          seen.add('justwatch')) {
        targets.add(StreamingTarget(
          id: 'justwatch',
          label: 'JustWatch',
          uri: Uri.parse(providers.justWatchUrl!),
        ));
      }
    }

    // Nessun elenco di fallback: le piattaforme compaiono solo se TMDB le
    // segnala nel catalogo del paese selezionato. Nuvio e Stremio restano.
    return targets;
  }
}
