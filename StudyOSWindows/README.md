# StudyOS Windows

Aplicativo local-first para estudos, inspirado na experiência visual do Organiza. Esta primeira base contém a shell React/TypeScript, navegação por hash, dashboard, sessão de foco e páginas preparadas para migração incremental das funções do StudyOS legado.

## Requisitos

- Node.js 20 ou superior
- Rust e Tauri 2 serão adicionados na etapa de empacotamento Windows

## Desenvolvimento

```powershell
npm.cmd install
npm.cmd run dev
```

## Build

```powershell
npm.cmd run build
```

A fonte de verdade dos dados será SQLite no diretório de dados local do aplicativo, fora do instalador. O caminho exato e a migração JSON serão implementados na próxima etapa; nenhum dado pessoal ou backup é versionado neste repositório.
