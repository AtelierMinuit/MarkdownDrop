import XCTest
@testable import MarkdownDrop

final class TXTParserTests: XCTestCase {
    
    private let parser = TXTParser()
    private let testBundle = Bundle(for: type(of: self))
    
    func testCanParseTXT() {
        let url = URL(fileURLWithPath: "/path/to/test.txt")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseText() {
        let url = URL(fileURLWithPath: "/path/to/test.text")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseMD() {
        let url = URL(fileURLWithPath: "/path/to/test.md")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseMarkdown() {
        let url = URL(fileURLWithPath: "/path/to/test.markdown")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCannotParseHTML() {
        let url = URL(fileURLWithPath: "/path/to/test.html")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testCannotParsePDF() {
        let url = URL(fileURLWithPath: "/path/to/test.pdf")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testSupportedExtensions() {
        XCTAssertTrue(parser.supportedExtensions.contains("txt"))
        XCTAssertTrue(parser.supportedExtensions.contains("text"))
        XCTAssertTrue(parser.supportedExtensions.contains("md"))
        XCTAssertTrue(parser.supportedExtensions.contains("markdown"))
    }
    
    func testParseSimpleTXT() async {
        // Create a temporary file
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_simple.txt")
        
        let content = "Hola mundo"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.metadata.fileName, "test_simple.txt")
            XCTAssertEqual(document.metadata.fileExtension, "txt")
            XCTAssertEqual(document.source, "Hola mundo")
            
            // Should have one paragraph block
            XCTAssertEqual(document.blocks.count, 1)
            if case .paragraph(let text) = document.blocks.first {
                XCTAssertEqual(text, "Hola mundo")
            } else {
                XCTFail("Expected paragraph block")
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithMultipleParagraphs() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_paragraphs.txt")
        
        let content = "Primer párrafo\n\nSegundo párrafo\n\nTercer párrafo"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.blocks.count, 3)
            
            for (index, block) in document.blocks.enumerated() {
                if case .paragraph(let text) = block {
                    switch index {
                    case 0: XCTAssertEqual(text, "Primer párrafo")
                    case 1: XCTAssertEqual(text, "Segundo párrafo")
                    case 2: XCTAssertEqual(text, "Tercer párrafo")
                    default: XCTFail("Unexpected block index")
                    }
                } else {
                    XCTFail("Expected paragraph block at index \(index)")
                }
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithHeadings() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_headings.txt")
        
        let content = "# Encabezado 1\n\n## Encabezado 2\n\n### Encabezado 3"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.blocks.count, 3)
            
            if case .heading(let level1, let text1) = document.blocks[0] {
                XCTAssertEqual(level1, 1)
                XCTAssertEqual(text1, "Encabezado 1")
            } else {
                XCTFail("Expected heading block at index 0")
            }
            
            if case .heading(let level2, let text2) = document.blocks[1] {
                XCTAssertEqual(level2, 2)
                XCTAssertEqual(text2, "Encabezado 2")
            } else {
                XCTFail("Expected heading block at index 1")
            }
            
            if case .heading(let level3, let text3) = document.blocks[2] {
                XCTAssertEqual(level3, 3)
                XCTAssertEqual(text3, "Encabezado 3")
            } else {
                XCTFail("Expected heading block at index 2")
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithLists() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_lists.txt")
        
        let content = "- Item 1\n- Item 2\n- Item 3\n\n1. Ordered 1\n2. Ordered 2"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            // Should have 5 list items
            XCTAssertEqual(document.blocks.count, 5)
            
            // First 3 should be unordered
            for i in 0..<3 {
                if case .listItem(let text, let isOrdered) = document.blocks[i] {
                    XCTAssertFalse(isOrdered)
                    XCTAssertEqual(text, "Item \(i + 1)")
                } else {
                    XCTFail("Expected unordered list item at index \(i)")
                }
            }
            
            // Next 2 should be ordered
            for i in 3..<5 {
                if case .listItem(let text, let isOrdered) = document.blocks[i] {
                    XCTAssertTrue(isOrdered)
                    XCTAssertEqual(text, "Ordered \(i - 2)")
                } else {
                    XCTFail("Expected ordered list item at index \(i)")
                }
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithUnicode() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_unicode.txt")
        
        let content = "¡Hola! ¿Cómo estás? ñ á é í ó ú"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.blocks.count, 1)
            if case .paragraph(let text) = document.blocks.first {
                XCTAssertEqual(text, content)
            } else {
                XCTFail("Expected paragraph block")
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseEmptyTXT() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_empty.txt")
        
        let content = ""
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.source, "")
            XCTAssertEqual(document.blocks.count, 0)
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithCodeBlocks() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_code.txt")
        
        let content = "```swift\nlet x = 5\n```\n\n```\nprint('hello')\n```"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.blocks.count, 2)
            
            if case .code(let text1, let lang1) = document.blocks[0] {
                XCTAssertEqual(lang1, "swift")
                XCTAssertTrue(text1.contains("let x = 5"))
            } else {
                XCTFail("Expected code block at index 0")
            }
            
            if case .code(let text2, let lang2) = document.blocks[1] {
                XCTAssertNil(lang2)
                XCTAssertTrue(text2.contains("print('hello')"))
            } else {
                XCTFail("Expected code block at index 1")
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseTXTWithQuotes() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_quotes.txt")
        
        let content = "> Esto es una cita\n> Con múltiples líneas"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.blocks.count, 1)
            if case .quote(let text) = document.blocks.first {
                XCTAssertTrue(text.contains("Esto es una cita"))
                XCTAssertTrue(text.contains("Con múltiples líneas"))
            } else {
                XCTFail("Expected quote block")
            }
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
}
