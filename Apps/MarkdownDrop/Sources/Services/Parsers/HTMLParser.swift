import Foundation
import UniformTypeIdentifiers

/// Parser for HTML files
final class HTMLParser: DocumentParser {
    let supportedExtensions: [String] = ["html", "htm", "xhtml"]
    
    let supportedUTTypes: [UTType] = [
        .html,
        UTType(filenameExtension: "html") ?? .html,
        UTType(filenameExtension: "htm") ?? .html,
        UTType(filenameExtension: "xhtml") ?? .html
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
        let htmlContent = try await readHTMLFile(at: url)
        
        let metadata = DocumentMetadata(
            fileName: url.lastPathComponent,
            fileExtension: url.pathExtension.lowercased(),
            originalURL: url,
            encoding: detectEncoding(at: url),
            characterCount: htmlContent.count,
            lineCount: htmlContent.components(separatedBy: .newlines).count
        )
        
        // Parse HTML to blocks
        let blocks = parseHTML(htmlContent)
        
        return ParsedDocument(source: htmlContent, metadata: metadata, blocks: blocks)
    }
    
    private func readHTMLFile(at url: URL) async throws -> String {
        do {
            let data = try Data(contentsOf: url)
            if let content = String(data: data, encoding: .utf8) {
                return content
            }
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw ParsingError.fileReadFailed(url, error)
        }
    }
    
    private func detectEncoding(at url: URL) -> String? {
        do {
            let data = try Data(contentsOf: url)
            
            // Check for BOM
            if data.count >= 3 {
                if data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF {
                    return "UTF-8"
                }
            }
            
            // Check for meta charset
            if let content = String(data: data, encoding: .utf8) {
                if let charset = extractCharset(from: content) {
                    return charset
                }
            }
            
            return "UTF-8"
        } catch {
            return nil
        }
    }
    
    private func extractCharset(from html: String) -> String? {
        let pattern = "<meta[^>]*charset[=][\"']?([^\"'\s>]+)[\"']?"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        
        if let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)) {
            let range = match.range(at: 1)
            if let range = Range(range, in: html) {
                return String(html[range]).uppercased()
            }
        }
        return nil
    }
    
    private func parseHTML(_ html: String) -> [BlockType] {
        var blocks: [BlockType] = []
        
        // Remove script and style tags
        let cleanedHTML = removeScriptsAndStyles(html)
        
        // Parse the HTML content
        let parser = HTMLContentParser(html: cleanedHTML)
        blocks = parser.parse()
        
        return blocks
    }
    
    private func removeScriptsAndStyles(_ html: String) -> String {
        var result = html
        
        // Remove script tags
        result = removeTags("script", from: result)
        result = removeTags("style", from: result)
        result = removeTags("noscript", from: result)
        
        return result
    }
    
    private func removeTags(_ tagName: String, from html: String) -> String {
        let pattern = "<\\(tagName)[^>]*>.*?</\\(tagName)>"
        let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive)
        return regex?.stringByReplacingMatches(in: html, options: [], range: NSRange(html.startIndex..., in: html), withTemplate: "") ?? html
    }
}

/// HTML content parser that converts HTML to Markdown blocks
final class HTMLContentParser {
    private let html: String
    private var position: String.Index
    
    init(html: String) {
        self.html = html
        self.position = html.startIndex
    }
    
    func parse() -> [BlockType] {
        var blocks: [BlockType] = []
        
        while position < html.endIndex {
            let char = html[position]
            
            if char == "<" {
                // Parse HTML tag
                if let tag = parseTag() {
                    if let block = handleTag(tag) {
                        blocks.append(block)
                    }
                } else {
                    // Self-closing tag or malformed, skip
                    advance()
                }
            } else {
                // Text content
                let text = parseText()
                if !text.isEmpty {
                    // Check if we should add as paragraph or merge
                    if blocks.isEmpty || blocks.last != .paragraph(text: text) {
                        blocks.append(.paragraph(text: text))
                    }
                }
            }
        }
        
        // Post-process: merge consecutive paragraphs and handle lists
        return postProcessBlocks(blocks)
    }
    
    private func parseTag() -> String? {
        guard position < html.endIndex && html[position] == "<" else { return nil }
        
        let start = position
        advance()
        
        // Skip whitespace
        while position < html.endIndex && html[position].isWhitespace {
            advance()
        }
        
        // Check for closing tag
        var isClosing = false
        if position < html.endIndex && html[position] == "/" {
            isClosing = true
            advance()
        }
        
        // Parse tag name
        let tagStart = position
        while position < html.endIndex && html[position].isLetter {
            advance()
        }
        
        let tagName = String(html[tagStart..<position]).lowercased()
        
        // Skip until >
        while position < html.endIndex && html[position] != ">" {
            advance()
        }
        
        if position < html.endIndex {
            advance() // Skip ">"
        }
        
        return isClosing ? "/" + tagName : tagName
    }
    
    private func parseText() -> String {
        let start = position
        
        while position < html.endIndex && html[position] != "<" {
            advance()
        }
        
        let text = String(html[start..<position])
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func handleTag(_ tag: String) -> BlockType? {
        if tag == "/" + tag {
            return nil
        }
        
        let lowerTag = tag.lowercased()
        
        // Heading tags
        if lowerTag.hasPrefix("h") && lowerTag.count == 2, 
           let level = Int(lowerTag.dropFirst()) {
            let text = parseContentUntilClosingTag("h\(level)")
            return .heading(level: level, text: text)
        }
        
        // Paragraph
        if lowerTag == "p" {
            let text = parseContentUntilClosingTag("p")
            return .paragraph(text: text)
        }
        
        // Bold and strong
        if lowerTag == "b" || lowerTag == "strong" {
            let text = parseContentUntilClosingTag(lowerTag)
            return .raw(text: "**\(text)**")
        }
        
        // Italic and emphasis
        if lowerTag == "i" || lowerTag == "em" {
            let text = parseContentUntilClosingTag(lowerTag)
            return .raw(text: "*\(text)*")
        }
        
        // Links
        if lowerTag == "a" {
            // Extract href
            let href = extractAttribute("href")
            let text = parseContentUntilClosingTag("a")
            return .raw(text: "[\(text)](\(href))")
        }
        
        // Lists
        if lowerTag == "ul" || lowerTag == "ol" {
            return nil // List container, items handled separately
        }
        
        if lowerTag == "li" {
            let text = parseContentUntilClosingTag("li")
            let isOrdered = lowerTag == "ol"
            return .listItem(text: text, isOrdered: isOrdered)
        }
        
        // Blockquote
        if lowerTag == "blockquote" {
            let text = parseContentUntilClosingTag("blockquote")
            return .quote(text: text)
        }
        
        // Code
        if lowerTag == "code" {
            let text = parseContentUntilClosingTag("code")
            return .code(text: text, language: nil)
        }
        
        if lowerTag == "pre" {
            let text = parseContentUntilClosingTag("pre")
            return .code(text: text, language: nil)
        }
        
        // Horizontal rule
        if lowerTag == "hr" {
            return .horizontalRule
        }
        
        // Div and other containers - skip
        if lowerTag == "div" || lowerTag == "span" || lowerTag == "section" || 
           lowerTag == "article" || lowerTag == "header" || lowerTag == "footer" {
            // Skip content
            skipUntilClosingTag(lowerTag)
            return nil
        }
        
        // Images - skip
        if lowerTag == "img" {
            return nil
        }
        
        // Unknown tag - skip
        return nil
    }
    
    private func parseContentUntilClosingTag(_ tag: String) -> String {
        let start = position
        var depth = 1
        
        while position < html.endIndex && depth > 0 {
            if html[position] == "<" {
                advance()
                if position < html.endIndex {
                    if html[position] == "/" {
                        advance()
                        let tagStart = position
                        while position < html.endIndex && html[position].isLetter {
                            advance()
                        }
                        let closingTag = String(html[tagStart..<position]).lowercased()
                        
                        if closingTag == tag {
                            depth -= 1
                            if depth == 0 {
                                // Skip to >
                                while position < html.endIndex && html[position] != ">" {
                                    advance()
                                }
                                if position < html.endIndex {
                                    advance()
                                }
                                break
                            }
                        }
                    } else if html[position] == tag.first {
                        // Opening tag
                        let tagStart = position
                        while position < html.endIndex && html[position].isLetter {
                            advance()
                        }
                        let openingTag = String(html[tagStart..<position]).lowercased()
                        
                        if openingTag == tag {
                            depth += 1
                        }
                    }
                }
            } else {
                advance()
            }
        }
        
        let content = String(html[start..<position])
        return cleanText(content)
    }
    
    private func extractAttribute(_ name: String) -> String {
        // Look back to find the attribute
        let searchRange = html.startIndex..<position
        let pattern = "\(name)=\"([^\"]*)\""
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return "" }
        
        if let match = regex.firstMatch(in: html, options: [], range: NSRange(searchRange, in: html)) {
            let range = match.range(at: 1)
            if let range = Range(range, in: html) {
                return String(html[range])
            }
        }
        
        return ""
    }
    
    private func skipUntilClosingTag(_ tag: String) {
        var depth = 1
        
        while position < html.endIndex && depth > 0 {
            if html[position] == "<" {
                advance()
                if position < html.endIndex {
                    if html[position] == "/" {
                        advance()
                        let tagStart = position
                        while position < html.endIndex && html[position].isLetter {
                            advance()
                        }
                        let closingTag = String(html[tagStart..<position]).lowercased()
                        
                        if closingTag == tag {
                            depth -= 1
                            if depth == 0 {
                                while position < html.endIndex && html[position] != ">" {
                                    advance()
                                }
                                if position < html.endIndex {
                                    advance()
                                }
                                break
                            }
                        }
                    } else if html[position] == tag.first {
                        let tagStart = position
                        while position < html.endIndex && html[position].isLetter {
                            advance()
                        }
                        let openingTag = String(html[tagStart..<position]).lowercased()
                        
                        if openingTag == tag {
                            depth += 1
                        }
                    }
                }
            } else {
                advance()
            }
        }
    }
    
    private func cleanText(_ text: String) -> String {
        var result = text
        
        // Remove HTML tags from text
        result = result.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        
        // Decode HTML entities
        result = decodeHTMLEntities(result)
        
        // Normalize whitespace
        result = result.replacingOccurrences(of: "[\\t\\n\\r]+", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func decodeHTMLEntities(_ text: String) -> String {
        var result = text
        
        let entities: [String: String] = [
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&quot;": "\"",
            "&apos;": "'",
            "&nbsp;": " ",
            "&copy;": "©",
            "&reg;": "®",
            "&trade;": "™",
            "&euro;": "€",
            "&pound;": "£",
            "&yen;": "¥",
            "&cent;": "¢",
            "&sect;": "§",
            "&para;": "¶",
            "&mdash;": "—",
            "&ndash;": "–",
            "&hellip;": "…",
            "&laquo;": "«",
            "&raquo;": "»",
            "&lsquo;": "'",
            "&rsquo;": "'",
            "&ldquo;": "\"",
            "&rdquo;": "\"",
            "&bull;": "•",
            "&middot;": "·",
            "&deg;": "°",
            "&plusmn;": "±",
            "&times;": "×",
            "&divide;": "÷",
            "&frac14;": "¼",
            "&frac12;": "½",
            "&frac34;": "¾",
            "&sup2;": "²",
            "&sup3;": "³"
        ]
        
        for (entity, replacement) in entities {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }
        
        // Handle numeric entities
        result = result.replacingOccurrences(of: "&#(\\d+);") { match in
            if let range = Range($0.range(at: 1), in: match) {
                let codePointString = String(match[range])
                if let codePoint = Int(codePointString), 
                   let scalar = UnicodeScalar(codePoint) {
                    return String(scalar)
                }
            }
            return match
        }
        
        return result
    }
    
    private func postProcessBlocks(_ blocks: [BlockType]) -> [BlockType] {
        var result: [BlockType] = []
        var i = 0
        
        while i < blocks.count {
            let block = blocks[i]
            
            // Merge consecutive paragraphs
            if case .paragraph(let text1) = block {
                var mergedText = text1
                var j = i + 1
                
                while j < blocks.count {
                    if case .paragraph(let text2) = blocks[j] {
                        mergedText += "\n\n" + text2
                        j += 1
                    } else {
                        break
                    }
                }
                
                result.append(.paragraph(text: mergedText))
                i = j
                continue
            }
            
            // Handle raw blocks that might be part of other content
            if case .raw(let text) = block {
                // Check if this raw text should be part of a paragraph
                if !result.isEmpty, case .paragraph(let existingText) = result.last {
                    result[result.count - 1] = .paragraph(text: existingText + text)
                } else {
                    result.append(.paragraph(text: text))
                }
                i += 1
                continue
            }
            
            result.append(block)
            i += 1
        }
        
        return result
    }
    
    private func advance() {
        position = html.index(after: position)
    }
}
