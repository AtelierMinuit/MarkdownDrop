import SwiftUI

/// Sistema de diseño de MarkdownDrop.
///
/// Centraliza tokens de color, tipografía, espaciado y componentes
/// reutilizables para mantener coherencia visual y reducir duplicación.
/// Todo se basa en APIs nativas de SwiftUI y colores semánticos del
/// sistema que se adaptan automáticamente a light/dark mode.
enum AppDesign {

    // MARK: - Espaciado

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: - Radios de esquina

    enum Radius {
        static let sm: CGFloat = 4
        static let md: CGFloat = 8
        static let lg: CGFloat = 12
    }

    // MARK: - Color semántico de estado

    /// Color asociado a cada estado de procesamiento de un documento.
    /// Sustituye a los `switch` dispersos de `iconColor`/`statusIndicator`/...
    static func statusColor(for state: DocumentState) -> Color {
        switch state {
        case .pending:      return .secondary
        case .processing:   return .accentColor
        case .converted:    return .green
        case .incompatible: return .orange
        case .error:        return .red
        }
    }

    /// Color adaptativo para separadores finos en light y dark mode.
    static let separator: Color = Color.primary.opacity(0.12)
}

// MARK: - Componentes reutilizables

/// Badge de estado de documento con color semántico y etiqueta localizada.
struct StatusBadge: View {
    let state: DocumentState

    var body: some View {
        Text(AppDesign.statusLabel(for: state))
            .font(.caption)
            .foregroundColor(AppDesign.statusColor(for: state))
            .padding(.horizontal, AppDesign.Spacing.sm)
            .padding(.vertical, AppDesign.Spacing.xxs)
            .background(
                AppDesign.statusColor(for: state).opacity(0.12),
                in: RoundedRectangle(cornerRadius: AppDesign.Radius.sm, style: .continuous)
            )
    }
}

/// Icono de archivo con SF Symbol coherente por extensión y peso uniforme.
struct FileIcon: View {
    let fileExtension: String
    var state: DocumentState = .pending

    private var symbolName: String {
        switch fileExtension.lowercased() {
        case "txt":           return "doc.text"
        case "html", "htm":   return "doc.html"
        case "md", "markdown":return "doc.text"
        case "pdf":           return "doc.fill"
        case "docx":          return "doc.text.below.ecg"
        case "png", "jpg", "jpeg", "heic", "heif",
             "tiff", "tif", "bmp", "gif", "webp":
            return "photo"
        default:              return "doc"
        }
    }

    var body: some View {
        Image(systemName: symbolName)
            .font(.body)
            .foregroundColor(AppDesign.statusColor(for: state))
    }
}

/// Estado vacío reutilizable con ilustración, mensaje y acción opcional.
struct EmptyStateView: View {
    let symbolName: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: AppDesign.Spacing.lg) {
            Spacer()
            Image(systemName: symbolName)
                .font(.system(size: 64, weight: .light))
                .foregroundColor(.secondary)
                .accessibilityHidden(true)

            VStack(spacing: AppDesign.Spacing.sm) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.medium)
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                }
                .buttonStyle(.link)
            }
            Spacer()
        }
        .multilineTextAlignment(.center)
        .padding(AppDesign.Spacing.xl)
        .accessibilityElement(children: .combine)
    }
}

/// Cabecera de sección reutilizable para paneles y vistas.
struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.xxs) {
            Text(title)
                .font(.headline)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}

extension AppDesign {
    /// Etiqueta localizada y consistente para cada estado.
    /// Fase 7 (microcopy): unifica "Convertido"/"Listo" en un único término.
    static func statusLabel(for state: DocumentState) -> String {
        switch state {
        case .pending:      return NSLocalizedString("status.pending", value: "Pendiente", comment: "Estado pendiente")
        case .processing:   return NSLocalizedString("status.processing", value: "Procesando…", comment: "Estado procesando")
        case .converted:    return NSLocalizedString("status.converted", value: "Convertido", comment: "Estado convertido")
        case .incompatible: return NSLocalizedString("status.incompatible", value: "No compatible", comment: "Estado incompatible")
        case .error(let m): return NSLocalizedString("status.error", value: "Error", comment: "Estado de error") + ": \(m)"
        }
    }

    /// Mensaje corto de estado para la vista previa (sin detalles).
    static func shortStatusLabel(for state: DocumentState) -> String {
        switch state {
        case .pending:      return NSLocalizedString("status.pending.short", value: "En cola", comment: "Estado pendiente corto")
        case .processing:   return NSLocalizedString("status.processing.short", value: "Procesando…", comment: "Estado procesando corto")
        case .converted:    return NSLocalizedString("status.converted.short", value: "Convertido", comment: "Estado convertido corto")
        case .incompatible: return NSLocalizedString("status.incompatible.short", value: "No compatible", comment: "Estado incompatible corto")
        case .error:        return NSLocalizedString("status.error.short", value: "Error", comment: "Estado error corto")
        }
    }
}
