import SwiftUI
import Combine

/// Modelo de configuración persistente de la app.
///
/// Usa `@AppStorage`/UserDefaults acorde a App Sandbox. No realiza
/// operaciones de red ni acceso a disco fuera del contenedor sancionado.
@MainActor
final class SettingsViewModel: ObservableObject {

    // General
    @AppStorage("settings.showInDock") var showInDock: Bool = true
    @AppStorage("settings.confirmOnClear") var confirmOnClear: Bool = true

    // OCR
    @AppStorage("settings.ocrPreset") var ocrPresetRaw: String = OCRPreset.default.rawValue
    @AppStorage("settings.ocrCorrection") var usesLanguageCorrection: Bool = true
    @AppStorage("settings.ocrTimeout") var timeout: Double = 60.0

    // Exportación
    @AppStorage("settings.exportDefaultFormat") var exportFormatRaw: String = ExportFormat.markdown.rawValue
    @AppStorage("settings.exportRememberFolder") var rememberLastFolder: Bool = false

    // Tema
    @AppStorage("settings.theme") var themeRaw: String = AppTheme.system.rawValue

    var ocrPreset: OCRPreset {
        get { OCRPreset(rawValue: ocrPresetRaw) ?? .default }
        set { ocrPresetRaw = newValue.rawValue; applyOCRPreset(newValue) }
    }

    var exportFormat: ExportFormat {
        get { ExportFormat(rawValue: exportFormatRaw) ?? .markdown }
        set { exportFormatRaw = newValue.rawValue }
    }

    var theme: AppTheme {
        get { AppTheme(rawValue: themeRaw) ?? .system }
        set { themeRaw = newValue.rawValue }
    }

    private func applyOCRPreset(_ preset: OCRPreset) {
        OCRConfigurationManager.shared.setPreset(preset)
    }

    func resetToDefaults() {
        ocrPreset = .default
        usesLanguageCorrection = true
        timeout = 60.0
        exportFormat = .markdown
        rememberLastFolder = false
        theme = .system
        showInDock = true
        confirmOnClear = true
        OCRConfigurationManager.shared.resetToDefaults()
    }
}

enum ExportFormat: String, CaseIterable, Identifiable {
    case markdown
    case pdf
    case docx
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .markdown: return NSLocalizedString("export.format.markdown", value: "Markdown (.md)", comment: "Formato markdown")
        case .pdf:      return NSLocalizedString("export.format.pdf", value: "PDF (.pdf)", comment: "Formato pdf")
        case .docx:     return NSLocalizedString("export.format.docx", value: "Word (.docx)", comment: "Formato docx")
        }
    }
}

enum AppTheme: String, CaseIterable, Identifiable {
    case system
    case light
    case dark
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return NSLocalizedString("theme.system", value: "Automático", comment: "Tema automático")
        case .light:  return NSLocalizedString("theme.light", value: "Claro", comment: "Tema claro")
        case .dark:   return NSLocalizedString("theme.dark", value: "Oscuro", comment: "Tema oscuro")
        }
    }
}
