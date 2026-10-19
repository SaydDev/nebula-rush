# Marca — Nebula Rush

Terceiro jogo da família "Rush" da **Enter Teiment** (Spiral Rush, Serpent Rush). Mesma paleta "Neon Noite", mesma fonte **Sora** e os mesmos componentes de interface (fundo noturno com brilhos ciano/rosa, cartões translúcidos, botão primário em gradiente ciano, pílula de moedas, barra de abas).

| | |
|---|---|
| Nome | **Nebula Rush** — "NEBULA" em ciano, "RUSH" em rosa |
| Empresa | Enter Teiment ("Um jogo Enter Teiment") |
| Símbolo | Nave neon em degradê ciano → violeta → rosa saindo de um anel de nebulosa, com rastro do motor e estrelas |
| Fonte | Sora (ExtraBold nos títulos) |
| Slogan | "Pilote, desvie e derrote as frotas alienígenas." / "Fly, dodge and defeat the alien fleets." |

## Paleta

| Cor | Hex | Uso |
|---|---|---|
| Fundo Noite | `#070A14` | fundo do app, ícone, splash |
| Superfície | `#10162B` | cartões |
| Ciano Neon | `#38E1FF` | cor primária, botões, "NEBULA" |
| Rosa Neon | `#FF5CA8` | destaque, "RUSH", núcleos de energia, vidas |
| Violeta | `#B99BFF` | especial Nova, drones |
| Ouro | `#FFC857` | moedas, estrelas |
| Menta | `#3DFFB5` | sucesso |
| Texto | `#F3F5FF` | textos |

## Arquivos (gerados por `flutter test tool/generate_brand_test.dart`)

- `brand/nebula-rush-marca.png` — só o símbolo, fundo transparente (1024).
- `brand/nebula-rush-icone.png` — ícone completo (1024).
- `brand/nebula-rush-logo-horizontal.png` — símbolo + nome.
- `brand/paleta.png` — referência das cores.
- `assets/brand/` — fontes do ícone (completo, primeiro plano adaptativo, monocromático) e da splash.
- `store/play-store-icon-512.png` e `store/feature-graphic-1024x500.png`.

Depois de mudar o desenho: `dart run flutter_launcher_icons && dart run flutter_native_splash:create`.

A geometria do símbolo está em `Art.brandMark` (`lib/render/art.dart`): o app e o ícone usam o mesmo desenho.
