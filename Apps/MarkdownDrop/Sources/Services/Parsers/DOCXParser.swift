import Foundation
import UniformTypeIdentifiers

/// Parser for DOCX files (Office Open XML format)
/// DOCX files are ZIP archives containing XML files
/// Uses system `unzip` command for extraction (available on macOS by default)
final class DOCXParser: DocumentParser {
    
    let supportedExtensions: [String] = ["docx"]
    
    let supportedUTTypes: [UTType] = [
        UTType(filenameExtension: "docx") ?? UTType(data: "docx" as Data),
        UTType(importedFrom: kUTTypeCompositeContent as String) ?? UTType(filenameExtension: "docx")!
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
        let securityScopedURL = try url.startAccessingSecurityScopedResource()
        defer { url.stopAccessingSecurityScopedResource() }
        
        do {
            // Read the DOCX file (which is a ZIP archive)
            let data = try Data(contentsOf: securityScopedURL)
            
            // Extract the main document XML using unzip CLI
            let documentXML = try extractDocumentXML(from: data, originalURL: url)
            
            // Parse the XML to extract content
            let (textContent, blocks) = try parseDocumentXML(documentXML)
            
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
            
        } catch {
            throw ParsingError.parsingFailed(url, error)
        }
    }
    
    /// Extract document.xml from DOCX ZIP archive using system unzip command
    /// - Parameters:
    ///   - data: The DOCX file data (ZIP archive)
    ///   - originalURL: The original file URL (for temp file naming)
    /// - Returns: The XML content of word/document.xml
    /// - Throws: DOCXParsingError
    private func extractDocumentXML(from data: Data, originalURL: URL) throws -> String {
        // Create a temporary directory for extraction
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("docx_extract_\(UUID().uuidString)")
        
        defer {
            // Clean up: remove temporary directory
            try? FileManager.default.removeItem(at: tempDir)
        }
        
        // Create the temporary directory
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        // Create a temporary file for the DOCX data
        let tempFileURL = tempDir.appendingPathComponent("document.docx")
        
        defer {
            // Clean up: remove temporary file
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        
        // Write the DOCX data to temporary file
        try data.write(to: tempFileURL)
        
        // Use system unzip command to extract
        // unzip is available by default on macOS at /usr/bin/unzip
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = [
            tempFileURL.path,
            "-d", tempDir.path,
            "-q",           // Quiet mode
            "-o"            // Overwrite without prompting
        ]
        
        // Set up pipes for output
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        // Launch the process
        try process.run()
        process.waitUntilExit()
        
        // Check exit status
        if process.terminationStatus != 0 {
            // Try to get error output
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            
            // Clean up pipes
            outputPipe.fileHandleForReading.closeFile()
            errorPipe.fileHandleForReading.closeFile()
            
            throw DOCXParsingError.invalidZIPArchive(error: errorString)
        }
        
        // Close pipes
        outputPipe.fileHandleForReading.closeFile()
        errorPipe.fileHandleForReading.closeFile()
        
        // Read word/document.xml
        let documentURL = tempDir
            .appendingPathComponent("word")
            .appendingPathComponent("document.xml")
        
        guard FileManager.default.fileExists(atPath: documentURL.path) else {
            throw DOCXParsingError.documentXMLNotFound
        }
        
        let documentData = try Data(contentsOf: documentURL)
        guard let documentXML = String(data: documentData, encoding: .utf8) else {
            throw DOCXParsingError.invalidEncoding
        }
        
        return documentXML
    }
    
    /// Parse the document.xml content
    private func parseDocumentXML(_ xml: String) throws -> (String, [BlockType]) {
        var fullText = ""
        var blocks: [BlockType] = []
        
        // Use XMLParser to parse the document
        let parser = DOCXXMLParser(xml: xml)
        let result = parser.parse()
        
        fullText = result.text
        blocks = result.blocks
        
        return (fullText, blocks)
    }
}

/// XML Parser for DOCX document.xml
/// Now includes table support
final class DOCXXMLParser: NSObject, XMLParserDelegate {
    
    private let xml: String
    private var parser: XMLParser!
    private var currentElement = ""
    private var currentText = ""
    private var currentAttributes: [String: String] = [:]
    
    // State tracking
    private var inParagraph = false
    private var inRun = false
    private var inText = false
    private var inHeading = false
    private var headingLevel: Int? = nil
    private var inList = false
    private var listType: ListType? = nil
    private var inHyperlink = false
    private var hyperlinkURL: String? = nil
    private var inTable = false
    private var inTableRow = false
    private var inTableCell = false
    private var currentTable: [[String]] = []
    private var currentRow: [String] = []
    private var currentCellText = ""
    
    // Content accumulation
    private var fullText = ""
    private var blocks: [BlockType] = []
    private var currentParagraphText = ""
    private var currentListItems: [String] = []
    
    // Namespaces
    private let wNamespace = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
    private let aNamespace = "http://schemas.openxmlformats.org/drawingml/2006/main"
    private let rNamespace = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    
    enum ListType {
        case ordered
        case unordered
    }
    
    init(xml: String) {
        self.xml = xml
        super.init()
    }
    
    func parse() -> (text: String, blocks: [BlockType]) {
        guard let data = xml.data(using: .utf8) else {
            return ("", [])
        }
        
        parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldProcessNamespaces = true
        parser.shouldReportNamespacePrefixes = true
        
        let success = parser.parse()
        
        if !success {
            print("XML parsing error: \(parser.parserError?.localizedDescription ?? "Unknown")")
        }
        
        // Finalize any pending content
        finalizeCurrentContent()
        
        return (fullText, blocks)
    }
    
    // MARK: - XMLParserDelegate
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName: String?, attributes attributeDict: [String : String] = [:]) {
        currentElement = elementName
        currentAttributes = attributeDict
        currentText = ""
        
        // Check for WordprocessingML namespace
        let isW = namespaceURI == wNamespace
        
        if isW {
            switch elementName {
            case "p":
                inParagraph = true
                currentParagraphText = ""
            
            case "r":
                inRun = true
            
            case "t":
                inText = true
            
            case "hdr", "ftr":
                // Skip headers and footers for now
                break
            
            case "tbl":
                inTable = true
                currentTable = []
                currentRow = []
                
            case "tr":
                if inTable {
                    inTableRow = true
                    currentRow = []
                }
                
            case "tc":
                if inTable && inTableRow {
                    inTableCell = true
                    currentCellText = ""
                }
                
            default:
                break
            }
        }
        
        // Check for headings (w:pStyle with specific values)
        if isW && elementName == "p" {
            if let styleVal = attributeDict["w:val"] ?? attributeDict["val"] {
                // Check for heading styles
                if styleVal.hasPrefix("Heading") {
                    let levelString = styleVal.replacingOccurrences(of: "Heading", with: "")
                    if let level = Int(levelString) {
                        inHeading = true
                        headingLevel = min(max(level, 1), 6)
                    }
                }
            }
        }
        
        // Check for lists
        if isW {
            if elementName == "ilvl" {
                // List level - determine list type
                // This is simplified - real DOCX has complex list handling
            }
            
            if elementName == "num" {
                listType = .ordered
            } else if elementName == "ilfo" {
                listType = .unordered
            }
        }
        
        // Check for hyperlinks
        if elementName == "hyperlink" && namespaceURI == rNamespace {
            inHyperlink = true
            if let id = attributeDict["r:id"] {
                hyperlinkURL = id
            }
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText {
            currentText += string
        }
        
        if inTableCell {
            currentCellText += string
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
        let isW = namespaceURI == wNamespace
        
        if isW {
            switch elementName {
            case "t":
                inText = false
                if inRun && inParagraph {
                    currentParagraphText += currentText
                }
                if inTableCell {
                    currentCellText = currentText
                }
                currentText = ""
            
            case "r":
                inRun = false
            
            case "p":
                inParagraph = false
                
                if inHeading, let level = headingLevel {
                    let text = currentParagraphText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty {
                        blocks.append(.heading(level: level, text: text))
                        fullText += "\(String(repeating: "#", count: level)) \(text)\n\n"
                    }
                    inHeading = false
                    headingLevel = nil
                } else if inList, let listType = listType {
                    let text = currentParagraphText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty {
                        let block: BlockType = listType == .ordered ? 
                            .listItem(text: text, isOrdered: true) : 
                            .listItem(text: text, isOrdered: false)
                        blocks.append(block)
                        fullText += "\(listType == .ordered ? "1. " : "- ")\(text)\n"
                    }
                } else if inTable {
                    // Handle table end
                    if currentTable.count > 0 {
                        // Convert table to Markdown
                        let tableBlocks = convertTableToMarkdown(currentTable)
                        blocks.append(contentsOf: tableBlocks)
                    }
                    inTable = false
                } else {
                    let text = currentParagraphText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty {
                        blocks.append(.paragraph(text: text))
                        fullText += "\(text)\n\n"
                    }
                }
                
                currentParagraphText = ""
            
            case "tc":
                if inTableCell {
                    currentRow.append(currentCellText)
                    currentCellText = ""
                    inTableCell = false
                }
                
            case "tr":
                if inTableRow {
                    currentTable.append(currentRow)
                    currentRow = []
                    inTableRow = false
                }
                
            case "hyperlink":
                inHyperlink = false
                hyperlinkURL = nil
            
            default:
                break
            }
        }
        
        currentElement = ""
        currentAttributes = [:]
    }
    
    private func finalizeCurrentContent() {
        // Finalize any pending paragraph
        if inParagraph {
            let text = currentParagraphText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                blocks.append(.paragraph(text: text))
                fullText += "\(text)\n\n"
            }
        }
        
        // Finalize any pending table
        if inTable && currentTable.count > 0 {
            let tableBlocks = convertTableToMarkdown(currentTable)
            blocks.append(contentsOf: tableBlocks)
        }
    }
    
    /// Convert a 2D array of table cells to Markdown table blocks
    private func convertTableToMarkdown(_ table: [[String]]) -> [BlockType] {
        var tableBlocks: [BlockType] = []
        
        // Add empty line before table
        tableBlocks.append(.raw(text: ""))
        
        for (rowIndex, row) in table.enumerated() {
            // Clean up each cell
            let cleanedRow = row.map { cell in
                cell.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            
            // Create Markdown table row
            let rowText = "| " + cleanedRow.joined(separator: " | ") + " |"
            tableBlocks.append(.raw(text: rowText))
            
            // Add header separator after first row
            if rowIndex == 0 {
                let separator = "|" + String(repeating: "-", count: cleanedRow.map { $0.count }.reduce(0, +) + cleanedRow.count * 3) + "|"
                tableBlocks.append(.raw(text: separator))
            }
        }
        
        // Add empty line after table
        tableBlocks.append(.raw(text: ""))
        
        return tableBlocks
    }
}

// MARK: - Error Types

enum DOCXParsingError: Error {
    case invalidZIPArchive(error: String)
    case documentXMLNotFound
    case cannotReadDocumentXML
    case invalidEncoding
    case unsupportedFeature(String)
    
    var localizedDescription: String {
        switch self {
        case .invalidZIPArchive(let error):
            return "Invalid DOCX file (not a valid ZIP archive): \(error)"
        case .documentXMLNotFound:
            return "Invalid DOCX file: word/document.xml not found"
        case .cannotReadDocumentXML:
            return "Cannot read document.xml from DOCX file"
        case .invalidEncoding:
            return "Invalid text encoding in DOCX file"
        case .unsupportedFeature(let feature):
            return "Unsupported DOCX feature: \(feature)"
        }
    }
}
