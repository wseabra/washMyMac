# WashMyMac

Clone nativo do CleanMyMac em **SwiftUI + Swift**, focado em liberar espaço em disco no macOS:

- **Smart Scan (Dashboard)**: Visão geral de uso de disco e varredura unificada dos 4 módulos.
- **Caches & Lixo**: Varre `~/Library/Caches`, caches de navegadores (Chrome, Brave, Edge, Arc, Firefox, Safari), `~/Library/Logs`, relatórios de falha e caches de desenvolvimento (Xcode DerivedData, SwiftPM, Homebrew, npm, Yarn, CocoaPods, Gradle, Cargo).
- **Desinstalador & Apps Não Usados**: Lista aplicativos em `/Applications` e `~/Applications` com data do último uso (Spotlight `kMDItemLastUsedDate`), filtros de inatividade (+30d / +60d / +90d) e remoção completa junto com dados associados (`Application Support`, `Caches`, `Preferences`, `Containers`, `Saved Application State`, `Logs`, `LaunchAgents`).
- **Restos de Apps Desinstalados**: Detecta arquivos e pastas órfãs em `~/Library` que não correspondem a nenhum app instalado, protegendo itens da Apple e serviços críticos do macOS.
- **Detector de Arquivos Duplicados**: Pipeline em 3 estágios (**tamanho exato → hash parcial 4 KB início/fim → SHA-256 completo**) com proteção para garantir que pelo menos 1 cópia original de cada grupo nunca seja removida.
- **Exclusão Permanente Segura**: Tela de revisão com lista completa de caminhos e confirmação explícita antes de apagar definitivamente, com guardrails que bloqueiam diretórios protegidos do sistema.

## Requisitos

- macOS 14+ (Sonoma ou superior)
- Swift 6 / Xcode Command Line Tools

## Como executar

```bash
# Rodar testes unitários
swift test

# Executar direto via SwiftPM
swift run WashMyMac

# Gerar o aplicativo WashMyMac.app em build/WashMyMac.app
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open build/WashMyMac.app
```

> **Dica (Acesso Total ao Disco):** Para que o WashMyMac consiga inspecionar caches do Safari e todos os diretórios protegidos em `~/Library`, adicione `build/WashMyMac.app` em **Ajustes do Sistema → Privacidade e Segurança → Acesso Total ao Disco**.
