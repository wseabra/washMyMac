# WashMyMac

[![CI](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml/badge.svg)](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

Clone nativo do CleanMyMac em **SwiftUI + Swift**, focado em liberar espaço em disco e manter seu Mac limpo — com suporte completo a **Português (`pt-BR`)** e **Inglês (`en`)**.

## Funcionalidades

- **Smart Scan (Dashboard)**: Visão geral de espaço em disco e varredura unificada de todos os módulos com animação de esponja e bolhas em 60fps.
- **Caches & Lixo**: Varre `~/Library/Caches`, caches de navegadores (Chrome, Brave, Edge, Arc, Firefox, Safari — sem tocar em cookies/senhas), `~/Library/Logs`, relatórios de falha e caches de desenvolvimento (Xcode DerivedData, SwiftPM, Homebrew, npm, Yarn, CocoaPods, Gradle, Cargo), com etiquetas explicadas (`Seguro` / `Atenção`).
- **Desinstalador & Apps Não Usados**: Lista aplicativos em `/Applications` e `~/Applications` com data do último uso (Spotlight `kMDItemLastUsedDate`), filtros de inatividade (+30d / +60d / +90d) e remoção completa junto com dados associados (`Application Support`, `Caches`, `Preferences`, `Containers`, `Saved Application State`, `Logs`, `LaunchAgents`).
- **Restos de Apps Desinstalados**: Detecta arquivos e pastas órfãs em `~/Library` sem app correspondente instalado, protegendo itens da Apple e serviços críticos do macOS.
- **Detector de Arquivos Duplicados**: Pipeline em 3 estágios (**tamanho exato → hash parcial 4 KB início/fim → SHA-256 completo**), com seletor direto **Manter / Apagar** por arquivo e seletor triplo por grupo (**Manter todos | Manter 1 | Apagar todos**).
- **Limpeza de Tela & Teclado**: Tela totalmente preta em todos os monitores + bloqueio de teclado para limpeza física segura, com desbloqueio por deslize estilo iOS clássico.
- **Histórico & Logs**: Registro persistente de tudo que foi desinstalado/apagado com tamanhos e eventuais erros, com exportação em `.log` e `.json`.
- **Configurações**: Troca de idioma em tempo real (`Auto`, `English`, `Português`), guia de permissões de Acesso Total ao Disco e preferências de varredura.

## Instalação (Release `.dmg`)

1. Baixe o arquivo `WashMyMac-1.0.0.dmg` na página de **Releases**.
2. Abra o `.dmg` e arraste **WashMyMac.app** para a pasta **Applications**.
3. Como o app usa assinatura *ad-hoc* (não notarizado na Apple Developer Store), o macOS pode exibir *"WashMyMac está danificado e não pode ser aberto"* ao baixar pelo navegador por causa da quarentena do Gatekeeper. Para liberar na primeira vez, execute no Terminal:
   ```bash
   xattr -cr /Applications/WashMyMac.app
   ```
   Depois abra o app normalmente!
4. Para varredura completa de caches do Safari/Mail e restos protegidos, conceda **Acesso Total ao Disco** seguindo o guia integrado na aba **Configurações**.

## Desenvolvimento e Build

Requisitos: **macOS 14+** (Sonoma ou superior) e **Swift 6 / Xcode Command Line Tools**.

```bash
make test     # Rodar testes unitários
make app      # Compilar e assinar (ad-hoc) ./build/WashMyMac.app
make dmg      # Gerar ./build/WashMyMac-1.0.1.dmg
make run      # Compilar e abrir ./build/WashMyMac.app
make install  # Instalar direto em /Applications/WashMyMac.app (sem quarentena)
```

## Licença

Distribuído sob a licença **Apache 2.0**. Veja [LICENSE](LICENSE) para mais detalhes.
