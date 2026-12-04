import SwiftUI

/// Ventana de Preferencias nativa (⌘,) con pestañas.
///
/// Fase 4 del plan. Cubre DAY-001 de `PLAN_v1.4.md`.
struct SettingsView: View {
    @StateObject private var settings = SettingsViewModel()

    var body: some View {
        TabView {
            GeneralSettingsTab(settings: settings)
                .tabItem {
                    Label(NSLocalizedString("settings.tab.general", value: "General", comment: "Pestaña general"),
                          systemImage: "gear")
                }
            OCRSettingsTab(settings: settings)
                .tabItem {
                    Label(NSLocalizedString("settings.tab.ocr", value: "OCR", comment: "Pestaña OCR"),
                          systemImage: "text.viewfinder")
                }
            ExportSettingsTab(settings: settings)
                .tabItem {
                    Label(NSLocalizedString("settings.tab.export", value: "Exportación", comment: "Pestaña exportación"),
                          systemImage: "square.and.arrow.up")
                }
        }
        .frame(width: 480, height: 320)
    }
}

// MARK: - General

private struct GeneralSettingsTab: View {
    @ObservedObject var settings: SettingsViewModel

    var body: some View {
        Form {
            Section(NSLocalizedString("settings.general.appearance", value: "Apariencia", comment: "Apariencia")) {
                Picker(NSLocalizedString("settings.general.theme", value: "Tema", comment: "Tema"),
                       selection: Binding(get: { settings.theme }, set: { settings.theme = $0 })) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
            }
            Section(NSLocalizedString("settings.general.behavior", value: "Comportamiento", comment: "Comportamiento")) {
                Toggle(NSLocalizedString("settings.general.confirmClear", value: "Confirmar antes de limpiar la lista", comment: "Confirmar limpiar"), isOn: $settings.confirmOnClear)
                Toggle(NSLocalizedString("settings.general.showInDock", value: "Mostrar en el Dock", comment: "Mostrar en Dock"), isOn: $settings.showInDock)
            }
            Section {
                Button(NSLocalizedString("settings.general.reset", value: "Restablecer valores predeterminados", comment: "Restablecer")) {
                    settings.resetToDefaults()
                }
                .accessibilityHint(NSLocalizedString("settings.general.reset.hint", value: "Vuelve todas las preferencias a sus valores iniciales", comment: "Restablecer hint"))
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - OCR

private struct OCRSettingsTab: View {
    @ObservedObject var settings: SettingsViewModel

    var body: some View {
        Form {
            Section(NSLocalizedString("settings.ocr.recognition", value: "Reconocimiento", comment: "Reconocimiento")) {
                Picker(NSLocalizedString("settings.ocr.preset", value: "Preset", comment: "Preset"),
                       selection: Binding(get: { settings.ocrPreset }, set: { settings.ocrPreset = $0 })) {
                    ForEach(OCRPreset.allCases, id: \.self) { preset in
                        Text(preset.displayName).tag(preset)
                    }
                }
                Text(settings.ocrPreset.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Section(NSLocalizedString("settings.ocr.options", value: "Opciones", comment: "Opciones")) {
                Toggle(NSLocalizedString("settings.ocr.correction", value: "Corrección de lenguaje", comment: "Corrección"), isOn: $settings.usesLanguageCorrection)
                VStack(alignment: .leading) {
                    Text(String(format: NSLocalizedString("settings.ocr.timeout", value: "Tiempo límite: %.0f s", comment: "Timeout"), settings.timeout))
                    Slider(value: $settings.timeout, in: 10...180, step: 10) {
                        Text(NSLocalizedString("settings.ocr.timeoutLabel", value: "Tiempo límite", comment: "Timeout label"))
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Exportación

private struct ExportSettingsTab: View {
    @ObservedObject var settings: SettingsViewModel

    var body: some View {
        Form {
            Section(NSLocalizedString("settings.export.format", value: "Formato por defecto", comment: "Formato defecto")) {
                Picker(NSLocalizedString("settings.export.default", value: "Formato", comment: "Formato"),
                       selection: Binding(get: { settings.exportFormat }, set: { settings.exportFormat = $0 })) {
                    ForEach(ExportFormat.allCases) { format in
                        Text(format.displayName).tag(format)
                    }
                }
            }
            Section(NSLocalizedString("settings.export.behavior", value: "Comportamiento", comment: "Comportamiento exportación")) {
                Toggle(NSLocalizedString("settings.export.rememberFolder", value: "Recordar última carpeta de destino", comment: "Recordar carpeta"), isOn: $settings.rememberLastFolder)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
