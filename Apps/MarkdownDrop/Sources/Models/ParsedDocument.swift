import Foundation

/// Represents a parsed document with structured content
enum BlockType: Equatable {
    case heading(level: Int, text: String)
    case paragraph(text: String)
    case listItem(text: String, isOrdered: Bool)
    case quote(text: String)
    case code(text: String, language: String?)
    case horizontalRule
    case raw(text: String)
}

/// Metadata about the source document
struct DocumentMetadata: Equatable {
    var fileName: String
    var fileExtension: String
    var originalURL: URL?
    var encoding: String?
    var characterCount: Int
    var lineCount: Int
}

/// A parsed document containing structured content blocks
struct ParsedDocument: Equatable {
    var source: String
    var metadata: DocumentMetadata
    var blocks: [BlockType]
    
    init(source: String = "", metadata: DocumentMetadata = DocumentMetadata(fileName: "", fileExtension: "", originalURL: nil, encoding: nil, characterCount: 0, lineCount: 0), blocks: [BlockType] = []) {
        self.source = source
        self.metadata = metadata
        self.blocks = blocks
    }
    
    /// Convert the parsed document to Markdown string
    func toMarkdown() -> String {
        var result = ""
        
        for block in blocks {
            switch block {
            case .heading(let level, let text):
                let prefix = String(repeating: "#", count: min(level, 6))
                result += "\(prefix) \(text)\n\n"
            case .paragraph(let text):
                result += "\(text)\n\n"
            case .listItem(let text, let isOrdered):
                if isOrdered {
                    result += "1. \(text)\n"
                } else {
                    result += "- \(text)\n"
                }
            case .quote(let text):
                result += "> \(text)\n\n"
            case .code(let text, let language):
                if let language = language {
                    result += "```\(language)\n\(text)\n```\n\n"
                } else {
                    result += "```\n\(text)\n```\n\n"
                }
            case .horizontalRule:
                result += "---\n\n"
            case .raw(let text):
                result += "\(text)\n"
            }
        }
        
        // Remove trailing newlines and normalize
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Document processing state
enum DocumentState: Equatable {
    case pending
    case processing
    case converted(ParsedDocument)
    case incompatible
    case error(String)
}

/// Represents a document being processed
enum DocumentProcessingStatus {
    case pending
    case processing
    case converted
    case incompatible
    case error(String)
}

/// A file item in the UI
struct FileItem: Identifiable, Equatable, Hashable {
    let id: UUID
    let url: URL
    let fileName: String
    let fileExtension: String
    var state: DocumentState
    
    init(url: URL, state: DocumentState = .pending) {
        self.id = UUID()
        self.url = url
        self.fileName = url.lastPathComponent
        self.fileExtension = url.pathExtension.lowercased()
        self.state = state
    }
    
    // Hash basado solo en el id estable; el `state` (que contiene
    // `ParsedDocument` no-Hashable) no participa en la identidad.
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: FileItem, rhs: FileItem) -> Bool {
        lhs.id == rhs.id && lhs.state == rhs.state
    }
}
