import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// ViewModel for managing document processing
@MainActor
final class DocumentViewModel: ObservableObject {
    @Published var fileItems: [FileItem] = []
    @Published var selectedFileItem: FileItem?
    @Published var isProcessing = false
    @Published var isBatchProcessing = false
    @Published var batchProgress: Double = 0.0
    @Published var batchProcessedCount: Int = 0
    @Published var batchTotalCount: Int = 0
    @Published var errorMessage: String?
    
    private let parserRegistry = ParserRegistry.shared
    private let markdownExporter = MarkdownExporter()
    private var batchProcessingTask: Task<Void, Never>?
    
    /// Cancel batch processing
    func cancelBatchProcessing() {
        batchProcessingTask?.cancel()
        batchProcessingTask = nil
        isBatchProcessing = false
        batchProgress = 0.0
        batchProcessedCount = 0
        batchTotalCount = 0
    }
    
    deinit {
        cancelBatchProcessing()
    }
    
    /// Add files from URLs
    func addFiles(from urls: [URL]) {
        Task {
            await addFilesAsync(urls)
        }
    }
    
    /// Process a single file
    func processFile(_ fileItem: FileItem) {
        Task {
            await processFileAsync(fileItem)
        }
    }
    
    /// Process all pending files
    func processAllFiles() {
        Task {
            await processAllFilesAsync()
        }
    }
    
    /// Process all files in batch mode with progress tracking
    func processAllFilesInBatch() {
        // Cancel any existing batch processing
        cancelBatchProcessing()
        
        // Get pending files
        let pendingItems = fileItems.filter { 
            if case .pending = $0.state { return true }
            return false
        }
        
        guard !pendingItems.isEmpty else { return }
        
        // Set up batch state
        isBatchProcessing = true
        batchTotalCount = pendingItems.count
        batchProcessedCount = 0
        batchProgress = 0.0
        
        // Start batch processing
        batchProcessingTask = Task {
            await processFileItemsInBatch(pendingItems)
            
            // Clean up
            await MainActor.run {
                isBatchProcessing = false
                batchProcessingTask = nil
            }
        }
    }
    
    /// Get the Markdown content for the selected file
    var selectedMarkdown: String? {
        guard let selectedFileItem = selectedFileItem else { return nil }
        
        switch selectedFileItem.state {
        case .converted(let document):
            return document.toMarkdown()
        default:
            return nil
        }
    }
    
    /// Get all converted documents
    var convertedDocuments: [ParsedDocument] {
        return fileItems.compactMap { fileItem in
            switch fileItem.state {
            case .converted(let document):
                return document
            default:
                return nil
            }
        }
    }
    
    /// Get all Markdown content as a single string
    var allMarkdown: String {
        return convertedDocuments.map { $0.toMarkdown() }.joined(separator: "\n\n---\n\n")
    }
    
    /// Copy selected Markdown to clipboard
    func copySelectedToClipboard() {
        guard let markdown = selectedMarkdown else { return }
        ClipboardManager.shared.copyToClipboard(markdown)
    }
    
    /// Copy all Markdown to clipboard
    func copyAllToClipboard() {
        let allMarkdown = fileItems.compactMap { fileItem -> String? in
            switch fileItem.state {
            case .converted(let document):
                return document.toMarkdown()
            default:
                return nil
            }
        }
        ClipboardManager.shared.copyToClipboard(allMarkdown)
    }
    
    /// Save selected document to file
    func saveSelectedToFile() async throws -> URL? {
        guard let selectedFileItem = selectedFileItem else { return nil }
        
        switch selectedFileItem.state {
        case .converted(let document):
            // Use the same directory as the original file
            let originalDirectory = selectedFileItem.url.deletingLastPathComponent()
            let outputURL = markdownExporter.generateOutputURL(for: selectedFileItem.url, in: originalDirectory)
            
            let savedURL = try await markdownExporter.export(document, to: outputURL)
            return savedURL
        default:
            return nil
        }
    }
    
    /// Save all documents to files in a specified directory
    func saveAllToFile(in directory: URL) async throws -> [URL] {
        let documents = convertedDocuments
        
        return try await markdownExporter.exportAllToDirectory(documents, to: directory)
    }
    
    /// Export all documents to a single Markdown file
    func saveAllToSingleFile(in directory: URL, fileName: String = "all_documents.md") async throws -> URL {
        return try await exportAllToSingleFile(in: directory, fileName: fileName)
    }
    
    /// Export all documents to a single file
    func exportAllToSingleFile(in directory: URL, fileName: String) async throws -> URL {
        let combinedMarkdown = allMarkdown
        let outputURL = directory.appendingPathComponent(fileName)
        
        let document = ParsedDocument(
            source: combinedMarkdown,
            metadata: DocumentMetadata(
                fileName: fileName,
                fileExtension: "md",
                originalURL: nil,
                encoding: "UTF-8",
                characterCount: combinedMarkdown.count,
                lineCount: combinedMarkdown.components(separatedBy: .newlines).count
            ),
            blocks: []
        )
        
        return try await markdownExporter.export(document, to: outputURL)
    }
    
    /// Select a directory for saving all files
    func selectOutputDirectory() async -> URL? {
        #if os(macOS)
        return await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                let openPanel = NSOpenPanel()
                openPanel.title = "Seleccionar carpeta de destino"
                openPanel.showsResizeIndicator = true
                openPanel.showsHiddenFiles = false
                openPanel.canChooseDirectories = true
                openPanel.canChooseFiles = false
                openPanel.allowsMultipleSelection = false
                
                if openPanel.runModal() == .OK, let url = openPanel.url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
        #else
        return nil
        #endif
    }
    
    /// Check if a URL can be parsed
    func canParse(url: URL) -> Bool {
        parserRegistry.canParse(url)
    }
    
    /// Get supported file types for drag and drop
    var supportedUTTypes: [UTType] {
        parserRegistry.allSupportedUTTypes
    }
    
    /// Clear all files
    func clearAllFiles() {
        fileItems = []
        selectedFileItem = nil
        errorMessage = nil
    }
    
    /// Remove a specific file
    func removeFile(_ fileItem: FileItem) {
        fileItems.removeAll { $0.id == fileItem.id }
        if selectedFileItem?.id == fileItem.id {
            selectedFileItem = nil
        }
    }

    /// Copy the file system path of a file item to the clipboard.
    func copyFilePath(_ fileItem: FileItem) {
        let path = fileItem.url.path
        ClipboardManager.shared.copyToClipboard(path)
    }

    /// Retry processing a file that previously failed or was incompatible.
    func retryFile(_ fileItem: FileItem) {
        guard let index = fileItems.firstIndex(where: { $0.id == fileItem.id }) else { return }
        fileItems[index].state = .pending
        let item = fileItems[index]
        Task { await processFileItem(item) }
    }

    /// Clear the last error message shown to the user.
    func dismissError() {
        errorMessage = nil
    }
    
    // MARK: - Private Methods
    
    private func addFilesAsync(_ urls: [URL]) async {
        await MainActor.run {
            // Filter out duplicates
            let existingURLs = Set(fileItems.map { $0.url })
            let newURLs = urls.filter { !existingURLs.contains($0) }
            
            // Create new file items
            let newItems = newURLs.map { FileItem(url: $0) }
            fileItems.append(contentsOf: newItems)
            
            // Select the first new item
            if let firstNew = newItems.first {
                selectedFileItem = firstNew
            }
        }
        
        // Process the new files
        await processFileItems(newURLs.map { FileItem(url: $0) })
    }
    
    private func processFileAsync(_ fileItem: FileItem) async {
        if case .pending = fileItem.state {
            await processFileItem(fileItem)
        }
    }
    
    private func processAllFilesAsync() async {
        let pendingItems = fileItems.filter { 
            if case .pending = $0.state { return true }
            return false
        }
        
        await processFileItems(pendingItems)
    }
    
    private func processFileItemsInBatch(_ items: [FileItem]) async {
        await MainActor.run {
            isBatchProcessing = true
            batchTotalCount = items.count
            batchProcessedCount = 0
            batchProgress = 0.0
        }
        
        // Process files sequentially with progress updates
        for (index, fileItem) in items.enumerated() {
            // Check if cancelled
            if Task.isCancelled {
                await MainActor.run {
                    isBatchProcessing = false
                }
                return
            }
            
            // Process the file
            await processFileItem(fileItem)
            
            // Update progress
            await MainActor.run {
                batchProcessedCount = index + 1
                batchProgress = Double(index + 1) / Double(items.count)
            }
        }
        
        await MainActor.run {
            isBatchProcessing = false
        }
    }
    
    private func processFileItems(_ items: [FileItem]) async {
        await MainActor.run {
            isProcessing = true
        }
        
        // Process files concurrently but with controlled concurrency
        // Limit to 4 concurrent operations to avoid overwhelming the system
        let concurrencyLimit = 4
        var tasks: [Task<Void, Never>] = []
        
        for fileItem in items {
            // If we have too many tasks running, wait for one to complete
            if tasks.count >= concurrencyLimit {
                let completedTask = await withTaskGroup(of: Void.self) { group in
                    for task in tasks {
                        group.addTask {
                            await task.value
                        }
                    }
                }
                tasks.removeAll { $0.isCancelled }
            }
            
            // Start new task
            let task = Task {
                await processFileItem(fileItem)
            }
            tasks.append(task)
        }
        
        // Wait for all remaining tasks
        await withTaskGroup(of: Void.self) { group in
            for task in tasks {
                group.addTask {
                    await task.value
                }
            }
        }
        
        await MainActor.run {
            isProcessing = false
        }
    }
    
    private func processFileItem(_ fileItem: FileItem) async {
        let url = fileItem.url
        
        // Find parser
        guard let parser = parserRegistry.parser(for: url) else {
            await MainActor.run {
                if let index = fileItems.firstIndex(where: { $0.id == fileItem.id }) {
                    fileItems[index].state = .incompatible
                }
            }
            return
        }
        
        // Update state to processing
        await MainActor.run {
            if let index = fileItems.firstIndex(where: { $0.id == fileItem.id }) {
                fileItems[index].state = .processing
            }
        }
        
        do {
            // Parse the document
            let document = try await parser.parse(url)
            
            await MainActor.run {
                if let index = fileItems.firstIndex(where: { $0.id == fileItem.id }) {
                    fileItems[index].state = .converted(document)
                }
                
                // Select this file if none is selected
                if selectedFileItem == nil {
                    selectedFileItem = fileItem
                }
            }
        } catch {
            await MainActor.run {
                if let index = fileItems.firstIndex(where: { $0.id == fileItem.id }) {
                    fileItems[index].state = .error(error.localizedDescription)
                }
                errorMessage = error.localizedDescription
            }
        }
    }
}
