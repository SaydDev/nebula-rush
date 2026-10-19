import 'package:url_launcher/url_launcher.dart';

/// Empresa e endereços públicos (o site fica em site/ e é publicado na Vercel).
const company = 'Enter Teiment';
const appVersion = '1.0.0';
const siteUrl = 'https://nebula-rush.vercel.app';
const supportEmail = 'onltrabalho@gmail.com';

abstract final class Links {
  static String privacy(String lang) => '$siteUrl/privacidade.html${lang == 'pt' ? '' : '?lang=en'}';
  static String terms(String lang) => '$siteUrl/termos.html${lang == 'pt' ? '' : '?lang=en'}';
  static String data(String lang) => '$siteUrl/dados.html${lang == 'pt' ? '' : '?lang=en'}';

  static Future<void> open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static Future<void> email() => open('mailto:$supportEmail?subject=Nebula%20Rush%20$appVersion');
}
