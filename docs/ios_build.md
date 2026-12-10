# Gerar o Organiza para iPhone

A pasta `ios/` foi criada em 2026-12-09 com o identificador `com.danielcdesk.organiza`, o mesmo do Android. O app de iPhone só pode ser compilado em um Mac.

## O que precisa

- Um Mac com Xcode e CocoaPods instalados.
- Flutter na mesma versão usada no Windows.
- Para instalar num iPhone de verdade: uma conta Apple (gratuita serve para o seu próprio aparelho por 7 dias; a conta de desenvolvedor paga é necessária para TestFlight e App Store).

## Passos no Mac

```sh
flutter pub get
cd ios && pod install && cd ..
flutter test
open ios/Runner.xcworkspace
```

No Xcode, em Runner › Signing & Capabilities, escolha o seu time (Team). Depois:

```sh
flutter run --release            # instala no iPhone conectado
flutter build ipa --release      # gera o .ipa para TestFlight/App Store
```

O `.ipa` fica em `build/ios/ipa/`. Copie a saída para `builds/local/ios-<versão>/`.

## Já configurado

- Nome exibido: Organiza; versão vem do `pubspec.yaml`.
- Ícones gerados a partir de `assets/branding/organiza-app-icon.png` (512 px; o de 1024 px foi ampliado, então vale trocar por uma arte maior antes de publicar).
- Texto de permissão de fotos em português (`NSPhotoLibraryUsageDescription`), usado ao escolher imagem de item ou perfil.
- Banco local em `Application Support` do app, como no Android. O pacote `sqlite3` baixa a biblioteca de iOS na compilação; sem internet, siga a seção "hooks" da documentação do pacote.
- `window_manager` só é usado no Windows e não entra no app de iPhone.
