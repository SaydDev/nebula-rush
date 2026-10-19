# Monetização — Nebula Rush

Única fonte de receita: **anúncios do Google AdMob**. Não há compras com dinheiro (as moedas são só do jogo).

## Onde aparecem

| Formato | Quando | Regra (código em `lib/game/ad_policy.dart`) |
|---|---|---|
| Premiado (opcional) | Ao perder todas as vidas: **Continuar com vídeo** (volta com 2 vidas + escudo) | 1× por partida e só depois de 20 s de jogo; continuar limita a fase a 1 estrela |
| Premiado (opcional) | Resultado: **Dobrar moedas** | 1× por partida |
| Premiado (opcional) | **Presente diário em dobro** | 1× por dia |
| Premiado (opcional) | Hangar: **Moedas grátis** (+100) | até 5 por dia |
| Intersticial | Ao sair da tela de resultado (próxima fase / tentar de novo / menu) | só depois de 2 partidas na sessão, a cada 3 partidas e no mínimo 150 s entre um e outro; nunca logo depois de um vídeo premiado |

Nunca há anúncio no meio da partida, e o jogo continua funcionando sem internet (os vídeos só ficam indisponíveis).

## Configurar no AdMob

1. Em https://admob.google.com → **Apps → Adicionar app**: "Nebula Rush" Android (`com.nebularush.game`) e iOS.
2. Em cada app, crie 2 blocos: **Premiado** e **Intersticial**.
3. **Privacidade e mensagens**: crie a mensagem GDPR (Europa/Reino Unido), a de estados dos EUA e, no iOS, a mensagem explicativa do ATT. O app usa o UMP e mostra o formulário sozinho.
4. Classificação máxima de anúncios já está em **PG** no código (`MaxAdContentRating.pg`).

## IDs no app

| Onde | Como passar |
|---|---|
| App ID Android | `-PadmobAppIdAndroid=ca-app-pub-...~...` no `flutter build appbundle` |
| App ID iOS | `GADApplicationIdentifier` em `ios/Runner/Info.plist` |
| Blocos (Android) | `--dart-define=ADMOB_REWARDED_ANDROID=...` e `--dart-define=ADMOB_INTERSTITIAL_ANDROID=...` |
| Blocos (iOS) | `--dart-define=ADMOB_REWARDED_IOS=...` e `--dart-define=ADMOB_INTERSTITIAL_IOS=...` |

Sem esses valores, o jogo usa os **IDs de teste oficiais do Google** (`ca-app-pub-3940256099942544/...`), que mostram anúncios de exemplo sem gerar receita — seguro para desenvolver.

Na web (e em plataformas sem AdMob), os vídeos são **simulados**: terminam sozinhos depois de um instante e a tela avisa "Versão de teste: o vídeo é simulado".

## Economia (para ajustar o equilíbrio)

Tudo em `lib/game/economy.dart` e `lib/game/ships.dart`:

- Prêmio da fase: `50 + 8 × fase` (+100 em fase de chefe), ×1,25 por estrela extra; repetir uma fase paga 40%.
- Moedas que caem dos inimigos: ~28% de chance por abate; elites e chefes soltam várias.
- Naves: 0 / 1.800 / 3.600 / 6.200 / 9.500 / 14.000 moedas. Melhorias: 12 níveis, +15% de dano por nível, custo cresce 38% por nível.
- Presente diário: 100 → 600 moedas em 7 dias seguidos.

O relatório `flutter test test/balance_report_test.dart` mostra quanto tempo cada fase leva e quantas moedas rende.
