import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../crtodi_launcher.dart';
import '../localization.dart' show Text;
import 'crt_icon.dart';
import 'glass.dart';

/// Pagina che sponsorizza CRTodi, l'alternativa a Kodi con l'anima CRT.
class CrtodiPage extends StatelessWidget {
  const CrtodiPage({super.key});

  Future<void> _openCrtodi(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await openCrtodiOrReleases();
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Impossibile aprire CRTodi.')),
      );
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(content: Text('Impossibile aprire $url', localize: false)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
      color: adaptiveTextColor(context, opacity: .7),
      fontSize: 13,
      height: 1.4,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CrtSmiley(size: 30),
            SizedBox(width: 10),
            Text('CRTodi'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CrtSmiley(size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CRTodi',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'L’alternativa a Kodi con l’anima CRT',
                            style: TextStyle(
                              color: adaptiveTextColor(context, opacity: .8),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'CRTodi è il media center open source di Luke133: esegue gli '
                  'add-on video di Kodi con un’interfaccia moderna in stile '
                  'Nuvio / Stremio e trasforma la tua libreria in una TV '
                  'personale in stile CRT.',
                  style: muted,
                ),
                const SizedBox(height: 14),
                const _Feature(
                  text: 'Add-on video di Kodi con player moderno, filtri CRT e VHS',
                ),
                const _Feature(
                  text: 'YourTV e GuideTV: canali personali, pubblicità e guida EPG',
                ),
                const _Feature(
                  text: 'Trakt, TMDB, LiveTV e sincronizzazione della cronologia',
                ),
                const _Feature(
                  text: 'Android, Android TV / Google TV / Fire TV, Windows, '
                      'Linux, macOS e iOS',
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => _openCrtodi(context),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Apri CRTodi'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Apre l’app se è già installata sul dispositivo, altrimenti '
                  'la pagina delle release GitHub.',
                  style: TextStyle(
                    color: adaptiveTextColor(context, opacity: .62),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () =>
                          _openUrl(context, crtodiReleasesUrl),
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Release CRTodi'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openUrl(context, crtodiRepoUrl),
                      icon: const Icon(Icons.code),
                      label: const Text('Repository CRTodi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.live_tv_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'CRTodi e Kodi sono disponibili come piattaforme in ogni '
                    'scheda verificata su TMDB, insieme a Nuvio e Stremio.',
                    style: muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final String text;
  const _Feature({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: adaptiveTextColor(context, opacity: .82),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
