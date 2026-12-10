# Redesign "Grafite" com movimento — design

Aprovado pelo usuário em 2026-12-08.

## Intenção

O usuário enviou quatro referências (roteiro de viagem, hábitos diários, Aparência com temas em miniatura, Preferências com bolinhas de cor) e pediu para mudar o design do app inteiro nesse estilo, com movimento.

## Objetivos

- **Visual "Grafite":**
  - fundo quase preto, cartões grafite e bordas finas (hairline);
  - cantos maiores, com pílulas para etiquetas, abas e botões;
  - a cor de destaque aparece só em detalhes: etiquetas com contorno colorido, barras finas, pontos e gráficos;
  - botão principal claro sobre escuro;
  - números com dígitos tabulares;
  - horários e datas curtas em fonte monoespaçada do sistema.
- **Temas:**
  - Escuro (padrão, já era), Claro, Dourado (novo) e Automático, escolhidos por miniaturas de pré-visualização;
  - a cor de destaque é escolhida por bolinhas.
- **Movimento:**
  - entrada em cascata (esmaecimento com deslize de 8 px);
  - troca de página em fade-through;
  - pílula de aba deslizante;
  - valores contando até o número final e barras se enchendo;
  - borda acesa no hover;
  - transição de cor ao trocar de tema;
  - tudo desligado quando "Animações" está off ou o sistema pede menos movimento (`MediaQuery.disableAnimations`).

## Fora de escopo

- Dados, regras financeiras e schema.
- Telas novas.
- A ordem do layout no celular.

## Anti-objetivos

- Perder legibilidade: o contraste do texto segue no mínimo 4,5:1.
- Quebrar a fonte em 200%.
- Baixar fontes ou recursos de rede, pois o app é local-first.

## Abordagens

1. **Tema central e passada por tela (escolhida).** `organiza_theme.dart` concentra cores, cantos e componentes, então a mudança se propaga para todas as telas. Depois vêm ajustes pontuais em cada tela.
2. **Refazer tela por tela.** É mais caro e gera inconsistência.
3. **Só trocar as cores.** Não entrega pílulas, movimento nem a tela de Aparência.

## Decisões

- A preferência `theme` aceita `dark | light | gold | system`. `gold` usa `ThemeMode.light` com o `ThemeData` dourado.
- Os primitivos de movimento ficam em `lib/presentation/motion.dart`: `FadeSlideIn`, `StaggeredColumn`/`staggerChildren`, `CountUpText`, `AnimatedBar` e `HoverGlow`. A transição de página fica no `PageTransitionsTheme` e no `AnimatedSwitcher` do shell.
- A fonte mono vem da família do sistema, `Cascadia Mono` com fallback para `Consolas` e `monospace`. Não há download.

## Deixado ao executor

Valores exatos de cada tom e duração, desde que respeitem o contraste e o limite de 300 ms por animação.
