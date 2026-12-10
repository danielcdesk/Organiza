# Redesenho "momentos de destaque" — design

Escolhido em 2026-12-04: aplicar as referências em pontos-chave, não no app inteiro.

## Intenção

Dar ao Organiza uma cara de produto pago com duas referências do usuário (21st.dev):

- **Liquid Glass Checkout** (@gughigug): cartões de vidro fosco empilhados, reflexo brilhante, água ondulando dentro do cartão que balança ao inclinar, e uma gota que enche o botão de pagar e vira ✓.
- **Performance Benchmark Card** (@kavikatiyar): número grande, variação colorida contra o período anterior, barra contra uma média, lista de "concorrentes" com valores, régua vermelho→verde com marcações.

## Objetivos

1. **Configurações → seção "Animações"**: liga/desliga (padrão: ligado), salvo localmente. Desligado = o app inteiro se comporta como "reduzir movimento" do Windows (o código já respeita `MediaQuery.disableAnimations`). As animações novas também respeitam a preferência do sistema.
2. **Cartões — pilha de vidro com água**
   - Com 2+ cartões, os cartões aparecem empilhados (estilo carteira); clicar num cartão de trás traz para frente (substitui as abas atuais, que continuam como alternativa acessível).
   - Cartão em vidro: cor do cartão translúcida com gradiente, reflexo diagonal, borda clara fina.
   - **Água dentro do cartão: o nível é o % do limite usado** (0% vazio, 100% cheio). Ondas animadas contínuas e suaves.
   - **Inclinação 3D ao passar o mouse** (até ~8°); a água balança para o lado da inclinação e volta ao nível.
3. **Pagar fatura — gota que enche o botão**: ao clicar em "Confirmar pagamento", um líquido enche o botão da esquerda para a direita (~800 ms) e o rótulo vira ✓ "Pago"; só então o diálogo fecha e o pagamento é gravado. Sem animação: grava na hora.
4. **Visão geral — card "Gastos do mês" estilo benchmark**
   - Número grande do total gasto (confirmado) no mês.
   - Variação vs. mês anterior: ▼ em verde quando gastou menos, ▲ em vermelho quando gastou mais.
   - Barra comparando o mês com a **média dos 6 meses anteriores** ("Média 6 meses R$ X").
   - "Maiores categorias": até 3 categorias com valor (papel dos "concorrentes").
   - **Régua da taxa de economia** do mês: segmentos vermelho (<0%), laranja (0–10%), amarelo (10–20%), verde (≥20%), com marcador animado na posição atual e marcações 0 · 10% · 20% · 30%+.
5. **Toques de vidro**: o destaque "Disponível no mês" e o menu lateral ganham o acabamento de vidro (gradiente translúcido + reflexo + borda clara), sem desfoque de fundo.

## Não objetivos

- Vidro/desfoque em todos os painéis (decidido contra: desempenho e leitura dos números).
- Mudar regras financeiras ou dados.
- Copiar código das referências (são React e, no caso do benchmark, de licença desconhecida): recriar o visual em Flutter.

## Anti-objetivos

- Animação que atrase uma ação do usuário além de ~1 s.
- Contraste ruim de texto sobre vidro/água nos temas claro e escuro.
- Quedas de quadros perceptíveis na tela de Cartões no Windows.

## Restrições

- Flutter puro (CustomPainter/AnimationController), sem pacotes novos.
- Cores derivadas do cartão e da cor de destaque; textos em pt-BR.
- Ocultar valores (olho) continua escondendo todos os números novos.
- Telas pequenas/celular: pilha vira cartão único com água; sem inclinação por mouse.

## Deixado ao construtor

Curvas e durações exatas (dentro dos limites acima), espaçamentos, posição do card benchmark na Visão geral (logo após "Movimento do mês").
