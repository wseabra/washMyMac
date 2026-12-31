# WashMyMac

[![CI](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml/badge.svg)](https://github.com/wseabra/washMyMac/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black.svg)](#requirements)

**English** | [Português (BR)](README.pt-BR.md)

A native macOS disk cleaner built in **SwiftUI + Swift**, inspired by CleanMyMac — focused on reclaiming disk space safely with full support for **English (`en`)** and **Portuguese (`pt-BR`)**.

## Features

- **Smart Scan (Dashboard)**: Live disk usage overview and unified scan across every module, with a 60fps animated Mac + sponge & soap bubbles progress overlay.
- **Caches & Junk**: Scans `~/Library/Caches`, browser caches (Chrome, Brave, Edge, Arc, Firefox, Safari — never touching cookies or passwords), `~/Library/Logs`, diagnostic crash reports, and developer caches (Xcode DerivedData, SwiftPM, Homebrew, npm, Yarn, CocoaPods, Gradle, Cargo), with interactive `Safe` / `Caution` labels.
- **Uninstaller & Unused Apps**: Lists apps in `/Applications` and `~/Applications` with Spotlight last-used dates (`kMDItemLastUsedDate`), inactivity filters (`+30d`, `+60d`, `+90d`), and full removal of associated files (`Application Support`, `Caches`, `Preferences`, `Containers`, `Saved Application State`, `Logs`, `HTTPStorages`, `WebKit`, `LaunchAgents`).
- **App Leftovers**: Detects orphaned files and folders in `~/Library` left behind by uninstalled apps, with strict allowlists protecting Apple and essential macOS services.
- **Duplicate Finder (3-Stage SHA-256)**: Fast **exact size → partial 4 KB head/tail hash → full streaming SHA-256** verification, featuring a per-copy **Keep / Delete** selector and a compact triple group toggle (**Keep all | Keep 1 | Delete all**).
- **Downloads Cleaner**: Finds old installers (`.dmg`, `.pkg`, `.mpkg`, `.iso`, `.xip`, `.app`, `.exe`, `.msi`), old archives (`.zip`, `.rar`, `.7z`, `.tar`, `.gz`), and large files in `~/Downloads` with configurable size and age filters.
- **Dev & AI Agent Cleanup**: Reclaims gigabytes from:
  - **AI coding agent worktrees** left by Claude Code (`~/.claude/worktrees`, `<repo>/.claude/worktrees`), Cursor, Codex, Antigravity, and `*-worktrees/*` folders
  - **Regenerable build outputs**: `node_modules`, `.build` (SwiftPM), `target` (Rust/Cargo), `DerivedData`, `.next`, `.nuxt`, `.svelte-kit`, `.turbo`, `.gradle`, `Pods`, `.dart_tool`, `__pycache__`
  - **Python virtual environments**: `.venv`, `venv`, `.virtualenv`
  - **Developer tool caches**: Playwright/Puppeteer browsers, `uv`, `pip`, `pnpm`, `bun`, `pre-commit`
  - **Docker** (Docker Desktop, OrbStack, Colima): unused volumes (`LINKS == 0`), Docker Build Cache, dangling images, and stopped containers
- **Screen & Keyboard Cleaner**: Dedicated explanation screen + fullscreen pure-black blackout across all connected displays with keyboard lock and a classic iOS-style **slide-to-unlock** control.
- **Activity Log & Export**: Persistent history of every uninstalled app and deleted file (with sizes and any errors), exportable anytime as `.log` or `.json`.
- **Settings**: Instant language switching (`Auto`, `English`, `Português`), built-in Full Disk Access guide, and default scan preferences.

## Installation (DMG Release)

1. Download the latest `WashMyMac-*.dmg` from the [GitHub Releases](https://github.com/wseabra/washMyMac/releases) page.
2. Open the `.dmg` and drag **WashMyMac.app** into **Applications**.
3. Because the app is ad-hoc signed (not notarized with a paid Apple Developer ID), macOS Gatekeeper may show *"WashMyMac is damaged and can't be opened"* when downloaded via a browser. Clear the quarantine attribute once before first launch:
   ```bash
   xattr -cr /Applications/WashMyMac.app
   ```
   Then open **WashMyMac** normally.
4. For complete scanning of Safari/Mail caches and protected `~/Library` folders, grant **Full Disk Access** using the step-by-step guide inside **Settings**.

## Requirements

- **macOS 14+** (Sonoma or newer)
- **Swift 6 / Xcode Command Line Tools** (for building from source)

## Build from Source

```bash
make test     # Run all unit tests
make app      # Build & ad-hoc sign ./build/WashMyMac.app
make dmg      # Package ./build/WashMyMac-1.2.0.dmg
make run      # Build & launch ./build/WashMyMac.app
make install  # Install directly to /Applications/WashMyMac.app (no browser quarantine)
```

## License

Licensed under the **Apache License 2.0**. See [LICENSE](LICENSE) for details.
