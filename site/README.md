# Site do Nebula Rush (políticas, suporte e app-ads.txt)

Páginas estáticas em português e inglês (botão de idioma; `?lang=en` abre direto em inglês), exigidas pelas lojas. O código está em **TypeScript** (`src/`) e é compilado para `js/`.

| Arquivo | Para quê | Onde informar |
|---|---|---|
| `privacidade.html` | Política de Privacidade (LGPD/GDPR/COPPA) | Play Console → Conteúdo do app → Política de privacidade; App Store Connect → Privacy Policy URL; link dentro do jogo |
| `termos.html` | Termos de Uso (moedas virtuais, anúncios, conduta, cláusulas da Apple) | link dentro do jogo; App Store Connect → EULA (opcional) |
| `dados.html` | Que dados existem, como apagar o progresso e redefinir o ID de publicidade | Play Console → Segurança dos dados; link dentro do jogo (Ajustes → Seus dados) |
| `index.html` | Página do jogo com suporte | Play Console → site; App Store Connect → Support URL |
| `app-ads.txt` | Autoriza o AdMob a vender anúncios do app | precisa ficar na **raiz** do domínio informado como site do desenvolvedor |

## Antes de publicar

1. **`src/config.ts`**: confira o `email` e, se quiser, `document` (CNPJ). Depois: `npm run site:build` (na raiz do projeto).
2. **`app-ads.txt`**: troque `pub-0000000000000000` pelo seu ID de editor do AdMob (o mesmo do Spiral Rush/Serpent Rush se usar a mesma conta).
3. Mudou algo no app que envolva dados (novo SDK, login, analytics, compras)? Atualize o texto **antes** de enviar a versão e troque `updated` em `src/config.ts`.

## Publicar

```bash
npm run site:build
npx vercel deploy --prod --cwd site   # sugestão: projeto Vercel "nebula-rush" → https://nebula-rush.vercel.app
```

O jogo abre os links de `https://nebula-rush.vercel.app` (constante `siteUrl` em `lib/services/links.dart`). Se o endereço final for outro, troque lá.

Para ver localmente: `npm run site:serve` (porta 4325).
