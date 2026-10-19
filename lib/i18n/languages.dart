import 'de.dart';
import 'en.dart';
import 'es.dart';
import 'fr.dart';
import 'hi.dart';
import 'id.dart' as ind;
import 'ja.dart';
import 'pt.dart';
import 'ru.dart';
import 'strings.dart';
import 'zh.dart';

/// Idiomas suportados (os mesmos 10 dos outros jogos da Enter Teiment). Para adicionar um:
/// crie `lib/i18n/<código>.dart` com um `Strings(...)` completo e registre aqui.
class LanguageInfo {
  const LanguageInfo(this.code, this.nativeName, this.englishName);
  final String code;

  /// Nome no próprio idioma (o que o jogador reconhece).
  final String nativeName;

  /// Nome em inglês (apoio para quem procura pela lista).
  final String englishName;
}

const languages = <LanguageInfo>[
  LanguageInfo('pt', 'Português', 'Portuguese'),
  LanguageInfo('en', 'English', 'English'),
  LanguageInfo('es', 'Español', 'Spanish'),
  LanguageInfo('fr', 'Français', 'French'),
  LanguageInfo('de', 'Deutsch', 'German'),
  LanguageInfo('ru', 'Русский', 'Russian'),
  LanguageInfo('zh', '中文（简体）', 'Chinese (Simplified)'),
  LanguageInfo('ja', '日本語', 'Japanese'),
  LanguageInfo('hi', 'हिन्दी', 'Hindi'),
  LanguageInfo('id', 'Bahasa Indonesia', 'Indonesian'),
];

const fallbackLanguage = 'en';

final Map<String, Strings> dictionaries = {
  'pt': pt,
  'en': en,
  'es': es,
  'fr': fr,
  'de': de,
  'ru': ru,
  'zh': zh,
  'ja': ja,
  'hi': hi,
  'id': ind.id,
};

Strings stringsFor(String? code) => dictionaries[code] ?? dictionaries[fallbackLanguage]!;

bool isLanguageCode(String? code) => code != null && dictionaries.containsKey(code);

/// Escolhe o idioma a partir das preferências do aparelho (em ordem).
/// Ex.: ['pt-BR'] → 'pt'; ['zh-Hant-TW'] → 'zh'; ['sv-SE'] → 'en'.
String matchLanguage(Iterable<String> deviceTags) {
  for (final tag in deviceTags) {
    final base = tag.toLowerCase().split(RegExp('[-_]')).first;
    if (isLanguageCode(base)) return base;
  }
  return fallbackLanguage;
}
