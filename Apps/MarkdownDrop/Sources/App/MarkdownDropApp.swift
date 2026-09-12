import SwiftUI

@main
struct MarkdownDropApp: App {
    @StateObject private var settings = SettingsViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 600, minHeight: 400)
                .preferredColorScheme(colorScheme(for: settings.theme))
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        .commands {
            appCommands
        }

        Settings {
            SettingsView()
        }
    }

    // MARK: - Commands

    @CommandsBuilder
    private var appCommands: some Commands {
        CommandGroup(after: .newItem) {
            Button(NSLocalizedString("cmd.open", value: "Abrir archivos…", comment: "Comando abrir")) {
                NotificationCenter.default.post(name: .openFilesCommand, object: nil)
            }
            .keyboardShortcut("o", modifiers: .command)
        }

        CommandGroup(after: .toolbar) {
            Button(NSLocalizedString("cmd.processAll", value: "Procesar todo", comment: "Comando procesar todo")) {
                NotificationCenter.default.post(name: .processAllCommand, object: nil)
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])

            Button(NSLocalizedString("cmd.copyAll", value: "Copiar todo", comment: "Comando copiar todo")) {
                NotificationCenter.default.post(name: .copyAllCommand, object: nil)
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
        }

        CommandGroup(after: .windowList) {
            Button(NSLocalizedString("cmd.clearAll", value: "Limpiar lista", comment: "Comando limpiar todo")) {
                NotificationCenter.default.post(name: .clearAllCommand, object: nil)
            }
            .keyboardShortcut(.delete, modifiers: .command)
        }
    }

    private func colorScheme(for theme: AppTheme) -> ColorScheme? {
        switch theme {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Notification names for app-level commands

extension Notification.Name {
    static let openFilesCommand = Notification.Name("MarkdownDrop.openFilesCommand")
    static let processAllCommand = Notification.Name("MarkdownDrop.processAllCommand")
    static let copyAllCommand = Notification.Name("MarkdownDrop.copyAllCommand")
    static let clearAllCommand = Notification.Name("MarkdownDrop.clearAllCommand")
}
