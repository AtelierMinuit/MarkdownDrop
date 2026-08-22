import XCTest
@testable import MarkdownDrop

final class ParsedDocumentTests: XCTestCase {
    
    func testEmptyDocument() {
        let document = ParsedDocument()
        XCTAssertEqual(document.source, "")
        XCTAssertEqual(document.blocks.count, 0)
        XCTAssertEqual(document.toMarkdown(), "")
    }
    
    func testDocumentWithSingleParagraph() {
        let blocks: [BlockType] = [.paragraph(text: "Hola mundo")]
        let document = ParsedDocument(source: "Hola mundo", blocks: blocks)
        
        XCTAssertEqual(document.blocks.count, 1)
        XCTAssertEqual(document.toMarkdown(), "Hola mundo")
    }
    
    func testDocumentWithMultipleParagraphs() {
        let blocks: [BlockType] = [
            .paragraph(text: "Primer párrafo"),
            .paragraph(text: "Segundo párrafo")
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("Primer párrafo"))
        XCTAssertTrue(markdown.contains("Segundo párrafo"))
    }
    
    func testDocumentWithHeadings() {
        let blocks: [BlockType] = [
            .heading(level: 1, text: "Encabezado 1"),
            .heading(level: 2, text: "Encabezado 2"),
            .heading(level: 3, text: "Encabezado 3")
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("# Encabezado 1"))
        XCTAssertTrue(markdown.contains("## Encabezado 2"))
        XCTAssertTrue(markdown.contains("### Encabezado 3"))
    }
    
    func testDocumentWithLists() {
        let blocks: [BlockType] = [
            .listItem(text: "Item 1", isOrdered: false),
            .listItem(text: "Item 2", isOrdered: false),
            .listItem(text: "Item 3", isOrdered: true)
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("- Item 1"))
        XCTAssertTrue(markdown.contains("- Item 2"))
        XCTAssertTrue(markdown.contains("1. Item 3"))
    }
    
    func testDocumentWithCodeBlocks() {
        let blocks: [BlockType] = [
            .code(text: "let x = 5", language: "swift"),
            .code(text: "print('hello')", language: nil)
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("```swift"))
        XCTAssertTrue(markdown.contains("let x = 5"))
        XCTAssertTrue(markdown.contains("```\nprint('hello')\n```"))
    }
    
    func testDocumentWithQuotes() {
        let blocks: [BlockType] = [
            .quote(text: "Esto es una cita")
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("> Esto es una cita"))
    }
    
    func testDocumentWithHorizontalRule() {
        let blocks: [BlockType] = [
            .paragraph(text: "Texto arriba"),
            .horizontalRule,
            .paragraph(text: "Texto abajo")
        ]
        let document = ParsedDocument(blocks: blocks)
        
        let markdown = document.toMarkdown()
        XCTAssertTrue(markdown.contains("Texto arriba"))
        XCTAssertTrue(markdown.contains("---"))
        XCTAssertTrue(markdown.contains("Texto abajo"))
    }
    
    func testDocumentMetadata() {
        let metadata = DocumentMetadata(
            fileName: "test.txt",
            fileExtension: "txt",
            originalURL: URL(fileURLWithPath: "/path/to/test.txt"),
            encoding: "UTF-8",
            characterCount: 100,
            lineCount: 10
        )
        let document = ParsedDocument(metadata: metadata)
        
        XCTAssertEqual(document.metadata.fileName, "test.txt")
        XCTAssertEqual(document.metadata.fileExtension, "txt")
        XCTAssertEqual(document.metadata.encoding, "UTF-8")
        XCTAssertEqual(document.metadata.characterCount, 100)
        XCTAssertEqual(document.metadata.lineCount, 10)
    }
}
