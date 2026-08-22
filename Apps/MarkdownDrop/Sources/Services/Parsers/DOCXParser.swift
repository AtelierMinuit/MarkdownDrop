import Foundation
import UniformTypeIdentifiers
import Zip

/// Parser for DOCX files (Office Open XML format)
/// DOCX files are essentially ZIP archives containing XML files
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
            
            // Extract the main document XML
            let documentXML = try extractDocumentXML(from: data)
            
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
    
    /// Extract document.xml from DOCX ZIP archive
    private func extractDocumentXML(from data: Data) throws -> String {
        // DOCX structure: word/document.xml contains the main content
        guard let zipArchive = try? ZipArchive(data: data, accessMode: .read) else {
            throw DOCXParsingError.invalidZIPArchive
        }
        
        defer { zipArchive.close() }
        
        // Navigate to word/document.xml
        guard let documentEntry = zipArchive["word/document.xml"] else {
            throw DOCXParsingError.documentXMLNotFound
        }
        
        guard let xmlData = try documentEntry.read() else {
            throw DOCXParsingError.cannotReadDocumentXML
        }
        
        guard let xmlString = String(data: xmlData, encoding: .utf8) else {
            throw DOCXParsingError.invalidEncoding
        }
        
        return xmlString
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
                // TODO: Table support
                break
            
            case "drawing":
                // TODO: Image support
                break
            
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
                } else {
                    let text = currentParagraphText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty {
                        blocks.append(.paragraph(text: text))
                        fullText += "\(text)\n\n"
                    }
                }
                
                currentParagraphText = ""
            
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
    
    func parser(_ parser: XMLParser, didEndMappingPrefix prefix: String) {
        // Handle namespace end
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
        
        // Finalize any pending list
        if !currentListItems.isEmpty {
            for item in currentListItems {
                let block: BlockType = listType == .ordered ? 
                    .listItem(text: item, isOrdered: true) : 
                    .listItem(text: item, isOrdered: false)
                blocks.append(block)
            }
            currentListItems = []
        }
    }
}

// MARK: - Error Types

enum DOCXParsingError: Error {
    case invalidZIPArchive
    case documentXMLNotFound
    case cannotReadDocumentXML
    case invalidEncoding
    case unsupportedFeature(String)
    
    var localizedDescription: String {
        switch self {
        case .invalidZIPArchive:
            return "Invalid DOCX file: not a valid ZIP archive"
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

// MARK: - ZIP Archive Support

/// Simple ZIP archive reader for DOCX files
struct ZipArchive {
    private let data: Data
    private let accessMode: AccessMode
    private var archive: UnsafeMutablePointer<zip_t>?
    
    enum AccessMode {
        case read
        case write
    }
    
    init?(data: Data, accessMode: AccessMode) {
        self.data = data
        self.accessMode = accessMode
        
        // Create temporary file for zip operations
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("docx_temp_\(UUID().uuidString).zip")
        
        do {
            try data.write(to: tempURL, options: [.atomic])
            
            var error: Int32 = 0
            archive = zip_open(tempURL.path, accessMode == .read ? 0 : ZIP_CREATE, &error)
            
            if archive == nil {
                try? FileManager.default.removeItem(at: tempURL)
                return nil
            }
            
            // Store temp URL for cleanup
            _tempURL = tempURL
        }
    }
    
    private var _tempURL: URL?
    
    subscript(name: String) -> ZipEntry? {
        get {
            var entry: UnsafeMutablePointer<zip_stat_t>? = nil
            let statResult = zip_stat_init_with_name(archive, name, 0, &entry)
            
            if statResult != 0 || entry == nil {
                return nil
            }
            
            return ZipEntry(archive: archive!, stat: entry!)
        }
    }
    
    func close() {
        if let archive = archive {
            zip_close(archive)
            self.archive = nil
        }
        
        if let tempURL = _tempURL {
            try? FileManager.default.removeItem(at: tempURL)
            _tempURL = nil
        }
    }
    
    deinit {
        close()
    }
}

struct ZipEntry {
    private let archive: UnsafeMutablePointer<zip_t>
    private let stat: zip_stat_t
    
    init(archive: UnsafeMutablePointer<zip_t>, stat: zip_stat_t) {
        self.archive = archive
        self.stat = stat
    }
    
    func read() throws -> Data? {
        guard let file = zip_fopen_index(archive, stat.index, 0) else {
            return nil
        }
        
        defer { zip_fclose(file) }
        
        let bufferSize = Int(stat.size)
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        
        let bytesRead = zip_fread(file, &buffer, UInt64(bufferSize))
        
        if bytesRead < 0 {
            throw ZIPError.readFailed
        }
        
        return Data(bytes: buffer, count: Int(bytesRead))
    }
}

enum ZIPError: Error {
    case readFailed
    case writeFailed
    case notFound
    
    var localizedDescription: String {
        switch self {
        case .readFailed: return "Failed to read from ZIP archive"
        case .writeFailed: return "Failed to write to ZIP archive"
        case .notFound: return "File not found in ZIP archive"
        }
    }
}
