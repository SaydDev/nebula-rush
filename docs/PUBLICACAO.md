# Publicação — Nebula Rush

Passo a passo para colocar o jogo na **Google Play** e na **App Store**. Itens marcados com ⚠️ dependem de você (contas, chaves, IDs).

## 0. Antes de tudo

1. ⚠️ **AdMob**: crie os apps "Nebula Rush" (Android e iOS) e os blocos de anúncio — veja [MONETIZACAO.md](MONETIZACAO.md).
2. ⚠️ **Site**: publique `site/` (veja `site/README.md`) e troque o `pub-` do `app-ads.txt`.
3. Suba a versão em `pubspec.yaml` a cada envio: `version: 1.0.0+1` → `1.0.1+2` (o número depois do `+` precisa sempre aumentar).

## 1. Android (Google Play)

### Chave de assinatura (uma vez só)

```bash
keytool -genkey -v -keystore C:\Users\saydk\Downloads\nebula-rush\credentials\nebula-rush-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Crie `android/key.properties` (fica fora do git):

```properties
storePassword=SUA_SENHA
keyPassword=SUA_SENHA
keyAlias=upload
storeFile=C:/Users/saydk/Downloads/nebula-rush/credentials/nebula-rush-upload.jks
```

⚠️ Guarde o `.jks` e as senhas num lugar seguro (sem eles não dá para atualizar o app). Na Play Console, use a **Assinatura de apps do Google Play** (o Google guarda a chave final; a sua é só de upload).

### Gerar o pacote

```bash
flutter build appbundle --release ^
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/YYYY ^
  --dart-define=ADMOB_INTERSTITIAL_ANDROID=ca-app-pub-XXXX/ZZZZ ^
  -PadmobAppIdAndroid=ca-app-pub-XXXX~AAAA
```

(No PowerShell troque `^` por `` ` ``.) O arquivo sai em `build/app/outputs/bundle/release/app-release.aab`.

> Sem os `--dart-define`, o app usa os **IDs de teste do Google** — perfeito para testar, mas não gera receita. Nunca clique nos seus próprios anúncios reais.

### Notas do build Android (testado neste PC em 19/10/2026)

- `flutter build apk --release` gera um APK universal de ~53 MB (testado no emulador API 36: abre, idioma, boas-vindas, partida). O `.aab` da loja é dividido por arquitetura e baixa bem menos.
- Use o **JDK 17** (`flutter config --jdk-dir C:\Users\saydk\.gradle\jdks\eclipse_adoptium-17-amd64-windows.2`); o JBR 25 do Android Studio não é recomendado.
- `ndkVersion` está fixo em `27.1.12297006` (o instalado aqui). O Gradle sugere o 28.2 — se instalar pelo Android Studio (SDK Manager → NDK), pode trocar.
- `android/app/proguard-rules.pro` é **obrigatório**: sem ele o R8 remove o banco do WorkManager usado pelo SDK do AdMob e o app fecha ao abrir na build de release.

### Play Console

1. Criar app → nome "Nebula Rush", jogo, gratuito.
2. **Conteúdo do app**: Política de privacidade = `https://nebula-rush.vercel.app/privacidade.html`; Anúncios = **Sim**; Público-alvo = **13+** (não marque crianças); Classificação (questionário IARC: violência fantasiosa leve contra alienígenas/robôs); **Segurança dos dados** = veja a tabela abaixo; ID de publicidade = **Sim** (anúncios).
3. **Ficha da loja**: textos em `store/ficha-play-store.md`, ícone `store/play-store-icon-512.png`, gráfico `store/feature-graphic-1024x500.png`, capturas (mínimo 2; faça no celular ou no emulador).
4. **Teste interno → teste fechado** (contas novas precisam de 12 testadores por 14 dias antes da produção) → produção.

### Segurança dos dados (Play) — o que declarar

| Dado | Coletado? | Por quem | Finalidade |
|---|---|---|---|
| ID de publicidade / identificadores do dispositivo | Sim | SDK do Google AdMob | Publicidade, prevenção de fraude |
| Interações com o app (anúncios vistos/clicados) | Sim | AdMob | Publicidade, análise |
| Diagnóstico (falhas do SDK) | Sim | AdMob | Funcionalidade |
| Progresso do jogo | **Não sai do aparelho** | — | — |

Criptografia em trânsito: **sim**. O usuário pode pedir exclusão: **sim** (apagar no jogo / desinstalar; `dados.html`).

## 2. iOS (App Store)

Precisa de um **Mac com Xcode** (o Windows não compila iOS) e da conta Apple Developer (US$ 99/ano).

1. ⚠️ No `ios/Runner/Info.plist`, troque `GADApplicationIdentifier` pelo ID do app iOS no AdMob.
2. No Mac:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   open ios/Runner.xcworkspace   # Signing & Capabilities → seu Team; bundle com.nebularush.game
   flutter build ipa --release \
     --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-XXXX/YYYY \
     --dart-define=ADMOB_INTERSTITIAL_IOS=ca-app-pub-XXXX/ZZZZ
   ```
3. Envie o `.ipa` pelo app **Transporter** (ou `xcrun altool`), crie a ficha no App Store Connect:
   - Privacy Policy URL: `https://nebula-rush.vercel.app/privacidade.html`; Support URL: `https://nebula-rush.vercel.app`.
   - **Privacidade do app**: "Identificadores (ID do dispositivo) — usados para publicidade de terceiros, vinculados ao rastreamento" + "Dados de uso (interação com anúncios)" + "Diagnóstico". Progresso do jogo não é coletado.
   - Classificação etária: 9+ (violência de desenho animado/fantasia infrequente).
   - O app já declara: só retrato, `ITSAppUsesNonExemptEncryption = false`, texto do ATT (`NSUserTrackingUsageDescription`) e a lista de `SKAdNetworkItems` do Google.
4. A mensagem de consentimento (GDPR + ATT) é configurada no **AdMob → Privacidade e mensagens**; o app já a mostra na primeira abertura.

## 3. Checklist final

- [ ] `flutter analyze` sem avisos e `flutter test --exclude-tags report` passando
- [ ] IDs reais do AdMob nas builds de produção (app ID + blocos)
- [ ] `app-ads.txt` publicado na raiz do site com o seu `pub-`
- [ ] Testado em um celular Android real (desempenho, anúncios de teste, sons, vibração)
- [ ] Testado em um iPhone real (notch, ATT, sons respeitando o modo silencioso)
- [ ] Versão (`pubspec.yaml`) aumentada
