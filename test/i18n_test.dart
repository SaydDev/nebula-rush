import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_rush/game/enemies.dart';
import 'package:nebula_rush/game/levels.dart';
import 'package:nebula_rush/game/ships.dart';
import 'package:nebula_rush/game/weapons.dart';
import 'package:nebula_rush/i18n/languages.dart';

void main() {
  test('os 10 idiomas estão registrados', () {
    expect(languages.length, 10);
    for (final l in languages) {
      expect(dictionaries[l.code], isNotNull, reason: l.code);
    }
  });

  // Os campos simples são garantidos pelo compilador (todos obrigatórios); aqui conferimos
  // as listas e os mapas, que o compilador não enxerga por dentro.
  for (final entry in dictionaries.entries) {
    test('dicionário ${entry.key} completo', () {
      final t = entry.value;
      expect(t.sectorNames.length, sectorCount);
      expect(t.shipNames.keys.toSet(), ships.map((s) => s.id).toSet());
      expect(t.shipDescriptions.keys.toSet(), ships.map((s) => s.id).toSet());
      expect(t.weaponNames.keys.toSet(), WeaponKind.values.map((w) => w.name).toSet());
      expect(t.bossNames.keys.toSet(), BossKind.values.map((b) => b.name).toSet());
      expect(t.legal, contains('{terms}'));
      expect(t.legal, contains('{privacy}'));
      expect(t.wave(2, 5), contains('2'));
      expect(t.giftOpened(100), contains('100'));
      expect(t.duration(3700), isNotEmpty);
      for (final text in [t.play, t.victory, t.gameOver, t.nova, t.continueAd]) {
        expect(text.trim(), isNotEmpty);
      }
    });
  }

  test('números com separador de milhar', () {
    expect(stringsFor('pt').number(1234567), '1.234.567');
    expect(stringsFor('en').number(1234567), '1,234,567');
    expect(stringsFor('en').number(999), '999');
  });

  test('idioma do aparelho', () {
    expect(matchLanguage(['pt-BR']), 'pt');
    expect(matchLanguage(['zh-Hant-TW']), 'zh');
    expect(matchLanguage(['sv-SE', 'de-DE']), 'de');
    expect(matchLanguage(['sv-SE']), 'en');
    expect(stringsFor('xx'), same(stringsFor('en')));
  });
}
