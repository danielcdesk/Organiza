# Testar o Organiza no iPhone a partir do Windows

Não há Mac, então o app é compilado no GitHub Actions (máquina macOS) e instalado no iPhone pelo Windows.

## 1. Gerar o .ipa

O workflow `.github/workflows/ios.yml` ("Build iPhone (sem assinatura)") compila o app e guarda `Organiza-<commit>-sem-assinatura.ipa` como artefato por 14 dias.

Ele roda de dois jeitos:

- **Tag:** enviar uma tag que comece com `ios-` (ex.: `git tag ios-2026-12-22` e `git push origin ios-2026-12-22`). Funciona em qualquer ramo.
- **Manual:** aba **Actions → Build iPhone (sem assinatura) → Run workflow**. O GitHub só mostra esse botão depois que o arquivo do workflow estiver no ramo `main`.

Quando terminar, abra a execução e baixe o artefato `organiza-ios-sem-assinatura` (vem num .zip; o .ipa está dentro).

Observação: em repositório privado, minutos de macOS contam 10× na cota gratuita do GitHub. Um build leva por volta de 10–20 minutos.

## 2. Instalar com Sideloadly (Apple ID gratuito)

1. Instale o **iTunes** e o **iCloud** baixados do site da Apple (as versões da Microsoft Store podem não funcionar com o Sideloadly) e o **Sideloadly** (sideloadly.io).
2. Ligue o iPhone no PC por cabo e toque em **Confiar** no iPhone.
3. No Sideloadly, arraste o `.ipa`, escolha o iPhone, informe seu Apple ID e clique em **Start**. Você digita a senha e o código de verificação.
4. No iPhone: **Ajustes → Geral → VPN e Gerenciamento de Dispositivos** → confie no seu Apple ID.
5. No iOS 16 ou mais novo: **Ajustes → Privacidade e Segurança → Modo de Desenvolvedor** → ativar e reiniciar.

Limites do Apple ID gratuito: o app expira em **7 dias** (reinstale pelo Sideloadly) e no máximo 3 apps instalados assim ao mesmo tempo.

## 3. Alternativa paga

Com o **Apple Developer Program** (US$ 99/ano) dá para assinar no próprio CI e distribuir pelo **TestFlight**, sem expirar em 7 dias. Isso exige guardar certificado e perfil como segredos do GitHub; fica para quando houver essa decisão.

## O que conferir no primeiro teste

- O app abre e cria o banco local (nada vai para a internet).
- Navegação pela gaveta, inclusive a página **Análises**.
- Escolher foto/arquivo (backup, ícones) abre o seletor do iOS.
- Tema escuro e textos cabendo na tela.
