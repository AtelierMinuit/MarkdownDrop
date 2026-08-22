import Foundation
import PDFKit
import UniformTypeIdentifiers

/// Parser for PDF files using native PDFKit framework
final class PDFParser: DocumentParser {
    
    let supportedExtensions: [String] = ["pdf"]
    
    let supportedUTTypes: [UTType] = [
        .pdf,
        UTType(filenameExtension: "pdf") ?? .pdf
    ]
    
    func canParse(_ url: URL) -> Bool {
        let extensionCheck = supportedExtensions.contains(url.pathExtension.lowercased())
        
        if #available(macOS 13.0, *) {
            let type = UTType(filenameExtension: url.pathExtension) ?? UTType(importedFrom: url as CFURL)
            let utTypeCheck = supportedUTTypes.contains { $0 == type }
            return extensionCheck || utTypeCheck
        }
        
        return extensionCheck
    }
    
    func parse(_ url: URL) async throws -> ParsedDocument {
        // Use security-scoped access if needed
        let securityScopedURL = try url.startAccessingSecurityScopedResource()
        defer { url.stopAccessingSecurityScopedResource() }
        
        do {
            // Load PDF document
            guard let pdfDocument = PDFDocument(url: securityScopedURL) else {
                throw ParsingError.unsupportedFormat(url)
            }
            
            // Extract text and structure from PDF
            let (textContent, blocks) = try extractContent(from: pdfDocument, url: url)
            
            // Create metadata
            let metadata = DocumentMetadata(
                fileName: url.lastPathComponent,
                fileExtension: url.pathExtension.lowercased(),
                originalURL: url,
                encoding: "UTF-8",
                characterCount: textContent.count,
                lineCount: textContent.components(separatedBy: .newlines).count
            )
            
            return ParsedDocument(source: textContent, metadata: metadata, blocks: blocks)
            
        } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == 256 {
            // File not found or inaccessible
            throw ParsingError.fileReadFailed(url, error)
        } catch {
            throw ParsingError.parsingFailed(url, error)
        }
    }
    
    private func extractContent(from pdfDocument: PDFDocument, url: URL) throws -> (String, [BlockType]) {
        var fullText = ""
        var blocks: [BlockType] = []
        
        // Process each page
        for pageIndex in 0..<pdfDocument.pageCount {
            guard let page = pdfDocument.page(at: pageIndex) else { continue }
            
            // Extract text from page
            let pageText = extractText(from: page)
            
            if !pageText.isEmpty {
                fullText += pageText + "\n\n"
            }
            
            // Extract structure from page
            let pageBlocks = extractBlocks(from: page, pageText: pageText)
            blocks.append(contentsOf: pageBlocks)
        }
        
        // If we couldn't extract structured blocks, fall back to text parsing
        if blocks.isEmpty && !fullText.isEmpty {
            return (fullText, parseTextContent(fullText))
        }
        
        return (fullText, blocks)
    }
    
    private func extractText(from page: PDFPage) -> String {
        // Try to get text using PDFPage's text extraction
        if let text = page.string {
            return cleanPDFText(text)
        }
        
        // Fallback: extract text from selections
        var fullText = ""
        for selection in page.selections {
            if let text = selection.string {
                fullText += text + "\n"
            }
        }
        
        return cleanPDFText(fullText)
    }
    
    private func cleanPDFText(_ text: String) -> String {
        var result = text
        
        // Normalize whitespace
        result = result.replacingOccurrences(of: "[\\t\\r]+", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
        
        // Remove excessive newlines
        result = result.replacingOccurrences(of: "\\n{3,}", with: "\n\n", options: .regularExpression)
        
        // Trim
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return result
    }
    
    private func extractBlocks(from page: PDFPage, pageText: String) -> [BlockType] {
        var blocks: [BlockType] = []
        
        // Extract annotations (links, etc.)
        for annotation in page.annotations {
            if let linkAnnotation = annotation as? PDFAnnotationLink {
                if let url = linkAnnotation.url {
                    // Try to find surrounding text for the link
                    let linkText = "[Enlace a \(url.absoluteString)]"
                    blocks.append(.raw(text: linkText))
                }
            }
        }
        
        // Try to detect headings based on font size and style
        // This is a simplified approach - PDF structure varies greatly
        if let selections = page.selections as? [PDFSelection] {
            for selection in selections {
                if let attributedString = selection.attributedString {
                    let fontSize = attributedString.font?.pointSize ?? 12
                    let text = attributedString.string.trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    if !text.isEmpty {
                        // Detect headings based on font size
                        if fontSize >= 24 {
                            blocks.append(.heading(level: 1, text: text))
                        } else if fontSize >= 18 {
                            blocks.append(.heading(level: 2, text: text))
                        } else if fontSize >= 14 {
                            blocks.append(.heading(level: 3, text: text))
                        } else {
                            blocks.append(.paragraph(text: text))
                        }
                    }
                }
            }
        }
        
        // If we couldn't extract structured content, use the raw text
        if blocks.isEmpty && !pageText.isEmpty {
            blocks = parseTextContent(pageText)
        }
        
        return blocks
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
            
            // Check for heading patterns (PDFs sometimes have markdown-like formatting)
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
            
            // Check for list items
            if let listItem = parseListItem(trimmed) {
                blocks.append(listItem)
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
}

// MARK: - PDFKit Availability

@available(macOS, introduced: 10.0, deprecated: 11.0, message: "PDFKit is available on macOS 10.0+")
@available(macOS 11.0, *)
extension PDFParser {
    // This extension ensures compatibility across macOS versions
}
