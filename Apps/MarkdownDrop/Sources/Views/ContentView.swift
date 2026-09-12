import SwiftUI
import UniformTypeIdentifiers

/// Vista principal refactorizada.
///
/// Cambios de diseño (fases 2 y 3 del plan):
/// - `NavigationSplitView` nativo en lugar del `SplitView` artesanal.
/// - Cabecera duplicada eliminada; acciones centralizadas en `Toolbar`.
/// - Feedback visual de drag-over (`isTargeted`).
/// - Banner de error accionable.
/// - Usa `FileRow` y `DocumentPreviewView` (context menus funcionales, error accionable).
struct ContentView: View {
    @StateObject private var viewModel = DocumentViewModel()
    @State private var showFileImporter = false
    @State private var showSavePanel = false
    @State private var showExportAllPanel = false
    @State private var showSaveAllPanel = false
    @State private var isDropTargeted = false

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSubtitle(subtitle)
        } detail: {
            detail
        }
        .toolbar { toolbarContent }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: viewModel.supportedUTTypes,
            allowsMultipleSelection: true
        ) { result in
            handleFileImport(result: result)
        }
        .fileExporter(
            isPresented: $showSavePanel,
            document: SaveDocument(text: viewModel.selectedMarkdown ?? ""),
            contentType: .markdown,
            defaultFilename: defaultFilename
        ) { result in
            handleFileExport(result: result)
        }
        .fileExporter(
            isPresented: $showExportAllPanel,
            document: SaveDocument(text: viewModel.allMarkdown),
            contentType: .markdown,
            defaultFilename: "all_documents.md"
        ) { result in
            handleExportAll(result: result)
        }
        .fileExporter(
            isPresented: $showSaveAllPanel,
            document: SaveDocument(text: viewModel.allMarkdown),
            contentType: .markdown,
            defaultFilename: "all_documents.md"
        ) { result in
            handleSaveAll(result: result)
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
        .overlay(alignment: .top) {
            if let errorMessage = viewModel.errorMessage {
                ErrorBanner(message: errorMessage) {
                    viewModel.dismissError()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
        .onReceive(NotificationCenter.default.publisher(for: .openFilesCommand)) { _ in
            showFileImporter = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .processAllCommand)) { _ in
            if !viewModel.isBatchProcessing { viewModel.processAllFilesInBatch() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .copyAllCommand)) { _ in
            viewModel.copyAllToClipboard()
        }
        .onReceive(NotificationCenter.default.publisher(for: .clearAllCommand)) { _ in
            viewModel.clearAllFiles()
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            if viewModel.isBatchProcessing {
                batchProgressView
                Divider()
            }

            if viewModel.fileItems.isEmpty {
                EmptyStateView(
                    symbolName: "tray",
                    title: NSLocalizedString("sidebar.empty.title", value: "Sin documentos", comment: "Sidebar vacío"),
                    message: NSLocalizedString("sidebar.empty.message", value: "Arrastra archivos aquí o usa ⌘O", comment: "Sidebar vacío mensaje")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.fileItems, selection: $viewModel.selectedFileItem) { fileItem in
                    FileRow(
                        fileItem: fileItem,
                        onCopyPath: { viewModel.copyFilePath(fileItem) },
                        onRemove: { viewModel.removeFile(fileItem) },
                        onRetry: { viewModel.retryFile(fileItem) }
                    )
                    .tag(fileItem)
                }
                .listStyle(.plain)
                .contextMenu {
                    Button {
                        viewModel.clearAllFiles()
                    } label: {
                        Label(NSLocalizedString("sidebar.clearAll", value: "Limpiar todo", comment: "Limpiar todo"), systemImage: "trash")
                    }
                    .disabled(viewModel.fileItems.isEmpty)

                    if viewModel.isBatchProcessing {
                        Button {
                            viewModel.cancelBatchProcessing()
                        } label: {
                            Label(NSLocalizedString("sidebar.cancelBatch", value: "Cancelar procesamiento", comment: "Cancelar lote"), systemImage: "xmark.circle")
                        }
                    } else {
                        Button {
                            viewModel.processAllFilesInBatch()
                        } label: {
                            Label(NSLocalizedString("sidebar.processAll", value: "Procesar todo", comment: "Procesar todo"), systemImage: "play.circle")
                        }
                        .disabled(!hasPendingFiles)
                    }
                }
            }
        }
        .navigationTitle(NSLocalizedString("app.title", value: "Documentos", comment: "Título navegación documentos"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.clearAllFiles()
                } label: {
                    Image(systemName: "trash")
                }
                .disabled(viewModel.fileItems.isEmpty)
                .help(NSLocalizedString("sidebar.clearAll", value: "Limpiar todo", comment: "Limpiar todo"))
                .accessibilityLabel(NSLocalizedString("sidebar.clearAll", value: "Limpiar todo", comment: "Limpiar todo"))
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        if let selected = viewModel.selectedFileItem {
            DocumentPreviewView(
                fileItem: selected,
                markdown: viewModel.selectedMarkdown,
                onRetry: { viewModel.retryFile(selected) },
                onRemove: { viewModel.removeFile(selected) }
            )
            .overlay(dropOverlay)
        } else {
            EmptyStateView(
                symbolName: "doc.text.magnifyingglass",
                title: NSLocalizedString("detail.empty.title", value: "Arrastra documentos aquí", comment: "Detail vacío"),
                message: NSLocalizedString("detail.empty.message", value: "Soportado: TXT, HTML, PDF, DOCX, Imágenes", comment: "Detail vacío mensaje"),
                actionTitle: NSLocalizedString("detail.empty.action", value: "Seleccionar archivos…", comment: "Detail vacío acción"),
                action: { showFileImporter = true }
            )
            .overlay(dropOverlay)
        }
    }

    /// Resaltado visual cuando se arrastra archivos sobre la ventana.
    private var dropOverlay: some View {
        Group {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: AppDesign.Radius.lg, style: .continuous)
                    .strokeBorder(AppDesign.statusColor(for: .processing), lineWidth: 3)
                    .background(AppDesign.statusColor(for: .processing).opacity(0.08))
                    .padding(AppDesign.Spacing.xs)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    // MARK: - Batch progress

    private var batchProgressView: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
            HStack {
                Text(String(
                    format: NSLocalizedString("batch.progress", value: "Procesando %d/%d archivos", comment: "Progreso lote"),
                    viewModel.batchProcessedCount,
                    viewModel.batchTotalCount
                ))
                .font(.caption)
                Spacer()
                Text("(\(Int(viewModel.batchProgress * 100))%)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            ProgressView(value: viewModel.batchProgress)
                .progressViewStyle(.linear)
                .controlSize(.small)
        }
        .padding(.horizontal, AppDesign.Spacing.lg)
        .padding(.vertical, AppDesign.Spacing.sm)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                showFileImporter = true
            } label: {
                Label(NSLocalizedString("toolbar.open", value: "Abrir", comment: "Abrir"), systemImage: "folder")
            }
            .help(NSLocalizedString("toolbar.open", value: "Abrir", comment: "Abrir"))
            .accessibilityLabel(NSLocalizedString("toolbar.open", value: "Abrir", comment: "Abrir"))

            if viewModel.isProcessing || viewModel.isBatchProcessing {
                ProgressView().controlSize(.small)
            }

            if !viewModel.fileItems.isEmpty {
                Button {
                    viewModel.copyAllToClipboard()
                } label: {
                    Label(NSLocalizedString("toolbar.copyAll", value: "Copiar todo", comment: "Copiar todo"), systemImage: "doc.on.doc")
                }
                .disabled(!hasConvertedFiles)
                .accessibilityLabel(NSLocalizedString("toolbar.copyAll", value: "Copiar todo", comment: "Copiar todo"))

                if viewModel.isBatchProcessing {
                    Button {
                        viewModel.cancelBatchProcessing()
                    } label: {
                        Label(NSLocalizedString("toolbar.cancel", value: "Cancelar", comment: "Cancelar"), systemImage: "xmark.circle")
                    }
                    .accessibilityLabel(NSLocalizedString("toolbar.cancel", value: "Cancelar", comment: "Cancelar"))
                } else {
                    Button {
                        viewModel.processAllFilesInBatch()
                    } label: {
                        Label(NSLocalizedString("toolbar.processAll", value: "Procesar todo", comment: "Procesar todo"), systemImage: "play.circle")
                    }
                    .disabled(!hasPendingFiles)
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                    .accessibilityLabel(NSLocalizedString("toolbar.processAll", value: "Procesar todo", comment: "Procesar todo"))

                    Menu {
                        Button {
                            showExportAllPanel = true
                        } label: {
                            Label(NSLocalizedString("toolbar.exportAllFile", value: "Exportar todo a un archivo", comment: "Exportar todo archivo"), systemImage: "doc")
                        }
                        Button {
                            showSaveAllPanel = true
                        } label: {
                            Label(NSLocalizedString("toolbar.saveAllFolder", value: "Guardar todo en carpeta", comment: "Guardar todo carpeta"), systemImage: "folder")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .menuStyle(.borderlessButton)
                    .accessibilityLabel(NSLocalizedString("toolbar.more", value: "Más acciones", comment: "Más acciones"))
                }
            }

            Divider()

            if viewModel.selectedMarkdown != nil {
                Button {
                    viewModel.copySelectedToClipboard()
                } label: {
                    Image(systemName: "doc.on.clipboard")
                }
                .help(NSLocalizedString("toolbar.copy", value: "Copiar Markdown", comment: "Copiar Markdown"))
                .accessibilityLabel(NSLocalizedString("toolbar.copy", value: "Copiar Markdown", comment: "Copiar Markdown"))

                Button {
                    showSavePanel = true
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
                .help(NSLocalizedString("toolbar.save", value: "Guardar como…", comment: "Guardar como"))
                .keyboardShortcut("s", modifiers: .command)
                .accessibilityLabel(NSLocalizedString("toolbar.save", value: "Guardar como…", comment: "Guardar como"))
            }
        }
    }

    // MARK: - Helpers

    private var subtitle: String {
        if viewModel.fileItems.isEmpty {
            return NSLocalizedString("app.subtitle.empty", value: "Arrastra documentos para convertir a Markdown", comment: "Subtítulo vacío")
        }
        return String(
            format: NSLocalizedString("app.subtitle.count", value: "%d documento(s)", comment: "Subtítulo con conteo"),
            viewModel.fileItems.count
        )
    }

    private var defaultFilename: String {
        viewModel.selectedFileItem?.fileName.replacingOccurrences(
            of: ".\(viewModel.selectedFileItem?.fileExtension ?? "")$",
            with: ".md",
            options: .regularExpression
        ) ?? "document.md"
    }

    private var hasPendingFiles: Bool {
        viewModel.fileItems.contains { if case .pending = $0.state { return true }; return false }
    }

    private var hasConvertedFiles: Bool {
        viewModel.fileItems.contains { if case .converted = $0.state { return true }; return false }
    }

    // MARK: - Drop handling

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        Task { await processDroppedItems(providers: providers) }
        return true
    }

    private func processDroppedItems(providers: [NSItemProvider]) async {
        var urls: [URL] = []
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                do {
                    let data = try await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil)
                    if let urlData = data as? Data,
                       let url = URL(dataRepresentation: urlData, relativeTo: nil) {
                        urls.append(url)
                    }
                } catch {
                    await MainActor.run {
                        viewModel.errorMessage = error.localizedDescription
                    }
                }
            }
        }
        if !urls.isEmpty {
            await MainActor.run {
                viewModel.addFiles(from: urls)
            }
        }
    }

    private func handleFileImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            viewModel.addFiles(from: urls)
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func handleFileExport(result: Result<URL, Error>) {
        switch result {
        case .success:
            break
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func handleExportAll(result: Result<URL, Error>) {
        switch result {
        case .success:
            break
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func handleSaveAll(result: Result<URL, Error>) {
        switch result {
        case .success:
            break
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

// MARK: - Save Document (FileDocument for fileExporter)

struct SaveDocument: FileDocument {
    var text: String

    init(text: String = "") {
        self.text = text
    }

    static var readableContentTypes: [UTType] { [.markdown] }
    static var writableContentTypes: [UTType] { [.markdown] }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let string = String(data: data, encoding: .utf8)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = string
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = text.data(using: .utf8)!
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - UTType helpers

extension UTType {
    static var markdown = UTType(exportedAs: "net.daringfireball.markdown")
}
