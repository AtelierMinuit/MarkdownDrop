import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// ViewModel for managing document processing
@MainActor
final class DocumentViewModel: ObservableObject {
    @Published var fileItems: [FileItem] = []
    @Published var selectedFileItem: FileItem?
    @Published var isProcessing = false
    @Published var errorMessage: String?
    
    private let parserRegistry = ParserRegistry.shared
    private let markdownExporter = MarkdownExporter()
    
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
    
    /// Save all documents to files
    func saveAllToFile(in directory: URL) async throws -> [URL] {
        let documents = fileItems.compactMap { fileItem -> ParsedDocument? in
            switch fileItem.state {
            case .converted(let document):
                return document
            default:
                return nil
            }
        }
        
        return try await markdownExporter.exportMultiple(documents, to: directory)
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
    
    private func processFileItems(_ items: [FileItem]) async {
        await MainActor.run {
            isProcessing = true
        }
        
        // Process files concurrently but with controlled concurrency
        let tasks = items.map { fileItem -> Task<Void, Never> in
            Task {
                await processFileItem(fileItem)
            }
        }
        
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
