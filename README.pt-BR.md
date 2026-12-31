# WashMyMac

[![CI](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml/badge.svg)](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black.svg)](#requisitos)

[English](README.md) | **Português (BR)**

Clone nativo do CleanMyMac em **SwiftUI + Swift**, focado em liberar espaço em disco com segurança — com suporte completo a **Inglês (`en`)** e **Português (`pt-BR`)**.

## Funcionalidades

- **Smart Scan (Dashboard)**: Visão geral de espaço em disco e varredura unificada de todos os módulos com animação de esponja e bolhas em 60fps.
- **Caches & Lixo**: Varre `~/Library/Caches`, caches de navegadores (Chrome, Brave, Edge, Arc, Firefox, Safari — sem tocar em cookies/senhas), `~/Library/Logs`, relatórios de falha e caches de desenvolvimento (Xcode DerivedData, SwiftPM, Homebrew, npm, Yarn, CocoaPods, Gradle, Cargo), com etiquetas explicadas (`Seguro` / `Atenção`).
- **Desinstalador & Apps Não Usados**: Lista aplicativos em `/Applications` e `~/Applications` com data do último uso (Spotlight `kMDItemLastUsedDate`), filtros de inatividade (`+30d`, `+60d`, `+90d`) e remoção completa junto com dados associados (`Application Support`, `Caches`, `Preferences`, `Containers`, `Saved Application State`, `Logs`, `HTTPStorages`, `WebKit`, `LaunchAgents`).
- **Restos de Apps Desinstalados**: Detecta arquivos e pastas órfãs em `~/Library` sem app correspondente instalado, protegendo itens da Apple e serviços críticos do macOS.
- **Detector de Arquivos Duplicados (SHA-256 em 3 estágios)**: Pipeline **tamanho exato → hash parcial 4 KB início/fim → SHA-256 completo**, com seletor direto **Manter / Apagar** por cópia e seletor triplo por grupo (**Manter todos | Manter 1 | Apagar todos**).
- **Limpador de Downloads**: Encontra instaladores antigos (`.dmg`, `.pkg`, `.mpkg`, `.iso`, `.xip`, `.app`, `.exe`, `.msi`), compactados velhos (`.zip`, `.rar`, `.7z`, `.tar`, `.gz`) e arquivos grandes em `~/Downloads` com filtros de tamanho e idade.
- **Limpeza Dev & Agentes IA**: Libera gigabytes removendo:
  - **Worktrees de agentes de IA** deixados por Claude Code (`~/.claude/worktrees`, `<repo>/.claude/worktrees`), Cursor, Codex, Antigravity e pastas `*-worktrees/*`
  - **Build outputs regeneráveis**: `node_modules`, `.build` (SwiftPM), `target` (Rust/Cargo), `DerivedData`, `.next`, `.nuxt`, `.svelte-kit`, `.turbo`, `.gradle`, `Pods`, `.dart_tool`, `__pycache__`
  - **Ambientes virtuais Python**: `.venv`, `venv`, `.virtualenv`
  - **Caches de ferramentas de dev**: navegadores Playwright/Puppeteer, `uv`, `pip`, `pnpm`, `bun`, `pre-commit`
  - **Docker** (Docker Desktop, OrbStack, Colima): volumes não usados (`LINKS == 0`), Docker Build Cache, imagens *dangling* e containers parados
- **Limpeza de Tela & Teclado**: Página explicativa + modo tela totalmente preta em todos os monitores com bloqueio de teclado e desbloqueio estilo *slide to unlock* do iOS clássico.
- **Histórico & Logs**: Registro persistente de tudo que foi desinstalado/apagado (com tamanhos e eventuais erros), com exportação em `.log` e `.json`.
- **Configurações**: Troca de idioma em tempo real (`Automático`, `English`, `Português`), guia de permissões de Acesso Total ao Disco e preferências de varredura.

## Instalação (Release `.dmg`)

1. Baixe o `WashMyMac-*.dmg` mais recente na página de [Releases](https://github.com/wseabra/washMyMac/releases).
2. Abra o `.dmg` e arraste **WashMyMac.app** para a pasta **Applications**.
3. Como o app usa assinatura *ad-hoc* (não notarizado na Apple Developer Store), o macOS pode exibir *"WashMyMac está danificado e não pode ser aberto"* ao baixar pelo navegador por causa da quarentena do Gatekeeper. Para liberar na primeira vez, execute no Terminal:
   ```bash
   xattr -cr /Applications/WashMyMac.app
   ```
   Depois abra o **WashMyMac** normalmente.
4. Para varredura completa de caches do Safari/Mail e restos protegidos, conceda **Acesso Total ao Disco** seguindo o guia integrado na aba **Configurações**.

## Requisitos

- **macOS 14+** (Sonoma ou superior)
- **Swift 6 / Xcode Command Line Tools** (para compilar a partir do código-fonte)

## Desenvolvimento e Build

```bash
make test     # Rodar todos os testes unitários
make app      # Compilar e assinar (ad-hoc) ./build/WashMyMac.app
make dmg      # Gerar ./build/WashMyMac-1.2.0.dmg
make run      # Compilar e abrir ./build/WashMyMac.app
make install  # Instalar direto em /Applications/WashMyMac.app (sem quarentena)
```

## Licença

Distribuído sob a licença **Apache 2.0**. Veja [LICENSE](LICENSE) para mais detalhes.
