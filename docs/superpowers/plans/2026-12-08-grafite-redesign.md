# Redesign Grafite: plano de implementação

> **Para agentes:** sub-skill obrigatória: superpowers:executing-plans. Os passos usam checkbox (`- [ ]`).

**Objetivo:** aplicar o visual "Grafite" das referências em todo o app, com três temas mais o Automático, e adicionar movimento.

**Arquitetura:**
- Os tokens e os temas ficam em `organiza_theme.dart`.
- A Aparência ganha um seletor com miniaturas.
- Os primitivos de movimento ficam em `motion.dart`, usados nas telas.
- Depois vem uma passada tela por tela, conferida pelo tour.

**Stack:** Flutter (Material 3), com `flutter_test` para os goldens e o tour.

**Spec:** `docs/superpowers/specs/2026-12-08-grafite-redesign-design.md`

## Restrições globais

- Textos em pt-BR. Sem rede, sem fontes baixadas.
- Contraste do texto ≥ 4,5:1. Nada estoura com a fonte em 200% nem em 390×844.
- Nenhuma animação passa de 300 ms. Com `MediaQuery.disableAnimations`, as animações vão a duração zero ou mostram o estado final.
- Nada muda nos dados nem no schema.

## Foco de revisão

1. A fonte em 200% em pílulas e abas não pode cortar o texto. Coberto pelos testes de 200% existentes.
2. Com "Animações" desligada, os valores aparecem finais na hora (sem contar). Teste em `motion_test.dart`.
3. O tema Dourado precisa manter o texto legível. Teste de contraste em `theme_test.dart`.
4. A preferência antiga `system` precisa continuar válida. Teste no store.
5. Os testes que procuram texto não podem quebrar por causa do `CountUpText`. Ele precisa renderizar o texto final quando não há animação, e em teste após `pumpAndSettle`.

---

### Tarefa 1: Tema Grafite e Dourado

**Arquivos:**
- Modificar: `lib/presentation/organiza_theme.dart`
- Modificar: `lib/application/organiza_store.dart`, para aceitar `gold`.
- Modificar: `lib/presentation/organiza_app.dart`, para mapear a preferência em `ThemeMode` e no tema.
- Teste: `test/unit/theme_test.dart`

**Interfaces:**
- `OrganizaTheme.gold([accent])`.
- `OrganizaTheme.themeFor(String pref, String accent) -> (ThemeMode, ThemeData light, ThemeData dark)`.
- `OrganizaTheme.mono`, um `TextStyle` com `fontFamily` `Cascadia Mono` e fallback `Consolas` e `monospace`.

**Passos:**
- [ ] Teste: o contraste de `onSurface` sobre `surface` e sobre a cor do card é ≥ 4,5 nos três temas.
- [ ] Teste: `saveThemePreference('gold')` funciona e `'foo'` lança erro.
- [ ] Implementar a paleta Grafite e os componentes: pílulas, `FilledButton` claro, cards com hairline e cantos de 20 px.

### Tarefa 2: Aparência com miniaturas

**Arquivos:**
- Modificar: `lib/presentation/basic_pages.dart` (SettingsPage).
- Teste: `test/widget/appearance_test.dart`

**Passos:**
- [ ] Criar o `_ThemePreview`, com as chaves `theme-option-dark|light|gold|system`.
- [ ] Teste: tocar em `theme-option-gold` chama `onThemeChanged('gold')`.

### Tarefa 3: Movimento

**Arquivos:**
- Criar: `lib/presentation/motion.dart`
- Teste: `test/widget/motion_test.dart`

**Interfaces:**
- `FadeSlideIn(child, {delay})`
- `staggered(List<Widget>) -> List<Widget>`
- `CountUpText(cents, {format, style})`
- `AnimatedBar(value, color)`
- `HoverGlow(child)`

**Passos:**
- [ ] Teste: com `disableAnimations`, o `CountUpText` mostra o valor final no primeiro frame.
- [ ] Implementar, aplicar no shell (troca de página) e na Visão geral (cascata, hero contando, barras).

### Tarefa 4: Passada por tela e verificação

- [ ] Gerar o tour, revisar as 11 telas nos temas escuro e claro e ajustar as cores fixas.
- [ ] Atualizar os goldens, rodar `flutter analyze` e `flutter test`.
- [ ] Atualizar o `change_log` e gerar o build e o instalador.
