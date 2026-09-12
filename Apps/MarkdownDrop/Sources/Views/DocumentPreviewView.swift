import SwiftUI

/// Vista de detalle del documento seleccionado.
///
/// Sustituye al antiguo `PreviewContentView` con:
/// - Conmutador entre fuente Markdown y render.
/// - Resaltado ligero de sintaxis con `AttributedString` nativo (sin deps).
/// - Estado de error accionable (reintentar / quitar).
/// - Encabezado con nombre y badge de estado consistentes.
struct DocumentPreviewView: View {
    let fileItem: FileItem
    let markdown: String?
    var onRetry: () -> Void = {}
    var onRemove: () -> Void = {}

    @State private var mode: PreviewMode = .source

    enum PreviewMode: String, CaseIterable, Identifiable {
        case source
        case rendered
        var id: String { rawValue }

        var label: String {
            switch self {
            case .source:   return NSLocalizedString("preview.mode.source", value: "Fuente", comment: "Modo fuente")
            case .rendered: return NSLocalizedString("preview.mode.rendered", value: "Render", comment: "Modo render")
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            switch fileItem.state {
            case .converted:
                contentArea
            case .incompatible:
                incompatibleView
            case .error(let message):
                errorView(message: message)
            case .processing:
                processingView
            case .pending:
                pendingView
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: AppDesign.Spacing.sm) {
            FileIcon(fileExtension: fileItem.fileExtension, state: fileItem.state)
                .accessibilityHidden(true)

            Text(fileItem.fileName)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: AppDesign.Spacing.sm)

            if case .converted = fileItem.state {
                Picker("", selection: $mode) {
                    ForEach(PreviewMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .accessibilityLabel(NSLocalizedString("preview.mode.picker.a11y", value: "Modo de vista previa", comment: "Selector de modo de preview"))
            }

            StatusBadge(state: fileItem.state)
        }
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, AppDesign.Spacing.sm)
    }

    // MARK: - Contenido convertido

    @ViewBuilder
    private var contentArea: some View {
        if let markdown, !markdown.isEmpty {
            ScrollView {
                Group {
                    switch mode {
                    case .source:
                        Text(markdown)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    case .rendered:
                        Text(MarkdownRenderer.attributed(from: markdown))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(AppDesign.Spacing.lg)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            EmptyStateView(
                symbolName: "doc.text",
                title: NSLocalizedString("preview.empty.title", value: "Sin contenido", comment: "Preview vacío"),
                message: NSLocalizedString("preview.empty.message", value: "El documento no generó contenido Markdown.", comment: "Preview vacío mensaje")
            )
        }
    }

    // MARK: - Estados

    private var processingView: some View {
        VStack(spacing: AppDesign.Spacing.md) {
            Spacer()
            ProgressView()
                .controlSize(.large)
            Text(NSLocalizedString("status.processing.short", value: "Procesando…", comment: "Estado procesando corto"))
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pendingView: some View {
        EmptyStateView(
            symbolName: "clock",
            title: NSLocalizedString("preview.pending.title", value: "En cola", comment: "Preview pendiente"),
            message: NSLocalizedString("preview.pending.message", value: "El archivo está esperando a ser procesado.", comment: "Preview pendiente mensaje")
        )
    }

    private var incompatibleView: some View {
        EmptyStateView(
            symbolName: "exclamationmark.triangle",
            title: NSLocalizedString("preview.incompatible.title", value: "Formato no compatible", comment: "Preview incompatible"),
            message: NSLocalizedString("preview.incompatible.message", value: "Soportado: TXT, HTML, PDF, DOCX, Imágenes", comment: "Preview incompatible mensaje")
        )
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: AppDesign.Spacing.md) {
            Spacer()
            Image(systemName: "xmark.circle")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.red)
                .accessibilityHidden(true)
            Text(NSLocalizedString("preview.error.title", value: "No se pudo procesar", comment: "Preview error"))
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppDesign.Spacing.xl)

            HStack(spacing: AppDesign.Spacing.sm) {
                Button(NSLocalizedString("preview.error.retry", value: "Reintentar", comment: "Reintentar")) { onRetry() }
                Button(NSLocalizedString("preview.error.remove", value: "Quitar", comment: "Quitar")) { onRemove() }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Render ligero de Markdown con AttributedString nativo

enum MarkdownRenderer {
    /// Convierte Markdown básico a `AttributedString` con estilos ligeros
    /// usando APIs nativas de Foundation/SwiftUI. Sin dependencias externas.
    /// Soporta: encabezados (#), negrita/cursiva inline, listas (-, 1.),
    /// citas (>), código en línea (`) y bloques (```).
    static func attributed(from markdown: String) -> AttributedString {
        var result = AttributedString()
        if markdown.isEmpty {
            return result
        }
        let lines = markdown.components(separatedBy: "\n")
        var inCodeBlock = false
        var codeBuffer: [String] = []

        for line in lines {
            if line.hasPrefix("```") {
                if inCodeBlock {
                    var code = AttributedString(codeBuffer.joined(separator: "\n"))
                    code.font = .system(.body, design: .monospaced)
                    code.foregroundColor = .secondary
                    result += code
                    result += "\n\n"
                    codeBuffer.removeAll()
                    inCodeBlock = false
                } else {
                    inCodeBlock = true
                }
                continue
            }
            if inCodeBlock {
                codeBuffer.append(line)
                continue
            }

            if line.hasPrefix("# ") {
                var s = AttributedString(String(line.dropFirst(2)))
                s.font = .system(.title, design: .default, weight: .bold)
                result += s + "\n\n"
            } else if line.hasPrefix("## ") {
                var s = AttributedString(String(line.dropFirst(3)))
                s.font = .system(.title2, design: .default, weight: .semibold)
                result += s + "\n\n"
            } else if line.hasPrefix("### ") {
                var s = AttributedString(String(line.dropFirst(4)))
                s.font = .system(.title3, design: .default, weight: .semibold)
                result += s + "\n\n"
            } else if line.hasPrefix("> ") {
                var s = AttributedString(String(line.dropFirst(2)))
                s.foregroundColor = .secondary
                s.inlinePresentationIntent = .emphasized
                result += s + "\n"
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                var bullet = AttributedString("•  ")
                bullet.foregroundColor = .secondary
                result += bullet + inlineStyled(String(line.dropFirst(2))) + "\n"
            } else if let regex = try? NSRegularExpression(pattern: "^\\d+\\. "),
                      let match = regex.firstMatch(in: line, range: NSRange(location: 0, length: (line as NSString).length)) {
                let prefix = (line as NSString).substring(with: match.range)
                var p = AttributedString(prefix)
                p.foregroundColor = .secondary
                result += p + inlineStyled(String(line.dropFirst(prefix.count))) + "\n"
            } else if line.trimmingCharacters(in: .whitespaces).isEmpty {
                result += "\n"
            } else {
                result += inlineStyled(line) + "\n"
            }
        }

        return result
    }

    /// Aplica negrita/cursiva/código en línea con marcado simple.
    private static func inlineStyled(_ text: String) -> AttributedString {
        var attr = AttributedString(text)
        applyInlineCode(to: &attr)
        applyBold(to: &attr)
        applyItalic(to: &attr)
        return attr
    }

    private static func applyInlineCode(to attr: inout AttributedString) {
        let raw = String(attr.characters)
        guard raw.contains("`") else { return }
        let pattern = "`([^`]+)`"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        let ns = raw as NSString
        let matches = regex.matches(in: raw, range: NSRange(location: 0, length: ns.length))
        for m in matches.reversed() {
            let inner = ns.substring(with: m.range(at: 1))
            if let range = attr.range(of: "`\(inner)`") {
                attr.replaceSubrange(range, with: AttributedString(inner))
                if let newRange = attr.range(of: inner) {
                    attr[newRange].font = .system(.body, design: .monospaced)
                    attr[newRange].foregroundColor = .secondary
                }
            }
        }
    }

    private static func applyBold(to attr: inout AttributedString) {
        let raw = String(attr.characters)
        guard raw.contains("**") else { return }
        let pattern = "\\*\\*([^*]+)\\*\\*"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        let ns = raw as NSString
        let matches = regex.matches(in: raw, range: NSRange(location: 0, length: ns.length))
        for m in matches.reversed() {
            let inner = ns.substring(with: m.range(at: 1))
            if let range = attr.range(of: "**\(inner)**") {
                attr.replaceSubrange(range, with: AttributedString(inner))
                if let newRange = attr.range(of: inner) {
                    attr[newRange].font = .system(.body, design: .default, weight: .bold)
                }
            }
        }
    }

    private static func applyItalic(to attr: inout AttributedString) {
        let raw = String(attr.characters)
        guard raw.contains("*") else { return }
        let pattern = "(?<!\\*)\\*([^*]+)\\*(?!\\*)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        let ns = raw as NSString
        let matches = regex.matches(in: raw, range: NSRange(location: 0, length: ns.length))
        for m in matches.reversed() {
            let inner = ns.substring(with: m.range(at: 1))
            if let range = attr.range(of: "*\(inner)*") {
                attr.replaceSubrange(range, with: AttributedString(inner))
                if let newRange = attr.range(of: inner) {
                    attr[newRange].inlinePresentationIntent = .emphasized
                }
            }
        }
    }
}
