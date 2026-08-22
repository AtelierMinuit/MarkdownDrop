import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var viewModel = DocumentViewModel()
    @State private var showFileImporter = false
    @State private var showSavePanel = false
    @State private var showExportAllPanel = false
    @State private var showSaveAllPanel = false
    @State private var saveURL: URL?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(.windowBackgroundColor))
                    .border(Color.gray.opacity(0.2), width: 1, edges: [.bottom])
                
                // Batch progress bar (if processing)
                if viewModel.isBatchProcessing {
                    batchProgressView
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(.controlBackgroundColor))
                        .border(Color.gray.opacity(0.2), width: 1, edges: [.bottom])
                }
                
                // Main content area
                if viewModel.fileItems.isEmpty {
                    // Empty state
                    emptyStateView
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Files list and preview
                    SplitView {
                        // Files list
                        filesListView
                            .frame(minWidth: 200, idealWidth: 250, maxWidth: 300)
                        
                        // Preview area
                        previewView
                            .frame(minWidth: 200)
                    }
                }
            }
            .navigationTitle("Markdown Drop")
            .navigationSubtitle("Arrastra documentos para convertir a Markdown")
            .toolbar {
                toolbarContent
            }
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
                defaultFilename: viewModel.selectedFileItem?.fileName.replacingOccurrences(
                    of: ".\\(viewModel.selectedFileItem?.fileExtension ?? "")$",
                    with: ".md",
                    options: .regularExpression
                ) ?? "document.md"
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
            .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                handleDrop(providers: providers)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Markdown Drop")
                    .font(.headline)
                Text("Convierte documentos a Markdown")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                if viewModel.isProcessing || viewModel.isBatchProcessing {
                    ProgressView()
                        .controlSize(.small)
                }
                
                Button(action: { showFileImporter = true }) {
                    Image(systemName: "folder")
                    Text("Abrir")
                }
                
                if !viewModel.fileItems.isEmpty {
                    Button(action: viewModel.copyAllToClipboard) {
                        Image(systemName: "doc.on.doc")
                        Text("Copiar todo")
                    }
                    .disabled(viewModel.fileItems.filter { 
                        if case .converted = $0.state { return true }
                        return false
                    }.isEmpty)
                    
                    if viewModel.isBatchProcessing {
                        Button(action: viewModel.cancelBatchProcessing) {
                            Image(systemName: "xmark.circle")
                            Text("Cancelar")
                        }
                    } else {
                        Button(action: viewModel.processAllFilesInBatch) {
                            Image(systemName: "play.circle")
                            Text("Procesar todo")
                        }
                        .disabled(viewModel.fileItems.filter { 
                            if case .pending = $0.state { return true }
                            return false
                        }.isEmpty)
                        
                        Menu {
                            Button(action: { showExportAllPanel = true }) {
                                Label("Exportar todo a un archivo", systemImage: "doc")
                            }
                            
                            Button(action: { showSaveAllPanel = true }) {
                                Label("Guardar todo en carpeta", systemImage: "folder")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .menuStyle(.borderlessButton)
                    }
                }
            }
        }
    }
    
    private var batchProgressView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Procesando \(viewModel.batchProcessedCount)/\(viewModel.batchTotalCount) archivos")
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
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("Arrastra documentos aquí")
                    .font(.title2)
                
                Text("Soportado: TXT, HTML, PDF, DOCX, Imágenes")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Button(action: { showFileImporter = true }) {
                Text("Seleccionar archivos...")
            }
            .buttonStyle(.link)
            
            Spacer()
        }
        .multilineTextAlignment(.center)
        .padding()
    }
    
    private var filesListView: some View {
        List(viewModel.fileItems, selection: $viewModel.selectedFileItem) { fileItem in
            FileRowView(fileItem: fileItem)
                .tag(fileItem)
        }
        .listStyle(.plain)
        .navigationTitle("Documentos")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: viewModel.clearAllFiles) {
                    Image(systemName: "trash")
                }
                .disabled(viewModel.fileItems.isEmpty)
            }
        }
        .contextMenu {
            Button(action: viewModel.clearAllFiles) {
                Label("Limpiar todo", systemImage: "trash")
            }
            .disabled(viewModel.fileItems.isEmpty)
            
            if viewModel.isBatchProcessing {
                Button(action: viewModel.cancelBatchProcessing) {
                    Label("Cancelar procesamiento", systemImage: "xmark.circle")
                }
            } else {
                Button(action: viewModel.processAllFilesInBatch) {
                    Label("Procesar todo", systemImage: "play.circle")
                }
                .disabled(viewModel.fileItems.filter { 
                    if case .pending = $0.state { return true }
                    return false
                }.isEmpty)
            }
        }
    }
    
    private var previewView: some View {
        Group {
            if let selectedFileItem = viewModel.selectedFileItem {
                PreviewContentView(fileItem: selectedFileItem, markdown: viewModel.selectedMarkdown)
            } else {
                Text("Selecciona un documento")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private var toolbarContent: some ToolbarContent {
        ToolbarContent {
            ToolbarItemGroup(placement: .primaryAction) {
                if viewModel.selectedMarkdown != nil {
                    Button(action: viewModel.copySelectedToClipboard) {
                        Image(systemName: "doc.on.clipboard")
                    }
                    .help("Copiar Markdown")
                    
                    Button(action: { showSavePanel = true }) {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .help("Guardar como...")
                }
            }
        }
    }
    
    // MARK: - Drop Handling
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        Task {
            await processDroppedItems(providers: providers)
        }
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
                    print("Error loading dropped item: \(error)")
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
        case .success(let url):
            print("File saved to: \(url.path)")
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }
    
    private func handleExportAll(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            print("All documents exported to: \(url.path)")
        case .failure(let error):
            viewModel.errorMessage = error.localizedDescription
        }
    }
    
    private func handleSaveAll(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            print("All documents saved to: \(url.path)")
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

// MARK: - Helper Views

struct FileRowView: View {
    let fileItem: FileItem
    
    var body: some View {
        HStack(spacing: 8) {
            // File icon
            fileIcon
                .foregroundColor(iconColor)
            
            // File info
            VStack(alignment: .leading, spacing: 2) {
                Text(fileItem.fileName)
                    .font(.body)
                    .lineLimit(1)
                
                statusText
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Status indicator
            statusIndicator
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button(action: {}) {
                Label("Copiar ruta", systemImage: "doc.on.clipboard")
            }
            
            Button(action: {}) {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }
    
    private var fileIcon: some View {
        Group {
            switch fileItem.fileExtension.lowercased() {
            case "txt":
                Image(systemName: "doc.text")
            case "html", "htm":
                Image(systemName: "doc.html")
            case "md", "markdown":
                Image(systemName: "doc.text")
            case "pdf":
                Image(systemName: "doc.fill")
            case "docx":
                Image(systemName: "doc.text.below.ecg")
            case "png", "jpg", "jpeg", "heic", "heif", "tiff", "bmp", "gif":
                Image(systemName: "photo")
            default:
                Image(systemName: "doc")
            }
        }
    }
    
    private var iconColor: Color {
        switch fileItem.state {
        case .pending: return .secondary
        case .processing: return .blue
        case .converted: return .green
        case .incompatible: return .orange
        case .error: return .red
        }
    }
    
    private var statusText: some View {
        Group {
            switch fileItem.state {
            case .pending:
                Text("Pendiente")
            case .processing:
                Text("Procesando...")
            case .converted:
                Text("Convertido")
            case .incompatible:
                Text("No compatible")
            case .error(let message):
                Text("Error: \(message)")
                    .foregroundColor(.red)
            }
        }
    }
    
    private var statusIndicator: some View {
        Group {
            switch fileItem.state {
            case .pending:
                Image(systemName: "circle")
                    .foregroundColor(.clear)
            case .processing:
                ProgressView()
                    .controlSize(.small)
            case .converted:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            case .incompatible:
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
            case .error:
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
            }
        }
    }
}

struct PreviewContentView: View {
    let fileItem: FileItem
    let markdown: String?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with filename
            HStack {
                Text(fileItem.fileName)
                    .font(.headline)
                
                Spacer()
                
                statusBadge
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(.controlBackgroundColor))
            .border(Color.gray.opacity(0.2), width: 1, edges: [.bottom])
            
            // Content
            if let markdown = markdown, !markdown.isEmpty {
                ScrollView {
                    Text(markdown)
                        .textSelection(.enabled)
                        .font(.system(.body, design: .monospaced))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    
                    statusMessage
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private var statusBadge: some View {
        Group {
            switch fileItem.state {
            case .pending:
                Text("Pendiente")
                    .font(.caption)
                    .foregroundColor(.secondary)
            case .processing:
                ProgressView()
                    .controlSize(.small)
            case .converted:
                Text("Convertido")
                    .font(.caption)
                    .foregroundColor(.green)
            case .incompatible:
                Text("No compatible")
                    .font(.caption)
                    .foregroundColor(.orange)
            case .error:
                Text("Error")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
    
    private var statusMessage: some View {
        Group {
            switch fileItem.state {
            case .pending:
                Text("Esperando para procesar...")
            case .processing:
                Text("Procesando...")
            case .converted:
                Text("Listo")
            case .incompatible:
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                    Text("Formato no compatible")
                    Text("Soportado: TXT, HTML, PDF, DOCX, Imágenes")
                        .font(.caption)
                }
            case .error(let message):
                VStack(spacing: 8) {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 48))
                    Text("Error al procesar")
                    Text(message)
                        .font(.caption)
                }
            }
        }
    }
}

// MARK: - Save Document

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

// MARK: - View Extensions

extension UTType {
    static var markdown = UTType(exportedAs: "net.daringfireball.markdown")
}

// MARK: - Edge Border Modifier

struct EdgeBorder: Shape {
    var width: CGFloat
    var edges: [Edge]
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for edge in edges {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var width = rect.width
            var height: CGFloat = 0
            
            switch edge {
            case .top:
                y = 0
                height = width
            case .bottom:
                y = rect.height - width
                height = width
            case .leading:
                width = height
                height = rect.height
            case .trailing:
                x = rect.width - width
                width = height
                height = rect.height
            }
            
            path.addRect(CGRect(x: x, y: y, width: width, height: height))
        }
        return path
    }
}

extension View {
    func border<S>(_ content: S, width: CGFloat = 1, edges: [Edge] = Edge.Set.all) -> some View where S : ShapeStyle {
        overlay(EdgeBorder(width: width, edges: edges).stroke(content))
    }
}
