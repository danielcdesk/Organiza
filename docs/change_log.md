# Registro de mudanças

## 2026-12-17 — Calculadoras

- Nova aba **Calculadoras**, em "Análise" no menu lateral e na gaveta do celular, com quatro modos:
  - **Calculadora:** soma, subtração, multiplicação, divisão, porcentagem, trocar sinal, apagar e limpar. No computador também funciona pelo teclado (números, `+ - * /`, `%`, Enter, Backspace e Esc).
  - **Juros compostos:** valor inicial, aporte mensal, taxa ao mês ou ao ano e período em meses ou anos. Mostra o valor total final, o total investido, o total em juros, um gráfico "Investido x juros" e a tabela mês a mês. A taxa anual vira mensal equivalente, (1 + a)^(1/12) − 1, e o aporte entra no fim de cada mês, depois dos juros.
  - **Poupança:** a mesma simulação com o rendimento da poupança. Com a Selic acima de 8,5% ao ano, rende 0,5% ao mês + TR. Com a Selic até 8,5%, rende 70% da Selic, mensalizada, + TR. A Selic e a TR são digitadas pelo usuário; o app não busca taxas na internet.
  - **Retiradas:** a partir de um saldo que continua rendendo, mostra a renda mensal que não consome o saldo (viver de renda). Com um prazo informado, mostra a retirada que zera o saldo no fim desse prazo. Com uma retirada informada, mostra quanto tempo o dinheiro dura, o saldo que sobra, o total retirado, o gráfico do saldo e a tabela mês a mês.
- As contas ficam em `lib/domain/calculators.dart`, em funções puras com dinheiro em centavos. Nada é salvo no banco.
- Calculadoras ainda não pode ser escolhida como atalho da barra inferior do celular.

## 2026-12-14 — Contas de investimento

- No cadastro e na edição de conta há a escolha **Conta corrente / Investimento**. As contas que já existiam continuam como conta corrente.
- Contas de investimento ficam **fora do saldo disponível**: não entram no saldo da Visão geral, no "disponível" descontadas as contas a pagar, nem na previsão de saldo.
- Transferir da conta corrente para a de investimento continua sendo uma transferência: o saldo disponível cai e o investido sobe, sem virar despesa.
- Em Contas, a tela se divide em "Contas do dia a dia" e "Contas de investimento", com o total investido e um selo "Fora do saldo disponível". Em "Suas contas", na Visão geral, essas contas aparecem com a marca "investimento".
- Banco no schema 19: nova coluna `accounts.account_kind` (`checking` ou `investment`, padrão `checking`). Backups do schema 18 restauram as contas como conta corrente.

## 2026-12-10 — Apagar dados financeiros

- Nova área **"Zona de perigo"** no fim de Configurações, com o botão "Apagar dados financeiros".
- Apaga contas, lançamentos, cartões e faturas, investimentos, assinaturas, metas, lista de desejos, tarefas, limites, salários programados, a renda do perfil e as divisões da renda. Categorias, categorias de metas e divisões voltam ao padrão de uma instalação nova.
- Mantém nome e foto do perfil, o pet, o tema, o layout, os atalhos e as demais preferências visuais.
- Para liberar o botão, é preciso digitar `APAGAR` e escolher uma senha. Antes de apagar, o app salva com essa senha uma cópia protegida do estado atual, que pode ser recuperada em "Restaurar backup". Se a cópia falhar, nada é apagado. A exclusão acontece numa única transação.
- Imagens já copiadas para a pasta privada (itens e ícones) não são removidas do disco, para que a cópia de segurança continue restaurável.

## 2026-12-10 — Visão geral sem espaço vazio

- No computador, o "Extrato do mês" agora começa logo abaixo do card do mascote, e "Suas contas" e o calendário seguem logo abaixo da coluna da direita. Antes, o extrato só começava depois do fim da coluna mais alta, deixando um buraco embaixo do mascote. Em telas estreitas a ordem não mudou.

## 2026-12-09 — Android 0.9.0 e base para iPhone

- APKs (universal, arm64, armv7, x86_64) e AAB 0.9.0 gerados com a assinatura local de teste em `builds/local/android-0.9.0`.
- Pasta `ios/` criada com o identificador `com.danielcdesk.organiza`, nome "Organiza", ícones do app e texto de permissão de fotos. A compilação para iPhone precisa de um Mac; os passos estão em `docs/ios_build.md`.

## 2026-12-09 — Organização no estilo novo

- **Card principal:** mostra quanto ainda pode gastar no mês (o que sobra das divisões somadas), a renda do mês, a barra da divisão, quanto da renda já tem destino, o total gasto, quantas divisões passaram do limite e os botões "Nova divisão", "Nova tarefa" e "Novo limite".
- **Uma linha por divisão:** os antigos passos "Como dividir" e "Acompanhe o mês" viraram uma lista só. Cada linha traz percentual, gasto, limite, a barra de progresso, quanto ainda pode gastar (ou quanto passou), as categorias ligadas, o menu de editar e excluir e a alça de arrastar. Os modelos prontos ficam numa fileira acima da lista.
- **Coluna lateral** no computador com Tarefas (pendentes primeiro) e Salários programados; no celular ela desce para baixo das divisões.
- **Limites por categoria** em linhas compactas, com um único botão "Novo limite".
- O "Layout clássico" também vale para esta aba e devolve os passos 1, 2 e 3.

## 2026-12-09 — Layout clássico

- **Chave "Layout clássico"** em Configurações › Aparência. Ligada, Finanças, Cartões, Organização, Metas e Lista de desejos voltam à organização de antes do redesenho de dezembro de 2026:
  - Finanças com resumo em faixa e caixa de filtros;
  - Cartões com abas no topo e faturas pagas em quadro separado;
  - Metas com resumo em faixa e cards em grade;
  - Lista de desejos com números em caixas e o quadro "Do planejamento ao fluxo".
- A chave funciona com qualquer tema de cor e fica salva como preferência local (`classic_layout`). A carteira de cartões mantém a animação nova nos dois layouts.

## 2026-12-09 — Metas e Lista de desejos no estilo novo

- **Metas:** o card principal, no mesmo estilo escolhido para a Visão geral, mostra o total reservado, um anel de progresso, as metas concluídas, quanto guardar por mês somando as metas em andamento e o botão "Nova meta". Cada meta virou um card largo com o anel à esquerda, o plano do mês e o botão de aporte, divididas em "Em andamento" e "Concluídas".
- **Lista de desejos:** o card principal mostra quanto falta comprar, os itens comprados, os de prioridade alta e o botão "Adicionar item". O antigo quadro "Do planejamento ao fluxo" virou uma linha de aviso dentro dele. Os filtros ficam numa faixa acima da lista, e os itens são agrupados por prioridade, com os comprados no fim, tanto em lista quanto em cards.

## 2026-12-09 — Cartões reorganizados e carteira animada

- **Lista de cartões ao lado da carteira:** as abas finas do topo saíram. O quadro "Cartões na carteira" fica abaixo do Ciclo atual, mostra a fatura atual de cada cartão e marca o escolhido. A carteira ganhou pontinhos indicando qual cartão está à mostra.
- **Troca de cartão animada:** em uma só animação de cerca de 0,6 s, o cartão da frente desce para dentro do bolso e volta ao fundo da pilha, o próximo sobe de trás e assenta na frente com um leve quique, e os demais deslizam um lugar. Com "reduzir animações" ligado, a troca é instantânea. As setas do teclado trocam o cartão depois de tocar na carteira.
- **Compras em uma linha:** a barrinha de parcelas fica pequena, na coluna de parcelas, e só aparece em compra parcelada. "Gerenciar parcelas" foi para o menu ⋮ de cada compra.
- **Faturas pagas** virou a terceira aba do quadro de compras ("Fatura atual", "Todas as compras" e "Faturas pagas"), em vez de um quadro separado.

## 2026-12-08 — Finanças no estilo novo

- **Card principal:** a aba Finanças abre com o resultado do mês em destaque, no mesmo estilo de card escolhido para a Visão geral. O seletor de mês fica no próprio card, junto com etiquetas de entradas, saídas e pendentes e os botões redondos Nova despesa, Nova receita e Transferir.
- **Filtros numa linha só:** tipo, pendentes, todo o período, conta, ordenação e busca ficam acima do histórico. A busca abre pela lupa, e "Limpar filtros" só aparece quando há algum filtro ativo.
- **Histórico por dia:** cada dia vira um bloco com a data ("Hoje" e "Ontem" quando for o caso) e o total líquido do dia. No computador, os lançamentos pendentes ganham a etiqueta "Pendente".
- `HeroSurface` e `HeroPill` deixaram de ser privados da Visão geral para serem usados também em Finanças.

## 2026-12-08 — Pet da Visão geral

- **Pet financeiro:** um robozinho original na Visão geral, chamado "Cofrinho" por padrão, cujo humor reflete o mês:
  - **Preocupado:** há conta atrasada ou orçamento estourado;
  - **Cansado:** o mês ainda não tem movimento ou as saídas passaram das entradas;
  - **Feliz:** sobrou 20% ou mais do que entrou;
  - **Tranquilo:** nos demais casos.
  - Cada humor vem com uma frase curta explicando o motivo.
- **Visuais liberados por conquistas:**
  - Clássico, desde o início;
  - Poupador, ao concluir uma meta;
  - Organizado, com orçamento no mês, nenhum estourado e nada atrasado;
  - Investidor, com a carteira no lucro;
  - Lenda, com duas metas ou mais e todas concluídas.
  - Os bloqueados aparecem com cadeado e mostram como liberar.
- **Personalizar pet:** o botão de paleta abre uma janela para trocar o nome (1 a 24 letras) e o visual. As escolhas ficam salvas nas preferências `pet_name` e `pet_skin`. Se um visual deixar de valer, o pet volta ao Clássico.
- As regras ficam em `lib/domain/pet_rules.dart`, o desenho em `pet_avatar.dart` e o card em `pet_card.dart`. Nada sai do aparelho.
- **Verificação:** `flutter analyze` sem problemas, 194 testes aprovados e tour revisado.

## 2026-12-08 — Aura, Aparência e holograma

- **Card principal "Aura":** novo estilo no lápis do card de saldo, com uma esfera de gradiente desfocada que gira devagar, como capas de disco.
  - As cores seguem o mês: frias (azul e lilás) com saldo positivo, quentes (laranja, vermelho e roxo) com saldo negativo e verde-amarelo quando está zerado.
  - Com as animações desligadas, a esfera fica parada.
- **Configurações → Aparência:** a seção virou um painel escuro arredondado, no estilo da referência.
  - Título grande e rótulos em fonte monoespaçada.
  - Os temas aparecem em miniaturas largas.
  - Novas chaves: "Barra lateral" (deixa a barra transparente; preferência nova, `sidebar_transparent`) e "Animações", que veio para dentro da seção.
- **Investimentos → Holograma da carteira:** uma caixa 3D em fundo preto que muda de forma com os ativos.
  - Na caixa, a altura é o valor atual, a profundidade é a rentabilidade e a largura é o valor aplicado.
  - Três formas, guardadas como preferência (`investment_view`):
    - **Bolhas:** uma esfera por ativo, com tamanho pelo valor e cor pela classe;
    - **Pinos:** verdes, ou vermelhos quando o ativo está no prejuízo;
    - **Ondas:** cristas com picos onde estão os ativos.
  - Arrastar gira a caixa; no app ela também gira devagar sozinha.
- **Verificação:** `flutter analyze` sem problemas, 187 testes aprovados e tour nos quatro temas.

## 2026-12-08 — Cartões da Visão geral e só temas

- **Cartões da Visão geral:** usam o mesmo cartão desenhado da tela Cartões (chip, aproximação, bandeira, reflexo e inclinação 3D ao passar o mouse).
  - O cartão escolhido aparece inteiro e os outros espiam por trás.
  - Tocar num deles traz o cartão para a frente com uma animação de embaralhar; pontinhos no bolso mostram qual está na frente.
  - Abaixo do cartão: fatura atual, disponível, % do limite usado (a barra muda de cor ao passar de 50% e 80%), limite, datas de fechamento e vencimento (o vencimento fica em vermelho a 3 dias), e o botão "Ver fatura e compras".
  - O desenho do cartão foi para `credit_card_visual.dart` e é usado pelas duas telas.
- **Só temas:** a escolha "Cor de destaque" saiu de Configurações e cada tema usa a própria cor.
- **Verificação:** `flutter analyze` sem problemas, 184 testes aprovados e tour nos quatro temas, agora com dois cartões de exemplo.

## 2026-12-08 — Melhorias de uso por módulo

- **Assinaturas:**
  - o resumo mostra o custo em 12 meses;
  - a "Próxima cobrança" diz qual assinatura será cobrada e o valor;
  - a lista vem na ordem das próximas cobranças, com o custo anual de cada uma;
  - os valores perderam o "+", que sugeria entrada de dinheiro.
- **Lista de desejos:** ao marcar "Já comprei", o app pergunta se quer registrar a compra.
  - O valor vem preenchido com a estimativa e a conta é escolhida na hora.
  - A despesa paga entra em Compras.
  - Marcar o item e lançar a despesa acontece numa única transação do banco.
  - "Só marcar" continua disponível.
- **Metas:** cada meta com prazo mostra quanto guardar por mês para chegar lá, arredondado para cima.
  - Sem prazo, o card sugere definir um.
  - Com prazo vencido, o card mostra quanto falta.
- **Contas:** cada conta mostra quanto entrou e saiu no mês, contando transferências e só valores confirmados.
- **Verificação:** `flutter analyze` sem problemas, 184 testes aprovados e tour nos quatro temas.

## 2026-12-08 — Cara de banco com os componentes de referência

- **Visão geral como home de banco:**
  - saudação "Olá, nome" no topo;
  - cartão de saldo com ações redondas: Nova despesa, Nova receita, Transferir, Cartões e Extrato;
  - "Movimento do mês" com selo de tendência e linha de 6 meses;
  - "Extrato do mês" agrupado por dia no lugar das duas listas separadas.
- **Carteira de cartões:** em "Seus cartões", os cartões ficam empilhados num bolso. Passar o mouse puxa o cartão para cima, e clicar seleciona e mostra a fatura atual, o disponível e o uso do limite.
- **Saldo com dígitos que embaralham:** os números do saldo embaralham e assentam ao abrir e quando o valor muda.
- **Investimentos:**
  - os cartões decorativos sem dado real (LIVE FLOW, NÚCLEO SINTÉTICO, LATENT RESPONSE) saíram;
  - entraram "Maior posição", "Resultado" e "Próximo vencimento" (ou o número de ativos);
  - a alocação virou um donut com o total no centro.
- **Topo:**
  - um sino de notificações com contas em atraso, faturas que vencem em até 7 dias, assinaturas em até 3 dias e orçamentos estourados, calculados no próprio dispositivo; tocar num aviso abre a tela certa;
  - o menu de tema virou um seletor em cápsula com indicador deslizante.
- **Barra lateral:**
  - o traço do item ativo cresce ao selecionar;
  - o cartão de perfil abre um menu com Perfil e configurações, Ocultar/Mostrar valores e Buscar.
- **Menu inferior (celular):** o item ativo ganha uma pílula animada e o ícone cresce.
- **Finanças:**
  - os filtros de tipo viraram abas em ícones, e a selecionada mostra o nome;
  - a conta é escolhida num seletor com a seta girando e as opções entrando em sequência.
- **Relatórios:** a "Evolução mensal" se desenha da esquerda para a direita. Passar o mouse ou tocar mostra uma mira com o acumulado e o resultado do mês, que respeita "Ocultar valores".
- **Imagens:** a foto da lista de desejos e a imagem própria dos ícones usam uma área tracejada de envio que acende ao passar o mouse e mostra a miniatura.
- **Verificação:** `flutter analyze` sem problemas, 176 testes aprovados e tour nos quatro temas.

## 2026-12-08 — Lápis no card de saldo e tema Crepúsculo

- **Lápis no card de saldo:** o card "Disponível no mês" ganhou um lápis que abre "Personalizar card" (Grafite, Sólido, Vidro). A troca aparece na hora e a opção saiu de Configurações.
- **Tema Crepúsculo:** novo tema com a paleta enviada pelo usuário (#F2C230, #F2921D, #F24F13, #8082A6, #46334F):
  - fundo ameixa escuro e contornos lilás;
  - botão principal amarelo e destaque laranja.

  Ele aparece em Aparência e no seletor de tema do topo, e o contraste é verificado por teste.
- **Verificação:** `flutter analyze` sem problemas, todos os testes aprovados e tour nos quatro temas.

## 2026-12-08 — Estética das referências, segunda passada

- **Cartão de saldo:** agora é um cartão grafite com borda fina, valor grande e a pílula "Saldo atual", no estilo "YOUR TRIP". Esse estilo "Grafite" é o novo padrão; Sólido e Vidro continuam em Aparência.
- **Movimento do mês:** virou quatro blocos de estatística (ícone colorido pequeno, número branco, legenda), como os da tela de hábitos.
- **Maiores categorias:** blocos com faixa de cor no topo e uma barra segmentada, como o "Budget breakdown", em cores fixas.
- **Títulos e ícones:**
  - títulos das páginas mais leves, com o rótulo acima em maiúsculas espaçadas;
  - ícones das listas em círculo com fundo suave da própria cor.
- **Fontes:** o negrito pesado virou semi-negrito no app todo, com números em dígitos tabulares.
- **Área de conteúdo:** a página fica direto sobre o fundo, sem a moldura extra; os cartões ficaram um pouco mais claros que o fundo.
- **Verificação:** `flutter analyze` sem problemas, 156 testes aprovados e tour nos temas claro, escuro e dourado.

## 2026-12-08 — Redesign "Grafite" com movimento

- **Visual novo no app inteiro:**
  - fundo quase preto, cartões grafite com bordas finas e cantos maiores;
  - botões, etiquetas e abas em pílula;
  - botão principal claro sobre escuro;
  - a cor de destaque fica só nos detalhes.
- **Seções viram cartões:** cada seção da Visão geral e as seções que usam o mesmo componente viram um cartão. Os indicadores de status viram pílulas com contorno colorido.
- **Barra lateral:** plana, com o item ativo em pílula neutra.
- **Temas:**
  - Configurações → Aparência tem miniaturas de pré-visualização: Escuro (padrão), Claro, Dourado (novo) e Automático;
  - o seletor de tema da barra superior também ganhou o Dourado;
  - o contraste das cores de destaque é ajustado automaticamente em todos os temas.
- **Movimento:**
  - painéis e blocos da Visão geral entram em cascata;
  - o saldo "Disponível no mês" conta até o valor;
  - borda acesa ao passar o mouse;
  - transição de cor ao trocar de tema;
  - novo arquivo `lib/presentation/motion.dart`.
  - Tudo respeita "Animações" e o "reduzir movimento" do sistema.
- **Verificação:**
  - `flutter analyze` sem problemas;
  - 156 testes aprovados, entre eles contraste nos três temas, a tela de Aparência e o movimento;
  - tour visual nos temas claro, escuro e dourado.

## 2026-12-07 — Visão geral reorganizada

- Desktop: as ações rápidas (Nova despesa, Nova receita, Transferir, Cartões) ficam no cabeçalho, ao lado do mês, no lugar do botão "Nova transação" e da seção separada.
- O botão de ocultar valores saiu do cabeçalho no desktop (já existe na barra superior); no celular continua.
- Nova ordem no desktop: saldo e movimento do mês com próximos passos ao lado; "Gastos do mês" com Suas contas e o calendário de pagamentos ao lado; últimas despesas e entradas no fim. A página ficou cerca de um terço mais curta.
- Telas estreitas ou fonte grande empilham as colunas. Celular sem mudança de ordem.
- Verificação: `flutter analyze` sem problemas e 143 testes Flutter aprovados; tour visual conferido.

## 2026-12-07 — Carteira, temas, ícones e Organização mais clara

- Cartões: a água saiu; os cartões ficam numa carteira. O cartão escolhido sai do bolso e um clique troca para o próximo cartão cadastrado.
- Assinaturas: seletor com as principais plataformas (Netflix, Spotify, YouTube, Max, Apple, iCloud, Claude, Gemini e outras) com os logotipos verdadeiros (pacote Simple Icons, CC0, embutido no app). Escolher a plataforma preenche nome e categoria. Também dá para usar um ícone da galeria ou uma imagem própria.
- Categorias: todas têm ícone. Em Configurações → Categorias o usuário escolhe um ícone pronto ou uma imagem própria; o ícone aparece nos lançamentos, orçamentos, relatórios e na Organização.
- Visão geral: card "Disponível no mês" no estilo sólido (uma cor só, texto branco) e novo ajuste "Estilo do card de saldo" (Sólido, Vidro, Minimalista) em Configurações → Aparência.
- Visão geral mostra sempre o mês atual; trocar de mês fica em Finanças e Relatórios.
- Organização em três passos: quanto entra, como dividir (barra colorida e modelos prontos 50/30/20, 60/20/20, 70/20/10, 40/40/20) e quanto ainda pode gastar em cada divisão.
- Relatórios: o mapa anual de gastos usa cores fixas e fortes (amarelo, laranja, vermelho, magenta), independentes do tema.
- Banco na versão 18 (ícones de categorias e assinaturas). Imagens próprias são copiadas para a pasta privada, com limite de 10 MB e formatos PNG, JPG, WEBP e GIF.
- Verificação: `flutter analyze` sem problemas e 143 testes Flutter aprovados; tour visual sem erros de layout.

## 2026-12-04 — Momentos de destaque (redesign)

- Configurações → "Animações": liga ou desliga os efeitos do app inteiro (preferência salva). Com "reduzir movimento" do Windows ativo, os efeitos ficam desligados de qualquer forma.
- Cartões: cartão com acabamento de vidro e "água" que mostra o uso do limite e balança ao passar o mouse (inclinação 3D). Com mais de um cartão, eles ficam empilhados e um clique traz o de trás para frente.
- Pagar fatura: o botão de confirmação se enche de líquido e vira "✓ Pago" antes de concluir.
- Visão geral: novo card "Gastos do mês" com total, variação contra o mês anterior (▼ verde / ▲ vermelho), barra contra a média dos últimos 6 meses, maiores categorias e régua da taxa de economia. Respeita "ocultar valores".
- Destaque "Disponível no mês" e menu lateral com acabamento de vidro.
- Novos arquivos: `lib/presentation/liquid_glass.dart`, `lib/presentation/spending_benchmark_card.dart`, `lib/domain/spending_benchmark.dart`.
- Verificação: `flutter analyze` sem problemas e 131 testes Flutter aprovados; tour visual sem erros de layout.

## 2026-12-04 — Pagamento de fatura do cartão

- Novo botão "Pagar fatura" no ciclo do cartão: escolhe a conta e a data, lança a despesa "Fatura <cartão> •••• <final>" (categoria Cartão de crédito), marca as parcelas da fatura como pagas e libera o limite.
- Novo painel "Faturas pagas" com desfazer. Excluir a despesa da fatura em Finanças também desfaz o pagamento.
- Banco na versão 17 (tabela `card_invoice_payments`). Backups feitos na versão anterior (schema 16) continuam restauráveis.
- Cartões: o resumo do ciclo deixou de ter altura fixa (estourava com a nova linha de pagamento).
- Verificação: `flutter analyze` sem problemas e 121 testes Flutter aprovados.

## 2026-12-04 — Correções e acabamento visual

- Relatórios: o card "Maiores gastos" estourava a altura fixa com três ou quatro itens (faixa amarela e texto cortado). A linha agora usa a altura natural de cada painel. Teste: `test/widget/reports_layout_test.dart`.
- Todas as telas passam a ler data e hora pelo mesmo relógio (`package:clock`) do restante do app, evitando números divergentes entre telas e permitindo testes com data fixa.
- Finanças: "Resultado do período" positivo aparece em verde e negativo em vermelho, como na Visão geral (antes ficava sempre na cor de destaque, parecendo prejuízo).
- Cartões: removido o aviso "pagamento de fatura em breve", que prometia um recurso inexistente.
- Menu lateral: o item selecionado acompanha a cor de destaque escolhida (antes era sempre lilás no tema claro e marrom no escuro).
- Tema claro com cinzas neutros, sem o tom lilás que destoava das cores de destaque.
- Organização: o card de renda ocupa a largura toda, em vez de ficar centralizado.
- Novo tour visual (`test/tour`): gera imagens de todas as telas nos temas claro e escuro e acusa erros de layout. Execute com `flutter test test/tour --dart-define=ORGANIZA_TOUR=true --update-goldens`.

## 2026-12-04 — Preparação comercial do Windows

- O executável Windows passa a se identificar como "Organiza" (nome do produto, descrição, direitos autorais e título da janela), sem os valores padrão `com.example`.
- Configurações ganharam o painel "Sobre o Organiza", com versão, política de privacidade e licenças de terceiros.
- Novo instalador Windows (Inno Setup): `tooling/build_windows_installer.ps1` gera `Organiza-Setup-<versão>.exe` com atalho no Menu Iniciar, ícone opcional na área de trabalho e desinstalador. Os dados em `%LOCALAPPDATA%\Organiza` são preservados na desinstalação.
- A pasta `StudyOSWindows/` foi excluída da análise estática.
- Verificação: `flutter analyze` sem problemas, 111 testes Flutter aprovados e build Windows release concluída.

## 2026-10-28 — Ações rápidas e assinaturas

- As ações rápidas “Nova despesa”, “Nova receita” e “Transferir” abrem o formulário no tipo escolhido; transferir pede duas contas cadastradas.
- Assinaturas comuns recebem marcas visuais locais por nome, com ícone genérico para outros serviços. Nenhuma imagem remota ou dado adicional é gravado.
- Verificação: `flutter analyze` sem problemas e 105 testes Flutter aprovados.

## 2026-10-14 — Código 0.9.0, atualização 2.1

- Organização usa a renda do perfil como fonte única e transforma as divisões salariais em limites acompanhados por gastos reais.
- Divisões personalizadas podem ser criadas, editadas, ordenadas e vinculadas a categorias sem contar a mesma despesa duas vezes.
- Finanças agrupa transações por mês e dia; a edição mantém o registro e pergunta o alcance quando há série.
- Lista de desejos ganhou edição no mesmo item e ações em menu compacto.
- O destaque visual ganhou oito opções persistidas; Relatórios usa métricas menores e a Visão geral oferece calendário recolhível.
- Verificação: análise limpa, 95 testes Flutter, 2 fluxos integrados no Windows, build Windows release e build Android debug concluídos. A assinatura Android de distribuição e a instalação física seguem pendentes.

## 2026-09-18 — Organiza 0.7.1, navegação de Organização unificada

- Orçamento deixou de ser um item paralelo no menu. Planejamento e limites mensais agora têm um único acesso: **Organização**.
- O mesmo agrupamento foi aplicado ao menu lateral do celular, à navegação desktop, aos resultados de busca e aos atalhos rápidos configuráveis.
- Preferências móveis salvas com o antigo atalho Orçamento são convertidas automaticamente para Organização, sem apagar os demais atalhos.

## 2026-09-17 — Organiza 0.7.0, rotina financeira e experiência revisada

- Dashboard reorganizado com saldo confirmado, evolução interativa de seis meses, lista de pendências e previsão de fechamento.
- Pendências podem ser confirmadas com diálogo e desfeitas; atrasos recebem destaque.
- Limites mensais próximos do esgotamento ficam visíveis na visão geral; calendário de pagamentos passa a ser expansível.
- Histórico ganhou filtro por conta e mês, visão de todo o período, ordenação por valor/data, carregamento de 50 linhas por vez e totais sincronizados aos filtros.
- Valor e descrição de lançamentos podem ser editados, preservando identidade, competência, conta, status e recorrência. A alteração é individual.
- Contas passaram a ter cards com ícone, saldo, quantidade de lançamentos, pendências e ajuste de saldo.
- Tema e ocultação de valores são persistidos em app_settings; componentes nativos agora usam pt-BR.
- Melhorias de contraste de chips, cabeçalhos móveis, linhas de transação, rolagem da sidebar e respeito ao movimento reduzido nas novas animações.
- Validação de moeda rejeita NaN; valores e séries existentes mantêm o schema 11.

## 2026-09-17 — Organiza 0.6.1, acabamento editorial e navegação refinada

- Tema claro passou a usar uma base mais quente e suave, com contraste pensado para leitura financeira prolongada.
- A cor de ação foi consolidada em terracota discreto; cards, campos, diálogos, botões e navegação receberam cantos e sombras mais consistentes.
- A sidebar escura agora usa um acabamento mais sofisticado, melhor contraste de perfil e seleção ativa mais clara.
- Cabeçalhos ganharam contexto visual de período e o app aplica transições de entrada e troca de página também no fluxo mobile.
- Pacote Windows 0.6.1 gerado e inspecionado. O Android mantém o APK assinado 0.6.0 até que a chave privada de assinatura esteja disponível para assinar a atualização.

## 2026-09-16 — Organiza 0.6.0, planejamento integrado e vencimentos

- Planejamento considera apenas entradas classificadas como Salário e reúne a visão de orçamento, com mais categorias padrão e criação de categorias no próprio limite.
- Salário recorrente ganhou série persistida: a competência é criada só no dia devido, nasce pendente e pode ser cancelada sem apagar o histórico. Descrição de transação passou a ser opcional; salário não apresenta parcelas ou quantidade de meses.
- Contas permitem ajustar o saldo atual sem remover lançamentos anteriores.
- Investimentos permitem informar taxa, valor atual e dia mensal de crédito, mantendo rendimento esperado separado do resultado efetivo.
- Dashboard ganhou calendário mensal de contas lançadas, assinaturas ativas e vencimentos de cartão.
- Assinaturas podem ser editadas, pausadas, reativadas e exibem a próxima cobrança; o painel de roadmap foi removido.
- Relatórios ganharam pizza interativa para despesas por categoria; metas receberam categorias personalizáveis.
- No celular, o menu lateral foi agrupado como no desktop, a barra inferior ganhou ação central de nova transação e quatro atalhos configuráveis em Configurações.
- Schema local 11, com migração incremental e regressões de salário, saldo, assinaturas, preferências móveis e categorias de metas.

## 2026-09-15 — Organiza 0.5.1, rentabilidade manual e atualização de investimentos

- Posições de investimento agora aceitam taxa informada em porcentagem ao mês ou ao ano, incluindo poupança, sem presumir retorno automático.
- Valor atual e total aplicado são campos explícitos; posições podem ser editadas mantendo identidade e data de criação.
- A carteira separa taxa informada de variação acumulada simples, calculada pelo valor atual menos o total aplicado.
- O schema local passou à versão 10 com migração incremental; investimentos existentes ficam com a taxa opcional vazia, sem perda de valores.
- Testes cobrem parsing decimal da taxa, persistência/migração, edição, cálculos e diálogo mobile.

## 2026-09-15 — Organiza 0.4, tarefas e lista de compras

- Tarefas podem ser excluídas pelo Planejamento ou pelo Dashboard, sempre com confirmação.
- Criada a área Lista de desejos na navegação lateral, com cadastro de item, quantidade, preço unitário estimado opcional, prioridade e estado comprado.
- A lista mostra total estimado dos itens pendentes, filtros por estado e exclusão confirmada.
- Itens da lista não afetam o saldo, orçamentos ou relatórios; após a compra, o usuário registra a despesa real em Finanças.
- O schema local passou para a versão 9, preservando os dados anteriores; novas regressões cobrem exclusão de tarefas, persistência da lista e isolamento do saldo.

## 2026-09-14 — Organiza 0.3, Relatórios mensais

- Relatórios passaram a abrir no mês atual e permitem navegar por setas ou selecionar diretamente qualquer mês entre 2000 e 2100.
- Cards de entradas, saídas e resultado representam apenas o mês escolhido e mostram a variação em relação ao mês anterior.
- O usuário pode alternar entre visão realizada, que considera somente valores pagos/recebidos, e visão prevista, que inclui pendências.
- Evolução de 3, 6 ou 12 meses termina no período selecionado; ranking e gráficos por categoria respeitam o mesmo contexto.
- O mapa anual acompanha o ano escolhido e diferencia a leitura realizada da previsão com assinaturas.
- A exportação CSV agora contém somente o mês e modo ativos, inclui categoria, subcategoria, status e forma do lançamento e usa UTF-8 compatível com Excel.

## 2026-09-14 — Organiza 0.2, lançamentos planejados e carteira consolidada

- Contas e seletores de transação passaram a usar os ícones locais fornecidos para Nubank, Inter, Caixa, Itaú, Banco do Brasil, Bradesco e Santander.
- Categorias e subcategorias agora são entidades persistidas; o usuário pode criá-las sem sair do formulário e reutilizá-las em orçamentos e assinaturas.
- Alimentação ganhou Mercado, Restaurantes, Delivery, Padaria, Açougue, Feira, Bar e bebidas e Cafeterias.
- Lançamentos podem ser únicos, recorrentes ou parcelados. Parcelas preservam exatamente o total informado e ocorrências futuras nascem pendentes.
- Saldo, totais mensais e consumo de orçamento consideram somente lançamentos efetivados; o histórico permite alternar pago/pendente.
- Investimentos ganharam carteira consolidada, gráfico animado de alocação, exclusão de posições e painel de renda fixa por tipo, emissor e vencimento.
- O schema local passou para a versão 8, com migração incremental e novos testes de regressão.

## 2026-09-11 — Identidade final, mapa anual e Metas

- Tema claro ganhou contraste mais preciso, superfícies com profundidade sutil e componentes mais legíveis.
- Ícones de instituições receberam formas, cores e acabamentos próprios sem armazenar nem depender de imagens externas.
- Cartão de crédito ganhou composição premium, chip detalhado e identificação de bandeira; parcelas agora entram na fatura correta e reservam apenas o saldo ainda devido no limite.
- Relatórios receberam gráficos de linha e barras animados e um mapa anual com todos os dias do ano, despesas registradas e cobranças recorrentes.
- Metas financeiras passaram a aceitar objetivo, valor inicial, prazo opcional, tipo visual, aportes, conclusão e exclusão.
- Lançamentos agora persistem corretamente subcategoria e data escolhida; receitas ganharam categorias específicas.
- O schema local passou para a versão 7 e o executável recebeu uma identidade visual própria.

## 2026-09-11 — Organiza 1.1, centro financeiro integrado

- Dashboard passou a conectar orçamento, assinaturas, economia, contas e movimentações no mesmo contexto.
- Movimentações ganharam busca, filtros por tipo e exclusão com confirmação.
- Orçamentos e assinaturas ganharam exclusão segura sem apagar lançamentos históricos.
- Planejamento salarial agora mantém 100% da renda distribuída e persiste a preferência no schema 6.
- A suíte ganhou regressões para proteção de contas e persistência da distribuição salarial.

## 2026-09-11 — Fluxo financeiro, assinaturas e planejamento

- Histórico de Movimentações ganhou resumo de entradas, saídas e resultado do mês.
- Contas podem ser adicionadas e excluídas com confirmação; contas com lançamentos ficam protegidas.
- Assinaturas recorrentes passaram a ter cadastro local por valor, dia e categoria, com roadmap de cobranças.
- Relatórios ganharam gastos e receitas por categoria e calendário de gastos para as próximas semanas.
- Categorias foram ampliadas com subcategorias e o Planejamento passou a exibir e distribuir o salário identificado pelas receitas.

## 2026-09-10 — baseline inicial

**Objetivo:** criar o repositório inicial do Organiza para Windows, local e offline.

**Arquivos modificados:** estrutura Flutter, domínio financeiro, SQLite, repositório local, interface desktop, backup JSON, testes e documentação.

**Comportamento anterior:** não existia projeto neste diretório.

**Comportamento novo:** contas, lançamentos, transferências e tarefas persistem em SQLite; dashboard e atalhos foram incluídos.

**Testes adicionados/alterados:** `test/financial_rules_test.dart` e plano de fluxo em `integration_test/first_use_flow_test.dart`.

**Riscos de regressão:** toolchain não disponível para validar compilação; módulos de cartão, orçamento, investimento, metas, hidratação e relatórios ainda não existem.

**Resultado final:** fonte preparada para `flutter pub get`, análise, testes e build em máquina Windows com Flutter instalado.

## 2026-09-10 — UI/UX financeira e início de Cartões

**Objetivo:** aproximar a interface de produtos financeiros SaaS sóbrios e iniciar o módulo de cartões com persistência real.

**Arquivos modificados:** tema, shell, dashboard, páginas básicas, diálogos, domínio, banco, repositório, store, testes, README e documentação técnica.

**Comportamento anterior:** dashboard básico, Cartões sem conteúdo e busca sem resultados.

**Comportamento novo:** tema midnight-finance, dashboard mais denso, busca agrupada, cadastro de cartões, compras, ciclo atual, fatura aberta e limite disponível. O schema passou de 1 para 2 por migração incremental.

**Testes adicionados/alterados:** regras de cartão, migração 1 → 2 e fluxo Windows em 1366×768 com captura visual.

**Erros encontrados:** flex em altura ilimitada, overflow do resumo de cartão e captura nativa indisponível no Windows; todos diagnosticados, corrigidos e registrados.

**Riscos de regressão:** futura distribuição de parcelas e pagamento de fatura devem preservar o cálculo do ciclo e a migração dos dados existentes.

**Resultado final:** análise limpa, 9 testes unitários/widget, 1 integração Windows e build release aprovados.

## 2026-09-10 — refinamento SaaS premium

**Objetivo:** tornar a experiência mais moderna e próxima da precisão visual de produtos Apple, preservando a identidade financeira e local-first do Organiza.

**Arquivos modificados:** tema, shell principal, sidebar, topbar, componentes compartilhados, dashboard e página de Cartões.

**Comportamento anterior:** superfícies ocupavam toda a janela, os controles tinham aparência mais utilitária e os painéis usavam cantos menores.

**Comportamento novo:** janela com superfícies flutuantes, bordas de 20–24 px, contraste mais controlado, busca integrada, navegação com estado local visível e cartões com profundidade sutil. Não foram adicionados botões decorativos ou ações sem funcionamento.

**Testes adicionados/alterados:** o mesmo fluxo de integração foi reutilizado como contrato visual em 1366×768.

**Erro encontrado:** o aumento do espaçamento interno causou overflow de 2 px no resumo do cartão; a altura responsiva do bloco foi corrigida antes da aprovação.

**Riscos de regressão:** alterações futuras no espaçamento do painel de ciclo devem continuar sendo verificadas na resolução mínima testada.

**Resultado final:** análise limpa, 9 testes unitários/widget e 1 integração Windows aprovados; capturas revisadas visualmente e build release regenerado.

## 2026-09-10 — redução de ruído visual

**Objetivo:** remover padrões genéricos de dashboards gerados e dar ao Organiza uma hierarquia mais específica, contida e funcional.

**Arquivos modificados:** tema, navegação, componentes compartilhados, dashboard, Cartões, formatação monetária e testes de interface.

**Comportamento anterior:** quatro métricas repetiam o mesmo card, o fluxo mensal duplicava informações, chips e caixas internas adicionavam contornos, e o lime aparecia em elementos secundários.

**Comportamento novo:** saldo e movimento mensal têm composições próprias; informações repetidas foram removidas; o lime ficou reservado à ação principal e ao estado ativo; abas de cartões usam sublinhado; cartão físico respeita proporção realista; valores em BRL recebem separador de milhar.

**Testes adicionados/alterados:** cobertura de formatação para `R$ 1.234.567,89` e atualização das asserções do fluxo visual.

**Riscos de regressão:** manter a proporção do cartão e verificar textos financeiros longos quando os valores crescerem.

**Resultado final:** análise, testes e fluxo integrado aprovados em 1366×768, com revisão das duas capturas principais.

## 2026-09-11 — bancos, investimentos e relatórios

**Objetivo:** identificar visualmente as contas, ativar a carteira de investimentos e aplicar a atualização de design por blocos: sidebar escura, dashboard claro e análise visual útil.

**Arquivos modificados:** domínio, migração SQLite, repositório, store, diálogos, shell, páginas de investimentos e relatórios, exportação CSV, testes, tema e documentação.

**Comportamento anterior:** contas usavam um único ícone genérico; Investimentos e Relatórios eram áreas planejadas sem persistência ou interação.

**Comportamento novo:** cada conta pode selecionar banco genérico, Nubank, Inter, Caixa, Itaú, Bradesco ou Santander; investimentos locais calculam patrimônio, resultado, rentabilidade e alocação; Relatórios filtram 3, 6 ou 12 meses, mostram evolução, comparação e ranking, e exportam transações em CSV local.

**Migração:** o schema 3 adiciona `institution` a contas e cria `investments`, preservando dados dos schemas 1 e 2.

**Erros encontrados:** o gráfico de barras de Relatórios recebeu `Expanded` sem altura definida; foi corrigido com área de gráfico limitada e documentado em ERR-005.

**Resultado final:** análise limpa, 11 testes unitários/widget e fluxo integrado Windows aprovado em 1366×768 pelas cinco áreas financeiras principais.
## 2026-09-11 — Animações, tela cheia e início de Orçamentos

- Adicionado `window_manager` com janela inicial confortável, controle de tela cheia no topo e atalho F11.
- Navegação entre módulos ganhou transição suave e barras de progresso com entrada animada.
- Orçamentos mensais por categoria persistidos no schema 4; transações agora registram categoria e o consumo é calculado localmente.
- Criada tela de Orçamentos com resumo de limite/utilizado/disponível, progresso por categoria e estado vazio orientado à ação.
- Integração Windows passou a capturar também o módulo de Orçamentos.
