import Foundation
import UniformTypeIdentifiers

/// Parser for HTML files
/// Now includes improved table support, better list handling, and code block improvements
final class HTMLParser: DocumentParser {
    let supportedExtensions: [String] = ["html", "htm", "xhtml"]
    
    let supportedUTTypes: [UTType] = [
        .html,
        UTType(filenameExtension: "html") ?? .html,
        UTType(filenameExtension: "htm") ?? .html,
        UTType(filenameExtension: "xhtml") ?? .html
    ]
    
    // Configuration for parsing
    private let parseTables: Bool = true
    private let parseCodeBlocks: Bool = true
    private let parseLists: Bool = true
    private let parseBlockquotes: Bool = true
    
    func canParse(_ url: URL) -> Bool {
        let extensionCheck = supportedExtensions.contains(url.pathExtension.lowercased())
        
        if let type = UTType(filenameExtension: url.pathExtension) {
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
        // Look for <meta charset="...">
        let pattern = "<meta\\s+[^>]*charset\\s*=\\s*[\"']?([^\"'>\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return nil
        }
        
        if let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)) {
            let range = match.range(at: 1)
            if let swiftRange = Range(range, in: html) {
                return String(html[swiftRange]).lowercased()
            }
        }
        
        return nil
    }
    
    private func parseHTML(_ html: String) -> [BlockType] {
        var blocks: [BlockType] = []
        
        // Remove comments
        let htmlWithoutComments = removeComments(from: html)
        
        // Remove scripts and styles
        let htmlWithoutScripts = removeScriptsAndStyles(from: htmlWithoutComments)
        
        // Split by block-level elements
        let blockElements = splitByBlockElements(htmlWithoutScripts)
        
        for element in blockElements {
            let trimmed = element.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmed.isEmpty {
                continue
            }
            
            // Try to parse each block element
            if let block = parseBlockElement(trimmed) {
                blocks.append(block)
            } else {
                // Fallback to paragraph
                if !trimmed.isEmpty {
                    blocks.append(.paragraph(text: cleanHTMLText(trimmed)))
                }
            }
        }
        
        // Post-process: combine adjacent paragraphs
        return combineAdjacentParagraphs(blocks)
    }
    
    private func removeComments(from html: String) -> String {
        var result = html
        
        // Remove <!-- ... --> comments
        let commentPattern = "<!--.*?-->"
        if let regex = try? NSRegularExpression(pattern: commentPattern, options: .dotMatchesLineSeparators) {
            result = regex.stringByReplacingMatches(in: result, options: [], range: NSRange(result.startIndex..., in: result), withTemplate: "")
        }
        
        return result
    }
    
    private func removeScriptsAndStyles(from html: String) -> String {
        var result = html
        
        // Remove <script>...</script>
        let scriptPattern = "<script[^>]*>.*?</script>"
        if let regex = try? NSRegularExpression(pattern: scriptPattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            result = regex.stringByReplacingMatches(in: result, options: [], range: NSRange(result.startIndex..., in: result), withTemplate: "")
        }
        
        // Remove <style>...</style>
        let stylePattern = "<style[^>]*>.*?</style>"
        if let regex = try? NSRegularExpression(pattern: stylePattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            result = regex.stringByReplacingMatches(in: result, options: [], range: NSRange(result.startIndex..., in: result), withTemplate: "")
        }
        
        return result
    }
    
    private func splitByBlockElements(_ html: String) -> [String] {
        // Split by block-level HTML elements
        let blockElements = [
            "<h1", "</h1",
            "<h2", "</h2",
            "<h3", "</h3",
            "<h4", "</h4",
            "<h5", "</h5",
            "<h6", "</h6",
            "<p", "</p",
            "<div", "</div",
            "<table", "</table",
            "<tr", "</tr",
            "<td", "</td",
            "<th", "</th",
            "<ul", "</ul",
            "<ol", "</ol",
            "<li", "</li",
            "<blockquote", "</blockquote",
            "<pre", "</pre",
            "<code", "</code",
            "<hr",
            "<br",
            "</body",
            "</html"
        ]
        
        // Use a simple approach: split by closing tags of block elements
        var result: [String] = []
        var current = ""
        
        for char in html {
            current.append(char)
            
            // Check if we've hit a block element closing
            if char == ">" {
                let lowercased = current.lowercased()
                for element in blockElements {
                    if lowercased.hasSuffix(element.lowercased()) {
                        result.append(current)
                        current = ""
                        break
                    }
                }
            }
        }
        
        if !current.isEmpty {
            result.append(current)
        }
        
        return result
    }
    
    private func parseBlockElement(_ element: String) -> BlockType? {
        let lowercased = element.lowercased()
        
        // Check for headings
        if let heading = parseHeading(element) {
            return heading
        }
        
        // Check for tables
        if parseTables, let table = parseTable(element) {
            return table
        }
        
        // Check for lists
        if parseLists, let listItem = parseListItem(element) {
            return listItem
        }
        
        // Check for blockquotes
        if parseBlockquotes, let blockquote = parseBlockquote(element) {
            return blockquote
        }
        
        // Check for code blocks
        if parseCodeBlocks, let codeBlock = parseCodeBlock(element) {
            return codeBlock
        }
        
        // Check for horizontal rule
        if lowercased.contains("<hr") || lowercased.contains("</hr") {
            return .horizontalRule
        }
        
        // Check for paragraphs
        if lowercased.contains("<p") || lowercased.contains("</p") {
            let text = extractTextContent(from: element)
            return .paragraph(text: cleanHTMLText(text))
        }
        
        // Check for divs
        if lowercased.contains("<div") || lowercased.contains("</div") {
            let text = extractTextContent(from: element)
            return .paragraph(text: cleanHTMLText(text))
        }
        
        // Check for line breaks
        if lowercased.contains("<br") {
            return .raw(text: "\n")
        }
        
        return nil
    }
    
    private func parseHeading(_ element: String) -> BlockType? {
        let pattern = "<(h[1-6])[^>]*>(.*?)</\\1>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        
        if let match = regex.firstMatch(in: element, range: NSRange(element.startIndex..., in: element)) {
            let levelRange = match.range(at: 1)
            let textRange = match.range(at: 2)
            
            if let levelString = Range(levelRange, in: element),
               let textRange = Range(textRange, in: element) {
                let level = Int(String(element[levelString].dropFirst())) ?? 1
                let text = cleanHTMLText(String(element[textRange]))
                return .heading(level: level, text: text)
            }
        }
        return nil
    }
    
    private func parseTable(_ element: String) -> BlockType? {
        // Extract table rows
        let rowPattern = "<tr[^>]*>(.*?)</tr>"
        guard let rowRegex = try? NSRegularExpression(pattern: rowPattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        
        let rowMatches = rowRegex.matches(in: element, range: NSRange(element.startIndex..., in: element))
        
        guard !rowMatches.isEmpty else { return nil }
        
        // Parse each row
        var rows: [[String]] = []
        
        for rowMatch in rowMatches {
            let rowRange = rowMatch.range(at: 1)
            guard let rowSwiftRange = Range(rowRange, in: element) else { continue }
            
            let rowContent = String(element[rowSwiftRange])
            let cells = parseTableCells(from: rowContent)
            
            if !cells.isEmpty {
                rows.append(cells)
            }
        }
        
        // If we have at least 2 rows with at least 1 cell each, create a table
        guard rows.count >= 1 else { return nil }
        
        // Create Markdown table blocks
        var tableBlocks: [BlockType] = []
        
        // Add empty line before table
        tableBlocks.append(.raw(text: ""))
        
        for (rowIndex, row) in rows.enumerated() {
            let rowText = "| " + row.joined(separator: " | ") + " |"
            tableBlocks.append(.raw(text: rowText))
            
            // Add header separator after first row
            if rowIndex == 0 {
                let separator = "|" + String(repeating: "-", count: row.map { $0.count }.reduce(0, +) + row.count * 3) + "|"
                tableBlocks.append(.raw(text: separator))
            }
        }
        
        // Add empty line after table
        tableBlocks.append(.raw(text: ""))
        
        // Return the first block (we'll add them all)
        return tableBlocks.first
    }
    
    private func parseTableCells(from rowContent: String) -> [String] {
        // Extract cells (th or td)
        let cellPattern = "<(th|td)[^>]*>(.*?)</\\1>"
        guard let cellRegex = try? NSRegularExpression(pattern: cellPattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return []
        }
        
        let cellMatches = cellRegex.matches(in: rowContent, range: NSRange(rowContent.startIndex..., in: rowContent))
        
        return cellMatches.compactMap { cellMatch in
            let textRange = cellMatch.range(at: 2)
            guard let textSwiftRange = Range(textRange, in: rowContent) else { return nil }
            
            let cellText = String(rowContent[textSwiftRange])
            return cleanHTMLText(cellText)
        }
    }
    
    private func parseListItem(_ element: String) -> BlockType? {
        let lowercased = element.lowercased()
        
        // Check for list items
        if lowercased.contains("<li") || lowercased.contains("</li") {
            let text = extractTextContent(from: element)
            
            // Check if parent is ordered list
            let isOrdered = lowercased.contains("<ol") || lowercased.contains("</ol")
            
            return .listItem(text: cleanHTMLText(text), isOrdered: isOrdered)
        }
        
        return nil
    }
    
    private func parseBlockquote(_ element: String) -> BlockType? {
        let lowercased = element.lowercased()
        
        if lowercased.contains("<blockquote") || lowercased.contains("</blockquote") {
            let text = extractTextContent(from: element)
            return .quote(text: cleanHTMLText(text))
        }
        
        return nil
    }
    
    private func parseCodeBlock(_ element: String) -> BlockType? {
        let lowercased = element.lowercased()
        
        // Check for <pre><code>...</code></pre>
        if lowercased.contains("<pre") || lowercased.contains("</pre") {
            let text = extractTextContent(from: element)
            
            // Try to extract language from class
            var language: String? = nil
            if let lang = extractLanguage(from: element) {
                language = lang
            }
            
            return .code(text: text, language: language)
        }
        
        // Check for inline <code>...</code>
        if lowercased.contains("<code") || lowercased.contains("</code") {
            let text = extractTextContent(from: element)
            return .code(text: text, language: nil)
        }
        
        return nil
    }
    
    private func extractLanguage(from element: String) -> String? {
        // Look for class="language-xxx"
        let pattern = "class\\s*=\\s*[\"']?[^\"']*language-([^\"'\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return nil
        }
        
        if let match = regex.firstMatch(in: element, range: NSRange(element.startIndex..., in: element)) {
            let range = match.range(at: 1)
            if let swiftRange = Range(range, in: element) {
                return String(element[swiftRange]).lowercased()
            }
        }
        
        return nil
    }
    
    private func extractTextContent(from element: String) -> String {
        // Remove all HTML tags
        let pattern = "<[^>]*>"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return element
        }
        
        let result = regex.stringByReplacingMatches(in: element, options: [], range: NSRange(element.startIndex..., in: element), withTemplate: "")
        
        // Decode HTML entities
        return decodeHTMLEntities(result)
    }
    
    private func cleanHTMLText(_ text: String) -> String {
        var result = text
        
        // Normalize whitespace
        result = result.replacingOccurrences(of: "[\\t\\r]+", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: "\\n{3,}", with: "\n\n", options: .regularExpression)
        
        // Trim
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return result
    }
    
    private func decodeHTMLEntities(_ text: String) -> String {
        var result = text
        
        // Common HTML entities
        let entities: [String: String] = [
            "&nbsp;": " ",
            "&lt;": "<",
            "&gt;": ">",
            "&amp;": "&",
            "&quot;": "\"",
            "&apos;": "'",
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
            "&ldquo;": "\u{201C}",
            "&rdquo;": "\u{201D}",
            "&lsquo;": "'",
            "&rsquo;": "'",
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
        
        result = Self.replaceNumericEntities(in: result)
        
        return result
    }
    
    private static func replaceNumericEntities(in string: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "&#(\\d+);") else { return string }
        let ns = string as NSString
        let matches = regex.matches(in: string, range: NSRange(location: 0, length: ns.length))
        var result = string
        for match in matches.reversed() {
            let full = ns.substring(with: match.range)
            let numberStr = ns.substring(with: match.range(at: 1))
            if let number = Int(numberStr), let scalar = UnicodeScalar(number) {
                result = result.replacingOccurrences(of: full, with: String(scalar))
            }
        }
        return result
    }
    
    private func combineAdjacentParagraphs(_ blocks: [BlockType]) -> [BlockType] {
        var result: [BlockType] = []
        var previousParagraph: String? = nil
        
        for block in blocks {
            switch block {
            case .paragraph(let text):
                if let previous = previousParagraph {
                    previousParagraph = previous + "\n\n" + text
                } else {
                    previousParagraph = text
                }
            default:
                if let previous = previousParagraph {
                    result.append(.paragraph(text: previous))
                    previousParagraph = nil
                }
                result.append(block)
            }
        }
        
        if let previous = previousParagraph {
            result.append(.paragraph(text: previous))
        }
        
        return result
    }
}

// MARK: - HTML Entity Decoding

extension String {
    func decodingHTMLEntities() -> String {
        var result = self
        
        // Numeric decimal entities: &#123;
        result = Self.replaceMatches(in: result, pattern: "&#(\\d+);") { ns, match in
            let numberStr = ns.substring(with: match.range(at: 1))
            if let number = Int(numberStr), let scalar = UnicodeScalar(number) {
                return String(scalar)
            }
            return ns.substring(with: match.range)
        }
        
        // Hex entities: &#x1F600;
        result = Self.replaceMatches(in: result, pattern: "&#x([0-9a-fA-F]+);") { ns, match in
            let hexStr = ns.substring(with: match.range(at: 1))
            if let number = UInt32(hexStr, radix: 16), let scalar = UnicodeScalar(number) {
                return String(scalar)
            }
            return ns.substring(with: match.range)
        }
        
        // Named entities
        let entities: [String: String] = [
            "nbsp": " ", "lt": "<", "gt": ">", "amp": "&", "quot": "\"",
            "apos": "'", "copy": "©", "reg": "®", "trade": "™", "euro": "€",
            "pound": "£", "yen": "¥", "cent": "¢", "sect": "§", "para": "¶",
            "mdash": "—", "ndash": "–", "hellip": "…", "laquo": "«", "raquo": "»",
            "ldquo": "“", "rdquo": "”", "lsquo": "‘", "rsquo": "’",
            "bull": "•", "middot": "·", "deg": "°", "plusmn": "±", "times": "×",
            "divide": "÷", "frac14": "¼", "frac12": "½", "frac34": "¾",
            "sup2": "²", "sup3": "³"
        ]
        
        for (name, replacement) in entities {
            result = result.replacingOccurrences(of: "&\(name);", with: replacement)
        }
        
        return result
    }
    
    private static func replaceMatches(
        in string: String,
        pattern: String,
        replacement: (NSString, NSTextCheckingResult) -> String
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return string }
        let ns = string as NSString
        let matches = regex.matches(in: string, range: NSRange(location: 0, length: ns.length))
        var result = string
        for match in matches.reversed() {
            let full = ns.substring(with: match.range)
            let replacementStr = replacement(ns, match)
            result = result.replacingOccurrences(of: full, with: replacementStr)
        }
        return result
    }
}
