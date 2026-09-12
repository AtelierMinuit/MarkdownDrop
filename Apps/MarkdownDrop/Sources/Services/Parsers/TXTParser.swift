import Foundation
import UniformTypeIdentifiers

/// Parser for plain text files
final class TXTParser: DocumentParser {
    let supportedExtensions: [String] = ["txt", "text", "md", "markdown"]
    
    let supportedUTTypes: [UTType] = [
        .plainText,
        UTType(filenameExtension: "txt") ?? .plainText,
        UTType(filenameExtension: "text") ?? .plainText,
        UTType(filenameExtension: "md") ?? .plainText,
        UTType(filenameExtension: "markdown") ?? .plainText
    ]
    
    func canParse(_ url: URL) -> Bool {
        let extensionCheck = supportedExtensions.contains(url.pathExtension.lowercased())
        
        if let type = UTType(filenameExtension: url.pathExtension) {
            let utTypeCheck = supportedUTTypes.contains { $0 == type }
            return extensionCheck || utTypeCheck
        }
        
        return extensionCheck
    }
    
    func parse(_ url: URL) async throws -> ParsedDocument {
        // Read file content with proper encoding detection
        let content = try await readTextFile(at: url)
        
        // Create metadata
        let metadata = DocumentMetadata(
            fileName: url.lastPathComponent,
            fileExtension: url.pathExtension.lowercased(),
            originalURL: url,
            encoding: detectEncoding(at: url),
            characterCount: content.count,
            lineCount: content.components(separatedBy: .newlines).count
        )
        
        // Parse content into blocks
        let blocks = parseTextContent(content)
        
        return ParsedDocument(source: content, metadata: metadata, blocks: blocks)
    }
    
    private func readTextFile(at url: URL) async throws -> String {
        do {
            let data = try Data(contentsOf: url)
            if let content = String(data: data, encoding: .utf8) {
                return content
            }
            if let content = String(data: data, encoding: .isoLatin1) {
                return content
            }
            return String(decoding: data, as: UTF8.self)
        } catch {
            throw ParsingError.fileReadFailed(url, error)
        }
    }
    
    private func detectEncoding(at url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        
        if data.count >= 3 {
            if data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF {
                return "UTF-8"
            }
            if data[0] == 0xFF && data[1] == 0xFE {
                return "UTF-16LE"
            }
            if data[0] == 0xFE && data[1] == 0xFF {
                return "UTF-16BE"
            }
        }
        
        return "UTF-8"
    }
    
    
    private func parseTextContent(_ content: String) -> [BlockType] {
        var blocks: [BlockType] = []
        
        // Split by double newlines to get paragraphs
        let paragraphs = content.components(separatedBy: "\n\n")
        
        for paragraph in paragraphs {
            let trimmed = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmed.isEmpty {
                continue
            }
            
            // Check for heading patterns
            if let heading = parseHeading(trimmed) {
                blocks.append(heading)
                continue
            }
            
            // Check for code blocks
            if let codeBlock = parseCodeBlock(trimmed) {
                blocks.append(codeBlock)
                continue
            }
            
            // Check for horizontal rule
            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                blocks.append(.horizontalRule)
                continue
            }
            
            // Check for quote
            if trimmed.hasPrefix("> ") || trimmed.hasPrefix(">") {
                let quoteText = trimmed.replacingOccurrences(of: "^> ?", with: "", options: .regularExpression)
                blocks.append(.quote(text: quoteText))
                continue
            }
            
            // Check for list items (a paragraph may contain several list lines)
            let listItems = parseListLines(in: trimmed)
            if !listItems.isEmpty {
                blocks.append(contentsOf: listItems)
                continue
            }
            
            // Default to paragraph
            blocks.append(.paragraph(text: trimmed))
        }
        
        return blocks
    }
    
    private func parseHeading(_ text: String) -> BlockType? {
        let pattern = "^(#{1,6})\\s+(.+)$"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        
        if let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) {
            let levelRange = match.range(at: 1)
            let textRange = match.range(at: 2)
            
            if let levelRange = Range(levelRange, in: text), 
               let textRange = Range(textRange, in: text) {
                let level = text[levelRange].count
                let headingText = String(text[textRange])
                return .heading(level: level, text: headingText)
            }
        }
        return nil
    }
    
    private func parseCodeBlock(_ text: String) -> BlockType? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Check for fenced code blocks
        if trimmed.hasPrefix("```") {
            let lines = trimmed.components(separatedBy: .newlines)
            if lines.count >= 2 && lines[0].hasPrefix("```") {
                let language = lines[0].replacingOccurrences(of: "```", with: "").trimmingCharacters(in: .whitespaces)
                var codeLines = lines.dropFirst()
                
                if codeLines.last?.hasSuffix("```") == true {
                    codeLines = codeLines.dropLast()
                }
                
                let code = codeLines.joined(separator: "\n")
                return .code(text: code, language: language.isEmpty ? nil : language)
            }
        }
        
        // Check for indented code blocks (4 spaces)
        if text.hasPrefix("    ") {
            return .code(text: text, language: nil)
        }
        
        return nil
    }
    
    private func parseListItem(_ text: String) -> BlockType? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Ordered list
        if trimmed.hasPrefix("1. ") || trimmed.hasPrefix("2. ") || trimmed.hasPrefix("3. ") || 
           trimmed.hasPrefix("4. ") || trimmed.hasPrefix("5. ") || trimmed.hasPrefix("6. ") || 
           trimmed.hasPrefix("7. ") || trimmed.hasPrefix("8. ") || trimmed.hasPrefix("9. ") {
            let itemText = String(trimmed.dropFirst(3))
            return .listItem(text: itemText, isOrdered: true)
        }
        
        // Unordered list
        if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ") {
            let itemText = String(trimmed.dropFirst(2))
            return .listItem(text: itemText, isOrdered: false)
        }
        
        return nil
    }
    
    private func parseListLines(in paragraph: String) -> [BlockType] {
        let lines = paragraph.components(separatedBy: "\n")
        var items: [BlockType] = []
        var allLinesAreListItems = true
        
        for line in lines {
            let lineTrimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if lineTrimmed.isEmpty { continue }
            guard let item = parseListItem(lineTrimmed) else {
                allLinesAreListItems = false
                break
            }
            items.append(item)
        }
        
        return allLinesAreListItems ? items : []
    }
}

enum ParsingError: Error {
    case fileReadFailed(URL, Error)
    case unsupportedFormat(URL)
    case parsingFailed(URL, Error)
    
    var localizedDescription: String {
        switch self {
        case .fileReadFailed(let url, let error):
            return "Failed to read file at \(url.path): \(error.localizedDescription)"
        case .unsupportedFormat(let url):
            return "Unsupported file format: \(url.lastPathComponent)"
        case .parsingFailed(let url, let error):
            return "Failed to parse file at \(url.path): \(error.localizedDescription)"
        }
    }
}
