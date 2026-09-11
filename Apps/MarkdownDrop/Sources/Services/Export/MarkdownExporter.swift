import Foundation
import UniformTypeIdentifiers
#if canImport(AppKit)
import AppKit
#endif

/// Handles exporting Markdown to files
final class MarkdownExporter {
    
    /// Export a parsed document to a Markdown file
    /// - Parameters:
    ///   - document: The parsed document to export
    ///   - destinationURL: The URL where to save the file
    /// - Returns: The URL of the exported file
    /// - Throws: ExportError
    func export(_ document: ParsedDocument, to destinationURL: URL) async throws -> URL {
        let markdownContent = document.toMarkdown()
        
        // Ensure the directory exists
        let directoryURL = destinationURL.deletingLastPathComponent()
        try createDirectoryIfNeeded(at: directoryURL)
        
        // Check if file exists and handle conflict
        let finalURL = try resolveFileConflict(for: destinationURL)
        
        // Write the content
        try markdownContent.write(to: finalURL, atomically: true, encoding: .utf8)
        
        return finalURL
    }
    
    /// Export multiple documents to Markdown files
    /// - Parameters:
    ///   - documents: Array of parsed documents
    ///   - destinationDirectory: The directory where to save the files
    ///   - fileNameGenerator: Closure to generate output file names
    /// - Returns: Array of exported URLs
    /// - Throws: ExportError
    func exportMultiple(_ documents: [ParsedDocument], to destinationDirectory: URL, 
                       fileNameGenerator: ((ParsedDocument, Int) -> String)? = nil) async throws -> [URL] {
        var exportedURLs: [URL] = []
        
        for (index, document) in documents.enumerated() {
            let fileName: String
            if let generator = fileNameGenerator {
                fileName = generator(document, index)
            } else {
                let baseName = document.metadata.fileName
                let extensionRange = baseName.range(of: ".\\(document.metadata.fileExtension)", options: .backwards)
                let base = extensionRange != nil ? String(baseName[..<extensionRange!.lowerBound]) : baseName
                fileName = "\\(base).md"
            }
            
            let destinationURL = destinationDirectory.appendingPathComponent(fileName)
            
            let exportedURL = try await export(document, to: destinationURL)
            exportedURLs.append(exportedURL)
        }
        
        return exportedURLs
    }
    
    /// Export all documents to individual files in a directory
    /// - Parameters:
    ///   - documents: Array of parsed documents
    ///   - destinationDirectory: The directory where to save the files
    ///   - useOriginalNames: Whether to use original file names
    /// - Returns: Array of exported URLs
    /// - Throws: ExportError
    func exportAllToDirectory(_ documents: [ParsedDocument], to destinationDirectory: URL, 
                              useOriginalNames: Bool = true) async throws -> [URL] {
        
        if useOriginalNames {
            return try await exportMultiple(documents, to: destinationDirectory)
        } else {
            // Generate sequential names
            return try await exportMultiple(documents, to: destinationDirectory) { document, index in
                return "document_\(index + 1).md"
            }
        }
    }
    
    /// Export all documents to a single combined Markdown file
    /// - Parameters:
    ///   - documents: Array of parsed documents
    ///   - destinationURL: The URL where to save the combined file
    ///   - separator: Separator between documents
    /// - Returns: The exported URL
    /// - Throws: ExportError
    func exportCombined(_ documents: [ParsedDocument], to destinationURL: URL, 
                        separator: String = "\n\n---\n\n") async throws -> URL {
        
        let combinedMarkdown = documents.map { $0.toMarkdown() }.joined(separator: separator)
        
        let combinedDocument = ParsedDocument(
            source: combinedMarkdown,
            metadata: DocumentMetadata(
                fileName: destinationURL.lastPathComponent,
                fileExtension: "md",
                originalURL: nil,
                encoding: "UTF-8",
                characterCount: combinedMarkdown.count,
                lineCount: combinedMarkdown.components(separatedBy: .newlines).count
            ),
            blocks: []
        )
        
        return try await export(combinedDocument, to: destinationURL)
    }
    
    /// Generate a safe output URL for a source file
    /// - Parameters:
    ///   - sourceURL: The source file URL
    ///   - destinationDirectory: The directory where to save
    /// - Returns: A URL for the output file
    func generateOutputURL(for sourceURL: URL, in destinationDirectory: URL) -> URL {
        let fileName = sourceURL.lastPathComponent
        let extensionRange = fileName.range(of: ".\\(sourceURL.pathExtension)", options: .backwards)
        let baseName = extensionRange != nil ? String(fileName[..<extensionRange!.lowerBound]) : fileName
        return destinationDirectory.appendingPathComponent("\\(baseName).md")
    }
    
    /// Generate a unique URL if the original already exists
    /// - Parameters:
    ///   - originalURL: The original destination URL
    /// - Returns: A unique URL
    func generateUniqueURL(from originalURL: URL) -> URL {
        var counter = 2
        var newURL = originalURL
        
        let directory = originalURL.deletingLastPathComponent()
        let fileName = originalURL.lastPathComponent
        let extensionRange = fileName.range(of: ".md", options: .backwards)
        let baseName = extensionRange != nil ? String(fileName[..<extensionRange!.lowerBound]) : fileName
        
        while FileManager.default.fileExists(atPath: newURL.path) {
            let newFileName = "\\(baseName)-\(counter).md"
            newURL = directory.appendingPathComponent(newFileName)
            counter += 1
        }
        
        return newURL
    }
    
    private func createDirectoryIfNeeded(at url: URL) throws {
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) {
            if isDirectory.boolValue {
                return
            }
            // File exists but is not a directory
            throw ExportError.directoryConflict(url)
        }
        
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
    
    private func resolveFileConflict(for url: URL) throws -> URL {
        var isDirectory: ObjCBool = false
        
        if !FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) {
            return url
        }
        
        if isDirectory.boolValue {
            throw ExportError.directoryConflict(url)
        }
        
        // File exists, generate unique name
        return generateUniqueURL(from: url)
    }
}

enum ExportError: Error {
    case fileWriteFailed(URL, Error)
    case directoryConflict(URL)
    case permissionDenied(URL)
    case invalidDestination(URL)
    
    var localizedDescription: String {
        switch self {
        case .fileWriteFailed(let url, let error):
            return "Failed to write file at \(url.path): \(error.localizedDescription)"
        case .directoryConflict(let url):
            return "Directory conflict at \(url.path)"
        case .permissionDenied(let url):
            return "Permission denied for \(url.path)"
        case .invalidDestination(let url):
            return "Invalid destination: \(url.path)"
        }
    }
}

/// Clipboard utilities for copying Markdown
final class ClipboardManager {
    static let shared = ClipboardManager()
    
    private init() {}
    
    /// Copy text to clipboard
    func copyToClipboard(_ text: String) {
        #if os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        #endif
    }
    
    /// Copy multiple strings to clipboard as a single string
    func copyToClipboard(_ strings: [String]) {
        let combined = strings.joined(separator: "\n\n---\n\n")
        copyToClipboard(combined)
    }
}
