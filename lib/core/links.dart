import 'package:url_launcher/url_launcher.dart';

class AppLinks {
  /// Coin logo on k1pool; SOLO pools use the same logo.
  static String coinImageUrl(String poolId) =>
      'https://ru.k1pool.com/assets/media/logos/coin-${poolId.replaceAll('solo', '')}.png';

  static showLegalDocument() async {
    const ref =
        'https://firebasestorage.googleapis.com/v0/b/k1pool-8b3d2.appspot.com/o/docs%2Fprivacy.pdf?alt=media';

    if (await canLaunchUrl(Uri.parse(ref))) {
      await launchUrl(Uri.parse(ref), mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $ref';
    }
  }

  static registerAnAccount() async {
    const ref = 'https://ru.k1pool.com/invite/f8e808f7b5';
    if (await canLaunchUrl(Uri.parse(ref))) {
      await launchUrl(Uri.parse(ref), mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $ref';
    }
  }

  static openTelegram(String languageCode) async {
    final url = Uri.parse(languageCode == 'ru'
        ? 'https://t.me/k1pool_ru'
        : 'https://t.me/k1pool');
    if (!await launchUrl(url)) {
      throw 'Could not launch $url';
    }
  }

  /// Developer's Instagram handle (without @).
  static const instagramHandle = 'dorofeev.music';

  /// Instagram profile: the universal link opens the Instagram
  /// app if installed, otherwise the browser.
  static final instagramUrl =
      Uri.parse('https://www.instagram.com/$instagramHandle/');

  static Future<void> openInstagram() async {
    final url = instagramUrl;
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw 'Could not launch $url';
    }
  }
}
