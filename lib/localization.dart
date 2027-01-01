import 'package:flutter/material.dart' as m;
import 'package:intl/intl.dart';

/// Formats an archived/watched timestamp using the active interface language.
String formatLocalizedDateTime(DateTime value) {
  final locale = AppStrings.language == 'en' ? 'en_US' : 'it_IT';
  return DateFormat('d MMM yyyy, HH:mm', locale).format(value.toLocal());
}

/// Lightweight UI translations. Metadata supplied by TMDB and user content
/// are deliberately left untouched.
class AppStrings {
  static String language = 'en';

  static final Map<String, String> _english = {
    'Aggiungi': 'Add',
    'Aggiungi titolo': 'Add title',
    'Segna come prestato': 'Mark as loaned',
    'Restituito': 'Returned',
    'Made With Love By': 'Made with love by',
    'Nuovo titolo': 'New title',
    'Archivio': 'Library',
    'Impostazioni': 'Settings',
    'Movie Night': 'Movie Night',
    'Movie Night!': 'Movie Night!',
    'Film': 'Movie',
    'Serie TV': 'TV series',
    'Annulla': 'Cancel',
    'Chiudi': 'Close',
    'Salva': 'Save',
    'Elimina': 'Delete',
    'Rimuovi': 'Remove',
    'Svuota': 'Clear',
    'Titolo': 'Title',
    'Titolo originale': 'Original title',
    'Anno': 'Year',
    'Anno sconosciuto': 'Unknown year',
    'Regia': 'Director',
    'Trama': 'Overview',
    'Locandina': 'Poster',
    'Supporto': 'Format',
    'Dettagli della tua copia': 'Your copy details',
    'Altro formato': 'Other format',
    'Scrivi un formato e premi +': 'Enter a format and press +',
    'Standard / regione': 'Standard / region',
    'Lingua del media': 'Media language',
    'Lingua dell’interfaccia': 'Interface language',
    'Prezzo pagato': 'Purchase price',
    'Codice a barre': 'Barcode',
    'Note': 'Notes',
    'Archiviato sul server': 'Archived on server',
    'Già visto': 'Watched',
    'Lost Media': 'Lost media',
    'Questo media è considerato perduto o irreperibile':
        'This title is considered lost or unavailable',
    'Hai già copiato questo media sul tuo archivio locale':
        'You have already copied this title to your local archive',
    'L’immagine viene letta dal percorso selezionato sul dispositivo.':
        'The image is loaded from the selected location on this device.',
    'Scegli immagine': 'Choose image',
    'Cerca su TMDB (film o serie TV)': 'Search TMDB (movies or TV series)',
    'Scansiona codice a barre': 'Scan barcode',
    'Inserisci a mano (senza TMDB)': 'Add manually (without TMDB)',
    'Cerca titolo, regista, attore, barcode…':
        'Search title, director, cast, barcode…',
    'Cerca titolo, regista, attore, formato…':
        'Search title, director, cast, format…',
    'Ordina': 'Sort',
    'Aggiunti di recente': 'Recently added',
    'Mio voto': 'My rating',
    'In prestito': 'On loan',
    'Non archiviati': 'Not archived',
    'La tua collezione è vuota.\nPremi + per aggiungere il primo titolo.':
        'Your collection is empty.\nPress + to add your first title.',
    'Nessun risultato con questi filtri.': 'No results match these filters.',
    'Inserisci un titolo': 'Enter a title',
    'Scansiona il codice a barre': 'Scan barcode',
    'OK': 'OK',
    'Impossibile usare fotocamera': 'Unable to use camera',
    'Segna questo titolo come perduto': 'Mark this title as lost',
    'Valuta la qualità della tua copia, a mezzi DVD.':
        'Rate the quality of your copy in half-DVD steps.',
    'Nessun risultato trovato': 'No results found',
    'Sostituisci': 'Replace',
    'Unisci': 'Merge',
    'Nessun titolo corrisponde alla ricerca.': 'No titles match your search.',
    'In casa. Nessun prestito attivo.': 'At home. No active loan.',
    'Crea un account gratuito su themoviedb.org → Impostazioni → API, '
            'poi incolla qui la "API Key" oppure il "Read Access Token".':
        'Create a free account at themoviedb.org → Settings → API, then paste '
            'your API key or Read Access Token here.',
    'Chiave TMDB': 'TMDB API key',
    'PAL, NTSC, Region 2…': 'PAL, NTSC, Region 2…',
    'Lingua dei dati TMDB': 'TMDB data language',
    'Lingua predefinita dei media': 'Default media language',
    'Precompilata nei nuovi titoli': 'Pre-filled for new titles',
    'Salva e verifica chiave': 'Save and verify key',
    'Tema scuro': 'Dark theme',
    'Tema scuro attivo (predefinito)': 'Dark theme is on (default)',
    'Tema chiaro attivo': 'Light theme is on',
    'Riduci risorse': 'Reduce resource use',
    'Disattiva le macchie animate e mantiene solo lo sfondo a gradiente.':
        'Turn off animated background effects and keep the gradient background.',
    'Aggiornamenti': 'Updates',
    'Controlla le release pubblicate su GitHub e installa la versione più recente disponibile per questo dispositivo.':
        'Check GitHub releases and install the latest version available for this device.',
    'Controlla aggiornamenti': 'Check for updates',
    'Backup e importazione': 'Backup and import',
    'Il backup JSON contiene tutto (titoli, recensioni, prestiti, formati). '
            'L\'import accetta backup JSON, CSV e XML (anche da Filmotech). '
            'Con il trasferimento Wi-Fi CSV puoi passare la tua libreria tra '
            'PC e cellulare sulla stessa rete usando il codice a 4 cifre.':
        'The JSON backup contains everything (titles, reviews, loans, formats). '
            'Import supports JSON, CSV and XML files, including Filmotech '
            'exports. With Wi-Fi CSV transfer you can move your library between '
            'PC and phone on the same network using the 4-digit code.',
    'Trasferimento CSV via Wi-Fi': 'CSV transfer over Wi-Fi',
    'Trasferimento Wi-Fi CSV': 'Wi-Fi CSV transfer',
    'Il tuo codice': 'Your code',
    'Rete non disponibile': 'Network unavailable',
    'Apri questa finestra su entrambi i dispositivi. Seleziona l’altro '
            'dispositivo, digita il codice mostrato su QUEL dispositivo e '
            'scegli se inviare o ricevere il CSV.':
        'Open this window on both devices. Pick the other device, type the '
            'code shown on THAT device and choose whether to send or receive '
            'the CSV.',
    'Dispositivi sulla stessa rete': 'Devices on this network',
    'Nessun altro dispositivo trovato.': 'No other device found yet.',
    'Cerca': 'Scan',
    'Aggiungi per indirizzo IP': 'Add by IP address',
    'Invia il mio CSV': 'Send my CSV',
    'Scarica il loro CSV': 'Get their CSV',
    'Indirizzo IP dell’altro dispositivo': 'Other device IP address',
    'Conferma': 'Confirm',
    'Il trasferimento Wi-Fi non è disponibile su questa piattaforma.':
        'Wi-Fi transfer is not available on this platform.',
    'Inserisci un indirizzo': 'Enter an address',
    'Quel dispositivo non usa Media Archive':
        'That device is not running Media Archive',
    'Codice errato': 'Wrong code',
    'Un altro dispositivo ha scaricato la tua libreria':
        'Another device downloaded your library',
    'Backup JSON': 'JSON backup',
    'Esporta CSV': 'Export CSV',
    'Importa file': 'Import file',
    'Formati dei media': 'Media formats',
    'Nuovo formato': 'New format',
    'Nuovo formato facoltativo': 'New format (optional)',
    'Importa così com’è': 'Import as-is',
    'es. DIVX': 'e.g. DIVX',
    'Titolo importato senza TMDB': 'Title imported without TMDB',
    'Questo titolo è già presente nella collezione.':
        'This title is already in your collection.',
    'Prestito e promemoria salvati': 'Loan and reminder saved',
    'es. CED, Video CD, UMD…': 'e.g. CED, Video CD, UMD…',
    'Ripristina formati predefiniti': 'Restore default formats',
    'Zona pericolosa': 'Danger zone',
    'Svuota archivio': 'Clear archive',
    'Collegare i titoli a TMDB?': 'Match titles with TMDB?',
    'Puoi cercare i corrispondenti su TMDB e importare i dati arricchiti, oppure importare direttamente i dati del file senza cercare corrispondenze.':
        'Search TMDB for matching titles and import enriched details, or import the file as-is without matching.',
    'Importa senza TMDB': 'Import without TMDB',
    'Cerca su TMDB': 'Search TMDB',
    'Configura prima la chiave TMDB oppure scegli l’import senza TMDB.':
        'Set up your TMDB key first, or choose to import without TMDB.',
    'Ricerca corrispondenze su TMDB…': 'Searching for TMDB matches…',
    'Non trovati su TMDB': 'Not found on TMDB',
    'Scarica CSV': 'Download CSV',
    'Cerca manualmente ciascun titolo e seleziona il risultato corretto.':
        'Search for each title manually and select the correct result.',
    'Sostituisci con un risultato TMDB': 'Replace with a TMDB result',
    'Sostituisci titolo da TMDB': 'Replace title from TMDB',
    'Titolo del film o della serie': 'Movie or series title',
    'Aggiorna da TMDB': 'Update from TMDB',
    'Titolo non trovato': 'Title not found',
    'Rimuovere dalla collezione?': 'Remove from collection?',
    'Trade — prestito': 'Loan',
    'Prestato a': 'Loaned to',
    'Promemoria prestiti': 'Loan reminders',
    'Dal': 'From',
    'Svuotare tutto l\'archivio?': 'Clear the entire archive?',
    'Da restituire entro (facoltativo)': 'Return by (optional)',
    'Nessuna scadenza': 'No due date',
    'La mia recensione': 'My review',
    'Salva recensione': 'Save review',
    'Nessuna immagine disponibile': 'No images available',
    'Foto precedente': 'Previous photo',
    'Foto successiva': 'Next photo',
    'Importa la collezione di un amico e scegli il film da vedere stasera. Il CSV sarà consultabile solo per questa sessione e non verrà aggiunto al tuo archivio.':
        'Import a friend’s collection and choose tonight’s movie. The CSV is available only for this session and will not be added to your archive.',
    'Importa collezione CSV': 'Import CSV collection',
    'Cambia CSV': 'Change CSV',
    'Collezione condivisa': 'Shared collection',
    'Rimuovi collezione temporanea': 'Remove temporary collection',
    'Biografia': 'Biography',
    'Filmografia': 'Filmography',
    'Nessuna opera trovata su TMDB.': 'No credits found on TMDB.',
    'Dati biografici e filmografia forniti da TMDB.':
        'Biography and filmography provided by TMDB.',
    'Riprova': 'Try again',
    'Digita il codice oppure usa un lettore USB: premi qui e scansiona.':
        'Type the code or use a USB scanner: focus here and scan.',
    'EAN / UPC': 'EAN / UPC',
    'Formato nell’app': 'App format',
    'Converti tipologia media': 'Convert media type',
    'Annulla import': 'Cancel import',
    'Applica a tutti': 'Apply to all',
    'Svuotare tutto l’archivio?': 'Clear the entire archive?',
    'Verranno eliminati tutti i titoli. Esporta prima un backup se non sei sicuro.':
        'All titles will be deleted. Export a backup first if you are unsure.',
    'Foto': 'Photos',
    'Errore': 'Error',
    'Modifica': 'Edit',
    'Scheda film': 'Title info',
    'Guarda e trailer': 'Watch & trailer',
    'Trailer': 'Trailer',
    'Apri il trailer su YouTube': 'Open the trailer on YouTube',
    'Nessun trailer trovato su TMDB.': 'No trailer found on TMDB.',
    'Guarda in streaming': 'Watch streaming',
    'Nascondi piattaforme': 'Hide platforms',
    'Aggiungi alla collezione': 'Add to collection',
    'Apri in collezione': 'Open in collection',
    'Aggiunto alla collezione': 'Added to collection',
    'Scheda informativa TMDB. Non corrisponde alla tua copia fisica.':
        'TMDB info page. This is not your physical copy.',
    'Nuvio / Stremio': 'Nuvio / Stremio',
    'Esporta il database e installa l’addon per vedere in Nuvio/Stremio '
            'se un film è nella tua collezione fisica (con icona del formato). '
            'Puoi anche avviare un server addon locale dalla app, oppure usare '
            'la cartella stremio_addon con drag-and-drop / link Google Drive.':
        'Export your database and install the addon so Nuvio/Stremio can show '
            'whether a title is in your physical collection (with format icon). '
            'You can also start a local addon server from the app, or use the '
            'stremio_addon folder with drag-and-drop / a Google Drive link.',
    'Upload to Nuvio': 'Upload to Nuvio',
    'Avvia server addon': 'Start addon server',
    'Ferma server addon': 'Stop addon server',
    'Copia manifest': 'Copy manifest',
    'Guida addon': 'Addon guide',
    'La collezione è vuota.': 'The collection is empty.',
    'Backup pronto per Nuvio. Caricalo su Drive o nell’addon, oppure avvia il server locale.':
        'Backup ready for Nuvio. Upload it to Drive or the addon, or start the local server.',
    'Manifest copiato. Su Nuvio: Addons → incolla l’URL.':
        'Manifest copied. In Nuvio: Addons → paste the URL.',
    'Server addon fermato': 'Addon server stopped',
    'Server addon attivo. Manifest copiato negli appunti.':
        'Addon server running. Manifest copied to the clipboard.',
    'Avvia prima il server addon.': 'Start the addon server first.',
    'URL manifest copiato': 'Manifest URL copied',
    'Botteghino': 'Box office',
    'Recensioni (TMDB)': 'Reviews (TMDB)',
    'Creato da': 'Created by',
    'Paese dello streaming': 'Streaming country',
    'Le disponibilità vengono ricontrollate ogni 10 avvii':
        'Availability is rechecked every 10 launches',
    'Streaming': 'Streaming',
    'Impossibile aprire CRTodi.': 'Could not open CRTodi.',
    'L’alternativa a Kodi con l’anima CRT':
        'The Kodi alternative with a CRT soul',
    'CRTodi è il media center open source di Luke133: esegue gli '
            'add-on video di Kodi con un’interfaccia moderna in stile '
            'Nuvio / Stremio e trasforma la tua libreria in una TV '
            'personale in stile CRT.':
        'CRTodi is Luke133\'s open-source media centre: it runs Kodi video '
            'add-ons with a modern Nuvio / Stremio style interface and turns '
            'your library into a personal CRT-style TV.',
    'Add-on video di Kodi con player moderno, filtri CRT e VHS':
        'Kodi video add-ons with a modern player and CRT / VHS filters',
    'YourTV e GuideTV: canali personali, pubblicità e guida EPG':
        'YourTV and GuideTV: personal channels, adverts and EPG guide',
    'Trakt, TMDB, LiveTV e sincronizzazione della cronologia':
        'Trakt, TMDB, LiveTV and history sync between devices',
    'Android, Android TV / Google TV / Fire TV, Windows, '
            'Linux, macOS e iOS':
        'Android, Android TV / Google TV / Fire TV, Windows, '
            'Linux, macOS and iOS',
    'Apri CRTodi': 'Open CRTodi',
    'Apre l’app se è già installata sul dispositivo, altrimenti '
            'la pagina delle release GitHub.':
        'Opens the app if it is already installed, otherwise '
            'the GitHub releases page.',
    'Release CRTodi': 'CRTodi releases',
    'Repository CRTodi': 'CRTodi repository',
    'CRTodi e Kodi sono disponibili come piattaforme in ogni '
            'scheda verificata su TMDB, insieme a Nuvio e Stremio.':
        'CRTodi and Kodi are available as platforms on every '
            'TMDB-verified title, alongside Nuvio and Stremio.',
    'Filtri': 'Filters',
    'Scegli quali filtri mostrare nella barra di ricerca dell’archivio. '
            'I nuovi formati aggiunti compaiono qui automaticamente.':
        'Choose which filters to show in the library search bar. '
            'Newly added formats appear here automatically.',
    'Formati': 'Formats',
    'Mostra tutti i filtri': 'Show all filters',
  };

  static String translate(String value) {
    if (language != 'en') return value;
    final direct = _english[value];
    if (direct != null) return direct;
    final count = RegExp(r'^(\d+) titoli in collezione$').firstMatch(value);
    if (count != null) return '${count.group(1)} titles in collection';
    final importCount = RegExp(r'^Importare (\d+) titoli\?$').firstMatch(value);
    if (importCount != null) return 'Import ${importCount.group(1)} titles?';
    final director = RegExp(r'^Regia: (.*)$').firstMatch(value);
    if (director != null) return 'Director: ${director.group(1)}';
    final notes = RegExp(r'^Note: (.*)$').firstMatch(value);
    if (notes != null) return 'Notes: ${notes.group(1)}';
    final loanReminder =
        RegExp(r'^Prestato a (.*) · Rientro il (.*)$').firstMatch(value);
    if (loanReminder != null) {
      return 'Loaned to ${loanReminder.group(1)} · Due on ${loanReminder.group(2)}';
    }
    final borrower = RegExp(r'^Prestato a (.*)$').firstMatch(value);
    if (borrower != null) return 'Loaned to ${borrower.group(1)}';
    final moreReminders =
        RegExp(r'^\+ (\d+) altri in scadenza$').firstMatch(value);
    if (moreReminders != null) {
      return '+ ${moreReminders.group(1)} more due soon';
    }
    final since = RegExp(r'^Dal (.*)$').firstMatch(value);
    if (since != null) return 'Since ${since.group(1)}';
    final archivedOn = RegExp(r'^Archiviato il (.*)$').firstMatch(value);
    if (archivedOn != null) return 'Archived on ${archivedOn.group(1)}';
    final watchedOn = RegExp(r'^Visto il (.*)$').firstMatch(value);
    if (watchedOn != null) return 'Watched on ${watchedOn.group(1)}';
    final codeShownOn = RegExp(r'^Codice mostrato su (.*)$').firstMatch(value);
    if (codeShownOn != null) return 'Code shown on ${codeShownOn.group(1)}';
    final csvSent = RegExp(r'^CSV inviato: (\d+) titoli$').firstMatch(value);
    if (csvSent != null) return 'CSV sent: ${csvSent.group(1)} titles';
    final csvDownloaded =
        RegExp(r'^CSV scaricato: (\d+) titoli$').firstMatch(value);
    if (csvDownloaded != null) {
      return 'CSV downloaded: ${csvDownloaded.group(1)} titles';
    }
    final transferError = RegExp(r'^Errore (\d+)$').firstMatch(value);
    if (transferError != null) return 'Error ${transferError.group(1)}';
    final unreachable =
        RegExp(r'^Impossibile raggiungere (.*)$').firstMatch(value);
    if (unreachable != null) {
      return 'Could not reach ${unreachable.group(1)}';
    }
    final noDevice = RegExp(
            r'^Nessun dispositivo Media Archive trovato a (.*)\. Apri il trasferimento Wi-Fi sull’altro dispositivo\.$')
        .firstMatch(value);
    if (noDevice != null) {
      return 'No Media Archive device found at ${noDevice.group(1)}. '
          'Open Wi-Fi transfer on the other device.';
    }
    final portError = RegExp(r'^Impossibile aprire la porta (\d+): (.*)$')
        .firstMatch(value);
    if (portError != null) {
      return 'Could not open port ${portError.group(1)}: ${portError.group(2)}';
    }
    final csvReceived = RegExp(r'^CSV ricevuto da (.*)$').firstMatch(value);
    if (csvReceived != null) {
      return 'CSV received from ${csvReceived.group(1)}';
    }
    final returnBy = RegExp(r'^Da restituire entro il (.*)$').firstMatch(value);
    if (returnBy != null) return 'Return by ${returnBy.group(1)}';
    final confirmDelete = RegExp(r'^"(.*)" verrà eliminato dal tuo archivio\.$')
        .firstMatch(value);
    if (confirmDelete != null) {
      return '“${confirmDelete.group(1)}” will be removed from your archive.';
    }
    final budget = RegExp(r'^Budget: (.*)$').firstMatch(value);
    if (budget != null) return 'Budget: ${budget.group(1)}';
    final revenue = RegExp(r'^Incasso mondiale: (.*)$').firstMatch(value);
    if (revenue != null) return 'Worldwide gross: ${revenue.group(1)}';
    final profit = RegExp(r'^Utile lordo: (.*)$').firstMatch(value);
    if (profit != null) return 'Gross profit: ${profit.group(1)}';
    final addedOn = RegExp(r'^Aggiunto il (.*)$').firstMatch(value);
    if (addedOn != null) return 'Added on ${addedOn.group(1)}';
    final born = RegExp(r'^Nato/a il (.*)$').firstMatch(value);
    if (born != null) return 'Born ${born.group(1)}';
    final died = RegExp(r'^Deceduto/a il (.*)$').firstMatch(value);
    if (died != null) return 'Died ${died.group(1)}';
    final tmdbVote = RegExp(r'^([\d.]+) TMDB$').firstMatch(value);
    if (tmdbVote != null) return '${tmdbVote.group(1)} TMDB';
    final emptySearch =
        RegExp(r'^Nessun risultato per “(.*)”\.$').firstMatch(value);
    if (emptySearch != null) return 'No results for “${emptySearch.group(1)}”.';
    final importError =
        RegExp(r'^Import non riuscito: (.*)$').firstMatch(value);
    if (importError != null) return 'Import failed: ${importError.group(1)}';
    final newFormat =
        RegExp(r'^(.*) \(nuovo formato dal file\)$').firstMatch(value);
    if (newFormat != null) {
      return '${newFormat.group(1)} (new format from file)';
    }
    final movieNightCount =
        RegExp(r'^(\d+) di (\d+) titoli$').firstMatch(value);
    if (movieNightCount != null) {
      return '${movieNightCount.group(1)} of ${movieNightCount.group(2)} titles';
    }
    final castCount =
        RegExp(r'^(\d+) film · (\d+) serie TV$').firstMatch(value);
    if (castCount != null) {
      return '${castCount.group(1)} films · ${castCount.group(2)} TV shows';
    }
    final shown = RegExp(r'^• (\d+) mostrati$').firstMatch(value);
    if (shown != null) return '• ${shown.group(1)} shown';
    final unmatched =
        RegExp(r'^Non trovati su TMDB \((\d+)\)$').firstMatch(value);
    if (unmatched != null) return 'Not found on TMDB (${unmatched.group(1)})';
    final search = RegExp(r'^Cerca “(.+)” su TMDB$').firstMatch(value);
    if (search != null) return 'Search TMDB for “${search.group(1)}”';
    return value;
  }
}

/// Translates interface copy while leaving film titles and user content intact.
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
    this.localize = true,
  });

  final String data;
  final m.TextStyle? style;
  final m.StrutStyle? strutStyle;
  final m.TextAlign? textAlign;
  final m.TextDirection? textDirection;
  final m.Locale? locale;
  final bool? softWrap;
  final m.TextOverflow? overflow;
  final m.TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final m.TextWidthBasis? textWidthBasis;
  final m.TextHeightBehavior? textHeightBehavior;
  final m.Color? selectionColor;
  final bool localize;

  @override
  m.Widget build(m.BuildContext context) => m.Text(
        localize ? AppStrings.translate(data) : data,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor,
      );
}
