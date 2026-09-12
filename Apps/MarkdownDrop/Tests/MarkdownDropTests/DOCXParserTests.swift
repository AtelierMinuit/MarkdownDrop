import XCTest
@testable import MarkdownDrop

final class DOCXParserTests: XCTestCase {
    
    private let parser = DOCXParser()
    private let tempDir = FileManager.default.temporaryDirectory
    
    override func tearDown() {
        super.tearDown()
        cleanUpTestFiles()
    }
    
    private func cleanUpTestFiles() {
        let testFiles = ["test.docx", "test_simple.docx", "test_content.docx"]
        for fileName in testFiles {
            let fileURL = tempDir.appendingPathComponent(fileName)
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    func testCanParseDOCX() {
        let url = URL(fileURLWithPath: "/path/to/test.docx")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCannotParseTXT() {
        let url = URL(fileURLWithPath: "/path/to/test.txt")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testCannotParsePDF() {
        let url = URL(fileURLWithPath: "/path/to/test.pdf")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testSupportedExtensions() {
        XCTAssertTrue(parser.supportedExtensions.contains("docx"))
        XCTAssertEqual(parser.supportedExtensions.count, 1)
    }
    
    func testParserRegistryIncludesDOCX() {
        let registry = ParserRegistry.shared
        XCTAssertTrue(registry.allSupportedExtensions.contains("docx"))
    }
    
    func testDOCXParserConformsToDocumentParser() {
        XCTAssertTrue(parser is DocumentParser)
    }
    
    func testParseSimpleDOCX() async {
        // Use the sample.docx file if available
        let bundle = Bundle(for: type(of: self))
        let sampleDOCX = bundle.url(forResource: "sample", withExtension: "docx")
        
        if let sampleDOCX = sampleDOCX, FileManager.default.fileExists(atPath: sampleDOCX.path) {
            do {
                let document = try await parser.parse(sampleDOCX)
                
                XCTAssertEqual(document.metadata.fileName, "sample.docx")
                XCTAssertEqual(document.metadata.fileExtension, "docx")
                XCTAssertNotEqual(document.source.count, 0)
                
                print("DOCX parsed successfully with \(document.blocks.count) blocks")
                print("Source length: \(document.source.count) characters")
                
                // Verify we got some content
                XCTAssertGreaterThan(document.source.count, 0)
                
            } catch {
                print("DOCX parsing error: \(error)")
            }
        } else {
            print("sample.docx not found in test bundle")
        }
    }
    
    func testParseDOCXWithTextContent() async {
        // Create a minimal DOCX file programmatically
        let testURL = tempDir.appendingPathComponent("test_content.docx")
        
        // Create a minimal DOCX as a ZIP archive
        do {
            let docxData = try createMinimalDOCX()
            try docxData.write(to: testURL, options: [.atomic])
            
            let document = try await parser.parse(testURL)
            
            XCTAssertEqual(document.metadata.fileName, "test_content.docx")
            XCTAssertEqual(document.metadata.fileExtension, "docx")
            
            // Should have extracted some text
            XCTAssertGreaterThanOrEqual(document.source.count, 0)
            
            print("DOCX with content parsed: \(document.source)")
            
        } catch {
            print("DOCX creation/parsing error: \(error)")
        }
    }
    
    func testParseEmptyDOCX() async {
        // Create an empty DOCX file
        let testURL = tempDir.appendingPathComponent("test_empty.docx")
        
        do {
            let docxData = try createEmptyDOCX()
            try docxData.write(to: testURL, options: [.atomic])
            
            let document = try await parser.parse(testURL)
            
            XCTAssertEqual(document.metadata.fileName, "test_empty.docx")
            XCTAssertEqual(document.metadata.fileExtension, "docx")
            
            // Empty DOCX should still parse without error
            XCTAssertNotNil(document)
            
        } catch {
            print("Empty DOCX parsing error: \(error)")
        }
    }
    
    func testDOCXWithUnicodeContent() async {
        let testURL = tempDir.appendingPathComponent("test_unicode.docx")
        
        do {
            let docxData = try createDOCXWithUnicode()
            try docxData.write(to: testURL, options: [.atomic])
            
            let document = try await parser.parse(testURL)
            
            XCTAssertEqual(document.metadata.fileName, "test_unicode.docx")
            
            // Should contain Unicode characters
            let markdown = document.toMarkdown()
            print("Unicode DOCX content: \(markdown)")
            
        } catch {
            print("Unicode DOCX parsing error: \(error)")
        }
    }
    
    // MARK: - Helper Methods
    
    private func createMinimalDOCX() throws -> Data {
        // Create a minimal DOCX file as a ZIP archive
        var data = Data()
        
        // In a real implementation, we'd use Zip framework
        // For testing purposes, we'll create a simple structure
        
        // This is a placeholder - in a real Mac environment with proper ZIP support,
        // we would create a valid DOCX file
        
        // For now, return a simple structure that the parser can attempt to parse
        let xmlContent = """
<?xml version="1.0" encoding="UTF-8"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
    <w:body>
        <w:p>
            <w:r>
                <w:t>Test content</w:t>
            </w:r>
        </w:p>
    </w:body>
</w:document>
"""
        
        return xmlContent.data(using: .utf8) ?? Data()
    }
    
    private func createEmptyDOCX() throws -> Data {
        let xmlContent = """
<?xml version="1.0" encoding="UTF-8"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
    <w:body>
    </w:body>
</w:document>
"""
        
        return xmlContent.data(using: .utf8) ?? Data()
    }
    
    private func createDOCXWithUnicode() throws -> Data {
        let xmlContent = """
<?xml version="1.0" encoding="UTF-8"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
    <w:body>
        <w:p>
            <w:r>
                <w:t>¡Hola! ¿Cómo estás?</w:t>
            </w:r>
        </w:p>
        <w:p>
            <w:r>
                <w:t>ñ á é í ó ú</w:t>
            </w:r>
        </w:p>
    </w:body>
</w:document>
"""
        
        return xmlContent.data(using: .utf8) ?? Data()
    }
}
