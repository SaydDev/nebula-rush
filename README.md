# Nebula Rush

Jogo de naves (shoot 'em up vertical, no estilo "Galaxy Attack") da **Enter Teiment**, feito em **Flutter/Dart** para **Android e iOS**, com ferramentas e site em **TypeScript**. Mesma identidade dos irmãos Spiral Rush e Serpent Rush: paleta Neon Noite, fonte Sora, "UM JOGO ENTER TEIMENT".

- **Campanha**: 60 fases em 6 setores; chefe a cada 5 fases (4 chefes com padrões de tiro que mudam conforme perdem vida); até 3 estrelas por fase.
- **Infinito**: ondas sem fim, com chefe a cada 6 ondas e recorde.
- **6 naves** com armas diferentes (metralhadora, laser perfurante, leque, mísseis teleguiados, plasma, onda), compradas e melhoradas (12 níveis) com moedas no **Hangar**.
- Itens na partida: núcleo de energia (potência 1–8), escudo, drones de apoio, moedas; especial **Nova** que limpa a tela.
- Presente diário com sequência de 7 dias, moedas grátis por vídeo, 10 idiomas, 100% offline.
- Monetização só com anúncios (AdMob + consentimento UMP): vídeo premiado para continuar/dobrar moedas/presente em dobro/moedas grátis e intersticial com limite de frequência.

## Rodar

Requisitos: Flutter 3.47+ (instalado em `C:\Users\saydk\flutter`), Android SDK; para iOS, um Mac com Xcode.

```bash
flutter pub get
flutter run                       # celular/emulador conectado
flutter run -d chrome             # na web (anúncios simulados)
flutter run -d chrome --dart-define=NEBULA_DEMO=true   # perfil de demonstração (meio da campanha)
```

Na build de demonstração **web**, `?boss=1` pula direto para o chefe e `?god=1` deixa a nave invencível (para capturas de tela). Nada disso existe na build normal.

## Verificar

```bash
flutter analyze                   # sem avisos
flutter test --exclude-tags report   # 42 testes: fases, simulação de partidas, economia, perfil, anúncios, 10 idiomas
flutter test test/balance_report_test.dart   # relatório de tempo por fase (balanceamento)
npm install && npm run check      # TypeScript (ferramentas e site)
```

## Estrutura

| Pasta | O que tem |
|---|---|
| `lib/game/` | Regras puras, sem Flutter (testáveis): `world.dart` (simulação), `levels.dart` (60 fases geradas de forma determinística), `weapons.dart`, `ships.dart`, `enemies.dart`, `paths.dart` (trajetórias Catmull-Rom), `economy.dart`, `profile.dart`, `ad_policy.dart` |
| `lib/render/` | `art.dart` (todos os desenhos vetoriais neon — naves, alienígenas, chefes, marca), `sprites.dart` (atlas gerado na hora), `game_painter.dart` (desenho da partida com `drawAtlas`) |
| `lib/screens/` | Idioma, boas-vindas, abas (Jogar, Hangar, Ajustes), mapa da campanha, partida |
| `lib/i18n/` | 10 idiomas; `strings.dart` tem todos os campos obrigatórios (faltou texto = não compila) |
| `lib/services/` | Perfil salvo (SharedPreferences), anúncios (AdMob/simulado), sons, links |
| `tools/sfx.ts` | Sintetizador em TypeScript que gera os 13 efeitos sonoros (`npm run sfx`) |
| `tool/generate_brand_test.dart` | Gera ícone, splash, marca e artes da loja a partir do mesmo desenho do app |
| `site/` | Site de políticas em TypeScript (privacidade, termos, seus dados, app-ads.txt) |
| `docs/` | Publicação, monetização, marca |
| `store/` | Ícone 512, feature graphic 1024×500 e ficha da Play Store |

## Identificação

| | |
|---|---|
| Nome | Nebula Rush |
| Empresa | Enter Teiment |
| Android `applicationId` / iOS bundle | `com.nebularush.game` |
| Versão | `pubspec.yaml` → `version: 1.0.0+1` |
| Site | https://nebula-rush.vercel.app (ainda não publicado) |
