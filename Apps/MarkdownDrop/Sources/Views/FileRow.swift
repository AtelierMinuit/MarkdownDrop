import SwiftUI

/// Fila de la lista de archivos con icono, nombre, estado y menú contextual funcional.
///
/// Sustituye al `FileRowView` anterior cuyos items del menú contextual
/// ("Copiar ruta", "Eliminar") tenían `action: {}` vacío.
struct FileRow: View {
    let fileItem: FileItem
    var onCopyPath: () -> Void = {}
    var onRemove: () -> Void = {}
    var onRetry: () -> Void = {}

    var body: some View {
        HStack(spacing: AppDesign.Spacing.sm) {
            FileIcon(fileExtension: fileItem.fileExtension, state: fileItem.state)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: AppDesign.Spacing.xxs) {
                Text(fileItem.fileName)
                    .font(.body)
                    .lineLimit(1)
                    .truncationMode(.middle)
                statusText
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: AppDesign.Spacing.xs)

            statusIndicator
        }
        .padding(.vertical, AppDesign.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(fileItem.fileName)
        .accessibilityValue(AppDesign.shortStatusLabel(for: fileItem.state))
        .contextMenu {
            if canRetry {
                Button {
                    onRetry()
                } label: {
                    Label(NSLocalizedString("row.retry", value: "Reintentar", comment: "Reintentar"), systemImage: "arrow.clockwise")
                }
            }
            Button {
                onCopyPath()
            } label: {
                Label(NSLocalizedString("row.copyPath", value: "Copiar ruta", comment: "Copiar ruta"), systemImage: "doc.on.clipboard")
            }
            Divider()
            Button(role: .destructive) {
                onRemove()
            } label: {
                Label(NSLocalizedString("row.remove", value: "Eliminar", comment: "Eliminar"), systemImage: "trash")
            }
        }
    }

    private var canRetry: Bool {
        switch fileItem.state {
        case .error, .incompatible: return true
        default: return false
        }
    }

    @ViewBuilder
    private var statusText: some View {
        switch fileItem.state {
        case .pending:
            Text(NSLocalizedString("status.pending.short", value: "En cola", comment: "Estado pendiente corto"))
        case .processing:
            Text(NSLocalizedString("status.processing.short", value: "Procesando…", comment: "Estado procesando corto"))
        case .converted:
            Text(NSLocalizedString("status.converted.short", value: "Convertido", comment: "Estado convertido corto"))
        case .incompatible:
            Text(NSLocalizedString("status.incompatible.short", value: "No compatible", comment: "Estado incompatible corto"))
        case .error(let message):
            Text(message)
                .foregroundColor(.red)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var statusIndicator: some View {
        switch fileItem.state {
        case .pending:
            Image(systemName: "circle")
                .foregroundColor(.clear)
                .accessibilityHidden(true)
        case .processing:
            ProgressView()
                .controlSize(.small)
        case .converted:
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .accessibilityHidden(true)
        case .incompatible:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .accessibilityHidden(true)
        case .error:
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.red)
                .accessibilityHidden(true)
        }
    }
}

/// Banner de error superior accionable para mostrar el `errorMessage` del ViewModel.
/// Sustituye el error silencioso anterior.
struct ErrorBanner: View {
    let message: String
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: AppDesign.Spacing.sm) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.red)
                .accessibilityHidden(true)
            Text(message)
                .font(.callout)
                .lineLimit(2)
                .accessibilityLabel(NSLocalizedString("error.banner.a11y", value: "Error: \(message)", comment: "Banner de error"))
            Spacer()
            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(NSLocalizedString("error.banner.dismiss", value: "Cerrar aviso", comment: "Cerrar banner"))
        }
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, AppDesign.Spacing.sm)
        .background(Color.red.opacity(0.1))
    }
}
