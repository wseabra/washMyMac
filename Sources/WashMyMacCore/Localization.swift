import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system = "system"
    case english = "en"
    case portuguese = "pt"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "Auto"
        case .english: return "English"
        case .portuguese: return "Português"
        }
    }

    public var resolvedCode: String {
        switch self {
        case .english: return "en"
        case .portuguese: return "pt"
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return preferred.hasPrefix("pt") ? "pt" : "en"
        }
    }

    public var locale: Locale {
        Locale(identifier: resolvedCode == "pt" ? "pt_BR" : "en_US")
    }
}

public enum L10n {
    public static func t(_ key: String, lang: AppLanguage) -> String {
        let code = lang.resolvedCode
        if code == "pt", let pt = ptStrings[key] {
            return pt
        }
        return enStrings[key] ?? ptStrings[key] ?? key
    }

    public static func f(_ key: String, lang: AppLanguage, _ args: CVarArg...) -> String {
        let format = t(key, lang: lang)
        return String(format: format, locale: lang.locale, arguments: args)
    }

    // MARK: - English

    private static let enStrings: [String: String] = [
        // App & Sidebar
        "app.tagline": "Disk Cleaner",
        "nav.dashboard": "Smart Scan",
        "nav.caches": "Caches & Junk",
        "nav.uninstaller": "Uninstaller",
        "nav.leftovers": "App Leftovers",
        "nav.duplicates": "Duplicates",
        "nav.activityLog": "Activity Log",
        "nav.screenCleaner": "Screen & Keyboard",
        "nav.settings": "Settings",
        "nav.dashboard.sub": "Overview and full scan of your Mac",
        "nav.caches.sub": "User caches, browsers, logs, and developer tools",
        "nav.uninstaller.sub": "Remove unused apps along with all associated data",
        "nav.leftovers.sub": "Orphaned files left behind by uninstalled apps",
        "nav.duplicates.sub": "Identical files verified with full SHA-256 hashing",
        "nav.activityLog.sub": "History of uninstalled apps and deleted files with log export",
        "nav.screenCleaner.sub": "Black out your display and lock the keyboard for safe physical cleaning",
        "nav.settings.sub": "Language, macOS permissions, and scan preferences",
        "sidebar.freedSession": "Freed this session",
        "sidebar.free": "Free: %@",
        "sidebar.language": "Language",
        "sidebar.permissions": "Permissions",
        "sidebar.screenCleaner": "Screen & Keyboard",
        "screenCleaner.slideToUnlock": "slide to unlock",
        "screenCleaner.hint": "Screen dark & keyboard locked — clean safely",
        "screenCleaner.button": "Clean Screen & Keyboard",
        "screenCleaner.page.title": "Screen & Keyboard Cleaner",
        "screenCleaner.page.desc": "Safely wipe down your Mac's display and physical keyboard without triggering accidental keystrokes or shortcuts.",
        "screenCleaner.card1.title": "Pure Black Display",
        "screenCleaner.card1.desc": "Turns all connected screens completely black so dust, smudges, and fingerprints are easy to spot.",
        "screenCleaner.card2.title": "Keyboard Lock",
        "screenCleaner.card2.desc": "Blocks typing, Escape, Command+Q, Command+Tab, and hides the Dock and menu bar while you clean.",
        "screenCleaner.card3.title": "Slide to Unlock",
        "screenCleaner.card3.desc": "To exit at any time, drag the semi-transparent circle from left to right at the bottom of the screen.",
        "screenCleaner.startBtn": "Activate Screen & Keyboard Lock",
        "screenCleaner.tip": "Tip: Use a soft, slightly damp microfiber cloth. Never spray liquid directly onto the screen or keyboard.",

        // Banners & Permissions
        "banner.fda.text": "Grant Full Disk Access in System Settings to scan Safari caches, Mail, and all app leftovers.",
        "banner.fda.howTo": "How to Grant Access",
        "banner.fda.openSettings": "Open Settings",
        "banner.report.summary": "Cleanup complete: %@ freed (%d item(s) removed).",
        "banner.report.errorsShort": "%d item(s) could not be removed.",
        "banner.report.viewErrors": "View All Errors (%d)",
        "banner.report.viewLog": "View Log",

        // Permissions Guide Sheet
        "perm.title": "How to Grant Access Permissions",
        "perm.subtitle": "macOS protects certain folders (Safari, Mail, Containers, and some /Applications bundles) until you explicitly grant Full Disk Access to WashMyMac.",
        "perm.status.granted": "Full Disk Access appears to be enabled.",
        "perm.status.missing": "Full Disk Access is not enabled yet.",
        "perm.step1.title": "1. Open Privacy & Security Settings",
        "perm.step1.desc": "Click \"Open Full Disk Access Settings\" below (or go to System Settings → Privacy & Security → Full Disk Access).",
        "perm.step2.title": "2. Add WashMyMac.app to the list",
        "perm.step2.desc": "Click the \"+\" button at the bottom of the list (or drag WashMyMac.app directly from Finder into the list) and authenticate with Touch ID or your Mac password.",
        "perm.step3.title": "3. Enable the toggle and reopen",
        "perm.step3.desc": "Turn on the switch next to WashMyMac. macOS will ask to quit and reopen the app so the new permission takes effect.",
        "perm.note.title": "About protected apps & system files",
        "perm.note.desc": "Apps protected by System Integrity Protection (SIP) or owned by root/another user in /Applications may still require administrator privileges or cannot be removed by design.",
        "perm.btn.openSettings": "Open Full Disk Access Settings",
        "perm.btn.revealApp": "Show WashMyMac.app in Finder",
        "perm.btn.recheck": "Re-check Status",
        "perm.btn.close": "Done",

        // Deletion Report / Errors Sheet
        "errors.title": "Cleanup Report & Errors",
        "errors.freed": "Freed: %@ (%d removed)",
        "errors.failedCount": "%d item(s) failed to delete",
        "errors.permissionHint": "Some items failed due to macOS permissions. Grant Full Disk Access or check folder ownership.",
        "errors.btn.permissionsGuide": "How to Grant Access",
        "errors.btn.copy": "Copy Error List",
        "errors.btn.copied": "Copied!",
        "errors.btn.close": "Close",

        // Confirm Permanent Deletion Sheet
        "confirm.warning": "This action is irreversible (permanent direct deletion, bypassing Trash). Review the paths below:",
        "confirm.estimated": "Estimated space to free: %@",
        "confirm.cancel": "Cancel",
        "confirm.delete": "Delete Permanently",
        "confirm.caches.title": "Permanently delete %d cache item(s)?",
        "confirm.caches.sub": "These files will be permanently erased from disk without going to the Trash.",
        "confirm.apps.title": "Permanently uninstall %d app(s)?",
        "confirm.apps.sub": "Will permanently delete: %@ and all associated data (%d paths).",
        "confirm.leftovers.title": "Permanently delete %d leftover item(s)?",
        "confirm.leftovers.sub": "These orphaned files will be permanently erased from disk.",
        "confirm.duplicates.title": "Permanently delete %d duplicate file(s)?",
        "confirm.duplicates.sub": "Selected copies will be permanently erased from disk.",
        "confirm.duplicates.subAllDeletedWarning": "Warning: %d group(s) have ALL copies marked for deletion. Selected files will be permanently erased.",

        // Badges & Legend
        "badge.safe": "Safe",
        "badge.safe.desc": "Temporary cache or log that apps automatically recreate when needed. Safe to delete.",
        "badge.caution": "Caution",
        "badge.caution.desc": "System/Apple cache or build cache (e.g., Gradle/Cargo). Deleting is safe, but tools may need to re-download or rebuild data.",
        "badge.highConfidence": "High confidence",
        "badge.highConfidence.desc": "Matches a reverse-DNS bundle ID (e.g., com.vendor.app) or .savedState with no corresponding app installed on this Mac.",
        "badge.review": "Review",
        "badge.review.desc": "Folder name does not match an installed app, but lacks a reverse-DNS identifier. Verify before deleting in case it belongs to a CLI tool or plugin.",
        "badge.unused90": "Unused +90d",
        "badge.unused90.desc": "This app has not been opened in over 90 days (or has no recorded last-used date in Spotlight).",
        "badge.keep": "Keep",
        "badge.keep.desc": "This copy will be preserved on disk.",
        "badge.remove": "Remove",
        "badge.remove.desc": "This duplicate copy is marked for permanent deletion.",
        "legend.title": "What do these labels mean?",
        "legend.button": "Labels",

        // Dashboard
        "dash.free": "Free",
        "dash.title": "Smart Scan",
        "dash.desc": "Analyze caches, unused apps, leftovers from uninstalled apps, and duplicate files in a single scan.",
        "dash.reclaimable": "Potential space to free: %@",
        "dash.start": "Start Smart Scan",
        "dash.cancel": "Cancel",
        "dash.caches.detail": "%d items found",
        "dash.apps.detail": "%d unused (+90d) of %d",
        "dash.leftovers.detail": "%d orphaned items detected",
        "dash.duplicates.detail": "%d duplicate groups",

        // Caches
        "caches.title": "Caches & Junk",
        "caches.desc": "Remove temporary app caches, browser caches, logs, and developer build caches.",
        "caches.includeDev": "Include dev caches",
        "caches.scan": "Scan Caches",
        "caches.scanning": "Scanning…",
        "caches.all": "All",
        "caches.cat.userCaches": "User Caches",
        "caches.cat.browserCaches": "Browser Caches",
        "caches.cat.logs": "App Logs",
        "caches.cat.developerCaches": "Developer Caches",
        "caches.cat.temporaryFiles": "Temporary Files",
        "caches.empty.title": "No caches listed yet",
        "caches.empty.desc": "Click \"Scan Caches\" to find temporary files and safe-to-remove caches.",
        "caches.selectSafe": "Select Safe",
        "caches.clearSelection": "Clear Selection",
        "caches.selected": "Selected: %@",
        "caches.itemsCount": "%d items",
        "caches.cleanBtn": "Clean Permanently",

        // Uninstaller
        "apps.title": "Uninstaller & Unused Apps",
        "apps.desc": "Find apps you rarely use and remove the .app bundle along with caches, preferences, and support files.",
        "apps.scan": "Scan Apps",
        "apps.scanning": "Analyzing…",
        "apps.filter.all": "All",
        "apps.filter.30": "Unused +30d",
        "apps.filter.60": "Unused +60d",
        "apps.filter.90": "Unused +90d",
        "apps.search": "Search app or bundle ID…",
        "apps.associatedCount": "• %d associated file(s)",
        "apps.appSize": "App %@",
        "apps.lastUsed.unknown": "Last used: unknown / never opened",
        "apps.lastUsed.prefix": "Last used: %@",
        "apps.empty.title": "No applications listed yet",
        "apps.empty.desc": "Click \"Scan Apps\" to inspect installed apps, last-used dates, and associated files.",
        "apps.count": "%d app(s)",
        "apps.uninstallBtn": "Uninstall Permanently",

        // Leftovers
        "leftovers.title": "Uninstalled App Leftovers",
        "leftovers.desc": "Files in ~/Library with no matching installed app. Review labels before deleting.",
        "leftovers.onlyHigh": "High confidence only",
        "leftovers.scan": "Scan Leftovers",
        "leftovers.scanning": "Searching…",
        "leftovers.empty.title": "No app leftovers listed",
        "leftovers.empty.desc": "Click \"Scan Leftovers\" to find orphaned folders and preferences in ~/Library.",
        "leftovers.selectHigh": "Select High Confidence",
        "leftovers.deleteBtn": "Delete Permanently",

        // Duplicates
        "dups.title": "Duplicate Finder",
        "dups.desc": "3-stage detection (size → partial hash → full SHA-256). At least 1 copy per group is always protected.",
        "dups.min": "Min:",
        "dups.scan": "Find Duplicates",
        "dups.scanning": "Comparing…",
        "dups.folders": "Folders:",
        "dups.addFolder": "Add",
        "dups.chooseFolder": "Add Folder",
        "dups.copies": "%d copies",
        "dups.eachReclaim": "Each: %@ • Reclaimable: %@",
        "dups.protectedHelp": "Protected copy (at least 1 file must remain)",
        "dups.selectHelp": "Select copy for removal",
        "dups.empty.title": "No duplicate files found",
        "dups.empty.desc": "Choose folders above and click \"Find Duplicates\" to locate identical copies.",
        "dups.keepOldest": "Keep Oldest",
        "dups.keepNewest": "Keep Newest",
        "dups.keepOnlyThis": "Keep only this",
        "dups.keepOnlyThis.help": "Keep this copy and mark all other copies in this group for deletion",
        "dups.action.keep": "Keep",
        "dups.action.delete": "Delete",
        "dups.group.keepAll": "Keep all",
        "dups.group.keepOne": "Keep 1",
        "dups.group.deleteAll": "Delete all",
        "dups.copiesSelected": "%d copy(ies)",
        "dups.deleteBtn": "Delete Permanently",

        // Activity Log & Export
        "log.title": "Activity Log",
        "log.desc": "Complete history of uninstalled apps, deleted caches, leftovers, and duplicates. Export anytime as .log or .json.",
        "log.filter.all": "All",
        "log.search": "Search path or app name…",
        "log.exportLog": "Export .log",
        "log.exportJSON": "Export .json",
        "log.exportEntry": "Export entry",
        "log.clear": "Clear History",
        "log.clearConfirm.title": "Clear all activity history?",
        "log.clearConfirm.desc": "This removes the saved cleanup log history from WashMyMac.",
        "log.empty.title": "No cleanup activity recorded yet",
        "log.empty.desc": "Every app uninstall and file cleanup you perform will be logged here with full paths and sizes.",
        "log.deletedCount": "%d removed",
        "log.failedCount": "%d failed",
        "log.export.header": "Cleanup & Uninstall Activity Log",
        "log.export.generatedAt": "Generated at",
        "log.export.totalSessions": "Total operations",
        "log.export.totalFreed": "Total space freed",
        "log.export.totalDeleted": "Items removed",
        "log.export.totalFailed": "Errors",
        "log.export.freed": "Freed",
        "log.export.deleted": "Removed",
        "log.export.failed": "Failed",
        "log.export.saved": "Log exported to %@",
        "log.export.error": "Failed to export log: %@",
        "log.summary.caches": "Cleaned %d cache item(s)",
        "log.summary.apps": "Uninstalled: %@",
        "log.summary.leftovers": "Removed %d app leftover(s)",
        "log.summary.duplicates": "Removed %d duplicate file(s)",

        // Settings
        "settings.title": "Settings",
        "settings.desc": "Customize language, macOS access permissions, and default scan options.",
        "settings.lang.section": "Language",
        "settings.lang.desc": "Choose the interface language. \"Auto\" follows your macOS system language.",
        "settings.lang.auto": "Auto (System)",
        "settings.scan.section": "Scan Preferences",
        "settings.scan.devCaches": "Include developer caches (Xcode, Homebrew, npm, Cargo, Gradle)",
        "settings.scan.highOnly": "Show only high-confidence app leftovers by default",
        "settings.scan.dupMin": "Minimum file size for duplicate detection",
        "settings.perm.section": "macOS Access Permissions",
        "settings.perm.openGuide": "Step-by-Step Guide",

        // Animation Overlay
        "anim.scanning.title": "Scanning your Mac…",
        "anim.cleaning.title": "Washing & Cleaning…",
        "anim.cleaning.sub": "Permanently removing selected items",

        // Common & Status
        "common.revealFinder": "Show in Finder",
        "status.cancelled": "Scan cancelled.",
        "status.smartStart": "Starting Smart Scan…",
        "status.smartDone": "Full scan completed.",
        "status.cachesStart": "Analyzing caches…",
        "status.cachesDone": "%d cache items found.",
        "status.appsStart": "Cataloging applications…",
        "status.appsDone": "%d applications found.",
        "status.leftoversStart": "Searching for app leftovers…",
        "status.leftoversDone": "%d potential leftovers found.",
        "status.dupsStart": "Searching for duplicate files…",
        "status.dupsDone": "%d duplicate groups found.",
        "status.deleting": "Removing selected files…",
        "status.deleteDone": "Cleanup complete: %@ freed."
    ]

    // MARK: - Portuguese (pt-BR)

    private static let ptStrings: [String: String] = [
        // App & Sidebar
        "app.tagline": "Limpeza de Disco",
        "nav.dashboard": "Smart Scan",
        "nav.caches": "Caches & Lixo",
        "nav.uninstaller": "Desinstalador",
        "nav.leftovers": "Restos de Apps",
        "nav.duplicates": "Duplicados",
        "nav.activityLog": "Histórico & Logs",
        "nav.screenCleaner": "Tela & Teclado",
        "nav.settings": "Configurações",
        "nav.dashboard.sub": "Visão geral e limpeza completa do seu Mac",
        "nav.caches.sub": "Caches de usuário, navegadores, logs e ferramentas de dev",
        "nav.uninstaller.sub": "Remova apps não usados junto com todos os dados associados",
        "nav.leftovers.sub": "Arquivos órfãos deixados por aplicativos já desinstalados",
        "nav.duplicates.sub": "Arquivos idênticos confirmados por hash SHA-256",
        "nav.activityLog.sub": "Registro de apps desinstalados e arquivos removidos com exportação",
        "nav.screenCleaner.sub": "Apague a tela e bloqueie o teclado para limpar fisicamente com segurança",
        "nav.settings.sub": "Idioma, permissões do macOS e preferências de varredura",
        "sidebar.freedSession": "Liberado nesta sessão",
        "sidebar.free": "Livre: %@",
        "sidebar.language": "Idioma",
        "sidebar.permissions": "Permissões",
        "sidebar.screenCleaner": "Tela & Teclado",
        "screenCleaner.slideToUnlock": "deslize para desbloquear",
        "screenCleaner.hint": "Tela apagada e teclado bloqueado — limpe com segurança",
        "screenCleaner.button": "Limpar Tela & Teclado",
        "screenCleaner.page.title": "Limpeza de Tela & Teclado",
        "screenCleaner.page.desc": "Limpe fisicamente a tela e o teclado do seu Mac sem disparar teclas, cliques ou atalhos acidentais.",
        "screenCleaner.card1.title": "Tela Totalmente Preta",
        "screenCleaner.card1.desc": "Escurece todos os monitores conectados para facilitar enxergar poeira, manchas e marcas de dedo.",
        "screenCleaner.card2.title": "Teclado Bloqueado",
        "screenCleaner.card2.desc": "Bloqueia digitação, Esc, Command+Q, Command+Tab e oculta o Dock e a barra de menu durante a limpeza.",
        "screenCleaner.card3.title": "Deslize para Desbloquear",
        "screenCleaner.card3.desc": "Para sair quando quiser, arraste o círculo semi-transparente da esquerda para a direita na base da tela.",
        "screenCleaner.startBtn": "Ativar Bloqueio de Tela & Teclado",
        "screenCleaner.tip": "Dica: Use um pano de microfibra macio e levemente umedecido. Nunca borrife líquido diretamente na tela ou no teclado.",

        // Banners & Permissions
        "banner.fda.text": "Conceda Acesso Total ao Disco nos Ajustes do Sistema para escanear caches do Safari, Mail e todos os restos de aplicativos.",
        "banner.fda.howTo": "Como Dar Permissão",
        "banner.fda.openSettings": "Abrir Ajustes",
        "banner.report.summary": "Limpeza concluída: %@ liberados (%d item(ns) removido(s)).",
        "banner.report.errorsShort": "%d item(ns) não puderam ser removidos.",
        "banner.report.viewErrors": "Ver Todos os Erros (%d)",
        "banner.report.viewLog": "Ver Log",

        // Permissions Guide Sheet
        "perm.title": "Como Dar Permissão de Acesso ao WashMyMac",
        "perm.subtitle": "O macOS protege certas pastas (Safari, Mail, Containers e alguns apps em /Applications) até que você conceda Acesso Total ao Disco explicitamente.",
        "perm.status.granted": "Acesso Total ao Disco parece estar ativado.",
        "perm.status.missing": "Acesso Total ao Disco ainda não está ativado.",
        "perm.step1.title": "1. Abra Privacidade e Segurança",
        "perm.step1.desc": "Clique em \"Abrir Ajustes de Acesso Total ao Disco\" abaixo (ou vá em Ajustes do Sistema → Privacidade e Segurança → Acesso Total ao Disco).",
        "perm.step2.title": "2. Adicione o WashMyMac.app na lista",
        "perm.step2.desc": "Clique no botão \"+\" na parte inferior da lista (ou arraste o WashMyMac.app direto do Finder para a lista) e autentique com Touch ID ou sua senha.",
        "perm.step3.title": "3. Ative a chave e reabra o app",
        "perm.step3.desc": "Ative o interruptor ao lado de WashMyMac. O macOS pedirá para encerrar e reabrir o aplicativo para aplicar a nova permissão.",
        "perm.note.title": "Sobre apps protegidos e arquivos do sistema",
        "perm.note.desc": "Arquivos protegidos pelo SIP (System Integrity Protection) ou pertencentes ao root/outro usuário em /Applications podem exigir privilégios de administrador ou não podem ser apagados por segurança do macOS.",
        "perm.btn.openSettings": "Abrir Ajustes de Acesso Total ao Disco",
        "perm.btn.revealApp": "Mostrar WashMyMac.app no Finder",
        "perm.btn.recheck": "Verificar Novamente",
        "perm.btn.close": "Concluir",

        // Deletion Report / Errors Sheet
        "errors.title": "Relatório de Limpeza e Erros",
        "errors.freed": "Liberado: %@ (%d removidos)",
        "errors.failedCount": "%d item(ns) falharam ao apagar",
        "errors.permissionHint": "Alguns itens falharam por falta de permissão do macOS. Conceda Acesso Total ao Disco ou verifique o proprietário da pasta.",
        "errors.btn.permissionsGuide": "Como Dar Permissão",
        "errors.btn.copy": "Copiar Lista de Erros",
        "errors.btn.copied": "Copiado!",
        "errors.btn.close": "Fechar",

        // Confirm Permanent Deletion Sheet
        "confirm.warning": "Esta ação é irreversível (exclusão permanente direta, sem passar pelo Lixo). Revise os caminhos abaixo:",
        "confirm.estimated": "Espaço estimado a liberar: %@",
        "confirm.cancel": "Cancelar",
        "confirm.delete": "Apagar Permanentemente",
        "confirm.caches.title": "Apagar %d item(ns) de cache permanentemente?",
        "confirm.caches.sub": "Estes arquivos serão excluídos definitivamente do disco sem passar pelo Lixo.",
        "confirm.apps.title": "Desinstalar %d aplicativo(s) permanentemente?",
        "confirm.apps.sub": "Serão removidos definitivamente: %@ e todos os seus dados associados (%d caminhos).",
        "confirm.leftovers.title": "Apagar %d resto(s) de aplicativos permanentemente?",
        "confirm.leftovers.sub": "Estes arquivos órfãos serão excluídos definitivamente do disco.",
        "confirm.duplicates.title": "Apagar %d arquivo(s) duplicado(s) permanentemente?",
        "confirm.duplicates.sub": "As cópias selecionadas serão removidas definitivamente do disco.",
        "confirm.duplicates.subAllDeletedWarning": "Atenção: %d grupo(s) estão com TODAS as cópias marcadas para exclusão. Os arquivos selecionados serão removidos definitivamente.",

        // Badges & Legend
        "badge.safe": "Seguro",
        "badge.safe.desc": "Cache temporário ou log que os aplicativos recriam automaticamente quando necessário. Seguro para apagar.",
        "badge.caution": "Atenção",
        "badge.caution.desc": "Cache da Apple/sistema ou cache de build (ex.: Gradle/Cargo). Pode ser apagado, mas ferramentas podem precisar baixar ou recompilar dados novamente.",
        "badge.highConfidence": "Alta confiança",
        "badge.highConfidence.desc": "Segue padrão de Bundle ID (ex.: com.empresa.app) ou .savedState sem nenhum aplicativo correspondente instalado neste Mac.",
        "badge.review": "Revisar",
        "badge.review.desc": "Nome de pasta sem app correspondente, mas sem Bundle ID explícito. Revise antes de apagar caso pertença a uma ferramenta CLI ou plugin.",
        "badge.unused90": "Sem uso +90d",
        "badge.unused90.desc": "Este aplicativo não foi aberto há mais de 90 dias (ou não possui registro de último uso no Spotlight).",
        "badge.keep": "Manter",
        "badge.keep.desc": "Esta cópia será preservada no disco.",
        "badge.remove": "Remover",
        "badge.remove.desc": "Esta cópia duplicada está marcada para exclusão permanente.",
        "legend.title": "O que significam as etiquetas?",
        "legend.button": "Legenda",

        // Dashboard
        "dash.free": "Livres",
        "dash.title": "Smart Scan",
        "dash.desc": "Analise caches, apps não usados, restos de apps desinstalados e arquivos duplicados em uma única varredura.",
        "dash.reclaimable": "Potencial recuperável: %@",
        "dash.start": "Iniciar Smart Scan",
        "dash.cancel": "Cancelar",
        "dash.caches.detail": "%d itens encontrados",
        "dash.apps.detail": "%d não usados (+90d) de %d",
        "dash.leftovers.detail": "%d restos órfãos detectados",
        "dash.duplicates.detail": "%d grupos de duplicados",

        // Caches
        "caches.title": "Caches & Lixo",
        "caches.desc": "Remova caches temporários de apps, navegadores, logs e ferramentas de dev.",
        "caches.includeDev": "Incluir caches de dev",
        "caches.scan": "Varrer Caches",
        "caches.scanning": "Varrendo…",
        "caches.all": "Todos",
        "caches.cat.userCaches": "Caches do Usuário",
        "caches.cat.browserCaches": "Caches de Navegadores",
        "caches.cat.logs": "Logs de Aplicativos",
        "caches.cat.developerCaches": "Caches de Desenvolvimento",
        "caches.cat.temporaryFiles": "Arquivos Temporários",
        "caches.empty.title": "Nenhum cache listado ainda",
        "caches.empty.desc": "Clique em \"Varrer Caches\" para localizar arquivos temporários e caches seguros para remoção.",
        "caches.selectSafe": "Selecionar Seguros",
        "caches.clearSelection": "Limpar Seleção",
        "caches.selected": "Selecionado: %@",
        "caches.itemsCount": "%d itens",
        "caches.cleanBtn": "Limpar Permanentemente",

        // Uninstaller
        "apps.title": "Desinstalador & Apps Não Usados",
        "apps.desc": "Identifique aplicativos sem uso recente e remova o .app junto com caches, preferências e suporte.",
        "apps.scan": "Varrer Apps",
        "apps.scanning": "Analisando…",
        "apps.filter.all": "Todos",
        "apps.filter.30": "Não usados +30d",
        "apps.filter.60": "Não usados +60d",
        "apps.filter.90": "Não usados +90d",
        "apps.search": "Buscar app ou bundle ID…",
        "apps.associatedCount": "• %d arquivo(s) associado(s)",
        "apps.appSize": "App %@",
        "apps.lastUsed.unknown": "Último uso: desconhecido / nunca aberto",
        "apps.lastUsed.prefix": "Último uso: %@",
        "apps.empty.title": "Nenhum aplicativo listado ainda",
        "apps.empty.desc": "Clique em \"Varrer Apps\" para analisar seus aplicativos, último uso e arquivos associados.",
        "apps.count": "%d app(s)",
        "apps.uninstallBtn": "Desinstalar Permanentemente",

        // Leftovers
        "leftovers.title": "Restos de Apps Desinstalados",
        "leftovers.desc": "Arquivos em ~/Library sem aplicativo correspondente instalado. Revise as etiquetas antes de apagar.",
        "leftovers.onlyHigh": "Só alta confiança",
        "leftovers.scan": "Varrer Restos",
        "leftovers.scanning": "Buscando…",
        "leftovers.empty.title": "Nenhum resto de aplicativo listado",
        "leftovers.empty.desc": "Clique em \"Varrer Restos\" para encontrar pastas e preferências órfãs em ~/Library.",
        "leftovers.selectHigh": "Selecionar Alta Confiança",
        "leftovers.deleteBtn": "Apagar Permanentemente",

        // Duplicates
        "dups.title": "Detector de Duplicados",
        "dups.desc": "Detecção em 3 estágios (tamanho → hash parcial → SHA-256 completo). Pelo menos 1 cópia é sempre protegida.",
        "dups.min": "Mínimo:",
        "dups.scan": "Buscar Duplicados",
        "dups.scanning": "Comparando…",
        "dups.folders": "Pastas:",
        "dups.addFolder": "Adicionar",
        "dups.chooseFolder": "Adicionar Pasta",
        "dups.copies": "%d cópias",
        "dups.eachReclaim": "Cada: %@ • Recuperável: %@",
        "dups.protectedHelp": "Cópia protegida (pelo menos 1 arquivo deve permanecer)",
        "dups.selectHelp": "Selecionar cópia para remover",
        "dups.empty.title": "Nenhum arquivo duplicado encontrado",
        "dups.empty.desc": "Escolha as pastas acima e clique em \"Buscar Duplicados\" para localizar cópias idênticas.",
        "dups.keepOldest": "Manter Mais Antigo",
        "dups.keepNewest": "Manter Mais Recente",
        "dups.keepOnlyThis": "Manter só este",
        "dups.keepOnlyThis.help": "Mantém esta cópia e marca todas as outras cópias deste grupo para apagar",
        "dups.action.keep": "Manter",
        "dups.action.delete": "Apagar",
        "dups.group.keepAll": "Manter todos",
        "dups.group.keepOne": "Manter 1",
        "dups.group.deleteAll": "Apagar todos",
        "dups.copiesSelected": "%d cópia(s)",
        "dups.deleteBtn": "Apagar Permanentemente",

        // Activity Log & Export
        "log.title": "Histórico & Logs",
        "log.desc": "Registro completo de aplicativos desinstalados, caches, restos e duplicados removidos. Exporte quando quiser em .log ou .json.",
        "log.filter.all": "Todos",
        "log.search": "Buscar caminho ou nome do app…",
        "log.exportLog": "Exportar .log",
        "log.exportJSON": "Exportar .json",
        "log.exportEntry": "Exportar este log",
        "log.clear": "Limpar Histórico",
        "log.clearConfirm.title": "Limpar todo o histórico de logs?",
        "log.clearConfirm.desc": "Isso apaga o histórico salvo de limpezas do WashMyMac.",
        "log.empty.title": "Nenhuma atividade registrada ainda",
        "log.empty.desc": "Cada desinstalação de app e limpeza realizada será registrada aqui com caminhos completos e tamanhos.",
        "log.deletedCount": "%d removido(s)",
        "log.failedCount": "%d erro(s)",
        "log.export.header": "Log de Limpeza e Desinstalação",
        "log.export.generatedAt": "Gerado em",
        "log.export.totalSessions": "Total de operações",
        "log.export.totalFreed": "Espaço total liberado",
        "log.export.totalDeleted": "Itens removidos",
        "log.export.totalFailed": "Erros",
        "log.export.freed": "Liberado",
        "log.export.deleted": "Removidos",
        "log.export.failed": "Falhas",
        "log.export.saved": "Log exportado para %@",
        "log.export.error": "Falha ao exportar log: %@",
        "log.summary.caches": "Limpeza de %d item(ns) de cache",
        "log.summary.apps": "Desinstalado: %@",
        "log.summary.leftovers": "Removidos %d resto(s) de aplicativos",
        "log.summary.duplicates": "Removidos %d arquivo(s) duplicado(s)",

        // Settings
        "settings.title": "Configurações",
        "settings.desc": "Personalize o idioma, permissões de acesso do macOS e opções padrão de varredura.",
        "settings.lang.section": "Idioma",
        "settings.lang.desc": "Escolha o idioma da interface. \"Automático\" segue o idioma do seu macOS.",
        "settings.lang.auto": "Automático (Sistema)",
        "settings.scan.section": "Preferências de Varredura",
        "settings.scan.devCaches": "Incluir caches de desenvolvimento (Xcode, Homebrew, npm, Cargo, Gradle)",
        "settings.scan.highOnly": "Mostrar apenas restos de alta confiança por padrão",
        "settings.scan.dupMin": "Tamanho mínimo de arquivo para detectar duplicados",
        "settings.perm.section": "Permissões de Acesso do macOS",
        "settings.perm.openGuide": "Ver Passo a Passo",

        // Animation Overlay
        "anim.scanning.title": "Escaneando seu Mac…",
        "anim.cleaning.title": "Limpando seu Mac…",
        "anim.cleaning.sub": "Removendo permanentemente os itens selecionados",

        // Common & Status
        "common.revealFinder": "Mostrar no Finder",
        "status.cancelled": "Varredura cancelada.",
        "status.smartStart": "Iniciando Smart Scan…",
        "status.smartDone": "Varredura completa finalizada.",
        "status.cachesStart": "Analisando caches…",
        "status.cachesDone": "%d itens de cache encontrados.",
        "status.appsStart": "Catalogando aplicativos…",
        "status.appsDone": "%d aplicativos encontrados.",
        "status.leftoversStart": "Buscando restos de aplicativos…",
        "status.leftoversDone": "%d possíveis restos encontrados.",
        "status.dupsStart": "Procurando arquivos duplicados…",
        "status.dupsDone": "%d grupos de duplicados encontrados.",
        "status.deleting": "Removendo arquivos selecionados…",
        "status.deleteDone": "Limpeza concluída: %@ liberados."
    ]
}
