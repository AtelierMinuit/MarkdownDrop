import Foundation
import UniformTypeIdentifiers

/// Protocol for document parsers
protocol DocumentParser {
    /// Check if this parser can handle the given URL
    func canParse(_ url: URL) -> Bool
    
    /// Parse the document at the given URL
    func parse(_ url: URL) async throws -> ParsedDocument
    
    /// Get the supported file extensions
    var supportedExtensions: [String] { get }
    
    /// Get the supported UTTypes
    var supportedUTTypes: [UTType] { get }
}

/// Parser registry to manage all available parsers
final class ParserRegistry {
    static let shared = ParserRegistry()
    
    private var parsers: [DocumentParser] = []
    
    private init() {
        // Register built-in parsers
        registerParser(TXTParser())
        registerParser(HTMLParser())
        
        // Register additional parsers
        #if canImport(PDFKit)
        registerParser(PDFParser())
        #endif
        
        registerParser(DOCXParser())
        
        // Register image parser for OCR
        #if canImport(Vision) && canImport(AppKit)
        registerParser(ImageParser())
        #endif
    }
    
    func registerParser(_ parser: DocumentParser) {
        parsers.append(parser)
    }
    
    /// Find a parser that can handle the given URL
    func parser(for url: URL) -> DocumentParser? {
        parsers.first { $0.canParse(url) }
    }
    
    /// Check if any parser can handle the given URL
    func canParse(_ url: URL) -> Bool {
        parser(for: url) != nil
    }
    
    /// Get all supported file extensions
    var allSupportedExtensions: [String] {
        parsers.flatMap { $0.supportedExtensions }
    }
    
    /// Get all supported UTTypes
    var allSupportedUTTypes: [UTType] {
        parsers.flatMap { $0.supportedUTTypes }
    }
    
    /// Get parsers for specific file types
    var textParsers: [DocumentParser] {
        parsers.filter { parser in
            parser.supportedExtensions.contains(where: { ["txt", "html", "pdf", "docx"].contains($0) })
        }
    }
    
    var imageParsers: [DocumentParser] {
        parsers.filter { parser in
            parser.supportedExtensions.contains(where: { ["png", "jpg", "jpeg", "heic", "heif", "tiff", "bmp", "gif"].contains($0) })
        }
    }
}
