import 'package:url_launcher/url_launcher.dart';

const crtodiRepoUrl = 'https://github.com/Luke133yt/CRTodi';
const crtodiReleasesUrl = 'https://github.com/Luke133yt/CRTodi/releases';

/// Su web non possiamo rilevare un'app installata: apriamo le release GitHub.
Future<bool> openCrtodiOrReleases() async {
  try {
    return await launchUrl(
      Uri.parse(crtodiReleasesUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
