import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_rush/game/ad_policy.dart';
import 'package:nebula_rush/game/economy.dart';
import 'package:nebula_rush/game/levels.dart';
import 'package:nebula_rush/game/profile.dart';
import 'package:nebula_rush/game/ships.dart';

void main() {
  group('perfil', () {
    test('JSON vai e volta sem perder nada', () {
      final p = const Profile(language: 'pt', welcomeDone: true, coins: 1234, unlocked: 7)
          .copyWith(stars: {1: 3, 2: 2}, owned: {'falcon', 'blade'}, equipped: 'blade', shipLevels: {'blade': 4});
      final back = Profile.fromJson(jsonDecode(jsonEncode(p.toJson())));
      expect(back.coins, 1234);
      expect(back.unlocked, 7);
      expect(back.stars, {1: 3, 2: 2});
      expect(back.owned, {'falcon', 'blade'});
      expect(back.equipped, 'blade');
      expect(back.levelOf('blade'), 4);
      expect(back.language, 'pt');
    });

    test('dados estranhos não travam o jogo', () {
      final p = Profile.fromJson({
        'coins': -50,
        'unlocked': 999,
        'stars': {'1': 9, 'x': 2, '70': 3},
        'owned': ['nave-falsa', 3],
        'equipped': 'nave-falsa',
        'settings': 'lixo',
      });
      expect(p.coins, 0);
      expect(p.unlocked, levelCount);
      expect(p.stars, {1: 3});
      expect(p.owned, {'falcon'});
      expect(p.equipped, 'falcon');
      expect(Profile.fromJson(null).coins, 0);
    });

    test('vencer libera a próxima fase e paga; repetir paga menos', () {
      final (p1, first) = const Profile().winLevel(level: 1, stars: 2, collected: 10, kills: 20, seconds: 60);
      expect(p1.unlocked, 2);
      expect(p1.stars[1], 2);
      expect(p1.coins, first + 10);
      final (p2, again) = p1.winLevel(level: 1, stars: 3, collected: 0, kills: 20, seconds: 60);
      expect(again, lessThan(first * 1.5));
      expect(p2.stars[1], 3);
      final (p3, _) = p2.winLevel(level: 1, stars: 1, collected: 0, kills: 1, seconds: 1);
      expect(p3.stars[1], 3, reason: 'fica a melhor nota');
    });

    test('comprar e melhorar naves', () {
      final blade = shipById('blade');
      var p = const Profile(coins: 100);
      expect(p.buy(blade), isNull);
      p = p.copyWith(coins: blade.price + 500);
      p = p.buy(blade)!;
      expect(p.owned.contains('blade'), isTrue);
      expect(p.equipped, 'blade');
      expect(p.coins, 500);
      final cost = upgradeCost(blade, 1)!;
      p = p.upgrade(blade)!;
      expect(p.levelOf('blade'), 2);
      expect(p.coins, 500 - cost);
      expect(p.buy(blade), isNull, reason: 'já é sua');
    });

    test('presente diário: sequência cresce e zera se pular um dia', () {
      var p = const Profile();
      final (a, v1) = p.openGift('2026-10-01')!;
      expect(v1, dailyGiftValues[0]);
      expect(a.openGift('2026-10-01'), isNull, reason: 'um por dia');
      final (b, v2) = a.openGift('2026-10-02')!;
      expect(v2, dailyGiftValues[1]);
      final (c, v3) = b.openGift('2026-10-05')!;
      expect(v3, dailyGiftValues[0]);
      expect(c.giftStreak, 1);
      final (_, doubled) = c.openGift('2026-10-06', doubled: true)!;
      expect(doubled, dailyGiftValues[1] * 2);
      p = c;
      expect(p.coins, v1 + v2 + v3);
    });

    test('moedas grátis têm limite diário', () {
      var p = const Profile();
      for (var i = 0; i < freeCoinsPerDay; i++) {
        p = p.claimFreeCoins('2026-10-01')!;
      }
      expect(p.claimFreeCoins('2026-10-01'), isNull);
      expect(p.coins, freeCoinsPerDay * freeCoinsAmount);
      expect(p.freeCoinsLeft('2026-10-02'), freeCoinsPerDay);
    });

    test('apagar progresso mantém idioma e ajustes', () {
      final p = const Profile(language: 'es', welcomeDone: true, coins: 900, settings: Settings(sound: false));
      final r = p.reset();
      expect(r.coins, 0);
      expect(r.language, 'es');
      expect(r.welcomeDone, isTrue);
      expect(r.settings.sound, isFalse);
    });

    test('Infinito guarda o recorde', () {
      final p = const Profile(bestEndless: 5000).endRun(collected: 3, kills: 1, seconds: 10, endlessScore: 8000);
      expect(p.bestEndless, 8000);
      expect(p.coins, 3 + endlessReward(8000));
      expect(p.endRun(collected: 0, kills: 0, seconds: 1, endlessScore: 10).bestEndless, 8000);
    });
  });

  group('anúncios', () {
    test('continuar: só 1× e só depois de um tempo de jogo', () {
      expect(canOfferRevive(seconds: 5, revivesUsed: 0), isFalse);
      expect(canOfferRevive(seconds: 40, revivesUsed: 0), isTrue);
      expect(canOfferRevive(seconds: 40, revivesUsed: 1), isFalse);
    });

    test('intersticial respeita carência, frequência e tempo', () {
      bool show(int session, int since, double secs, {bool rewarded = false}) => shouldShowInterstitial(
          runsThisSession: session, runsSinceLast: since, secondsSinceLast: secs, watchedRewarded: rewarded);
      expect(show(2, 2, double.infinity), isFalse, reason: 'carência');
      expect(show(3, 3, double.infinity), isTrue);
      expect(show(5, 2, 500), isFalse, reason: 'poucas partidas');
      expect(show(9, 3, 60), isFalse, reason: 'pouco tempo');
      expect(show(9, 3, 500, rewarded: true), isFalse, reason: 'acabou de ver um vídeo');
    });
  });

  test('daysBetween', () {
    expect(daysBetween('2026-12-31', '2027-01-01'), 1);
    expect(daysBetween('2026-10-10', '2026-10-10'), 0);
  });
}
