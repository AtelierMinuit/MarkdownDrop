import XCTest
@testable import MarkdownDrop

final class HTMLParserTests: XCTestCase {
    
    private let testBundle = Bundle(for: type(of: self))
    private var parser: HTMLParser!
    
    override func setUp() {
        super.setUp()
        parser = HTMLParser()
    }
    
    override func tearDown() {
        parser = nil
        super.tearDown()
    }
    
    // MARK: - Basic Tests
    
    func testCanParseHTMLExtension() {
        let url = URL(fileURLWithPath: "/test.html")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseHTMExtension() {
        let url = URL(fileURLWithPath: "/test.htm")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseXHTMLExtension() {
        let url = URL(fileURLWithPath: "/test.xhtml")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCannotParseNonHTMLExtension() {
        let url = URL(fileURLWithPath: "/test.txt")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testSupportedExtensions() {
        XCTAssertEqual(parser.supportedExtensions, ["html", "htm", "xhtml"])
    }
    
    // MARK: - Heading Tests
    
    func testParseH1Heading() async throws {
        let html = "<h1>Test Heading</h1>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .heading(let level, let text) = document.blocks[0] {
            XCTAssertEqual(level, 1)
            XCTAssertEqual(text, "Test Heading")
        } else {
            XCTFail("Expected heading block")
        }
    }
    
    func testParseH2Heading() async throws {
        let html = "<h2>Subheading</h2>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .heading(let level, let text) = document.blocks[0] {
            XCTAssertEqual(level, 2)
            XCTAssertEqual(text, "Subheading")
        } else {
            XCTFail("Expected heading block")
        }
    }
    
    func testParseH6Heading() async throws {
        let html = "<h6>Small Heading</h6>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .heading(let level, let text) = document.blocks[0] {
            XCTAssertEqual(level, 6)
            XCTAssertEqual(text, "Small Heading")
        } else {
            XCTFail("Expected heading block")
        }
    }
    
    // MARK: - Paragraph Tests
    
    func testParseParagraph() async throws {
        let html = "<p>This is a paragraph.</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertEqual(text, "This is a paragraph.")
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testParseMultipleParagraphs() async throws {
        let html = "<p>First paragraph.</p><p>Second paragraph.</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 2)
        if case .paragraph(let text1) = document.blocks[0],
           case .paragraph(let text2) = document.blocks[1] {
            XCTAssertEqual(text1, "First paragraph.")
            XCTAssertEqual(text2, "Second paragraph.")
        } else {
            XCTFail("Expected paragraph blocks")
        }
    }
    
    // MARK: - Formatting Tests
    
    func testParseBoldText() async throws {
        let html = "<p>This is <strong>bold</strong> text.</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("bold"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testParseItalicText() async throws {
        let html = "<p>This is <em>italic</em> text.</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("italic"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    // MARK: - Link Tests
    
    func testParseLink() async throws {
        let html = "<p>Check <a href='https://example.com'>this link</a>.</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("this link"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    // MARK: - List Tests
    
    func testParseUnorderedList() async throws {
        let html = "<ul><li>Item 1</li><li>Item 2</li></ul>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 2)
        if case .listItem(let text1, let isOrdered1) = document.blocks[0],
           case .listItem(let text2, let isOrdered2) = document.blocks[1] {
            XCTAssertEqual(text1, "Item 1")
            XCTAssertEqual(text2, "Item 2")
            XCTAssertFalse(isOrdered1)
            XCTAssertFalse(isOrdered2)
        } else {
            XCTFail("Expected list item blocks")
        }
    }
    
    func testParseOrderedList() async throws {
        let html = "<ol><li>First</li><li>Second</li></ol>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 2)
        if case .listItem(let text1, let isOrdered1) = document.blocks[0],
           case .listItem(let text2, let isOrdered2) = document.blocks[1] {
            XCTAssertEqual(text1, "First")
            XCTAssertEqual(text2, "Second")
            XCTAssertTrue(isOrdered1)
            XCTAssertTrue(isOrdered2)
        } else {
            XCTFail("Expected list item blocks")
        }
    }
    
    // MARK: - Blockquote Tests
    
    func testParseBlockquote() async throws {
        let html = "<blockquote>This is a quote</blockquote>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .quote(let text) = document.blocks[0] {
            XCTAssertEqual(text, "This is a quote")
        } else {
            XCTFail("Expected quote block")
        }
    }
    
    // MARK: - Code Block Tests
    
    func testParseCodeBlock() async throws {
        let html = "<pre><code>func test() {}</code></pre>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .code(let text, _) = document.blocks[0] {
            XCTAssertEqual(text, "func test() {}")
        } else {
            XCTFail("Expected code block")
        }
    }
    
    func testParseCodeBlockWithLanguage() async throws {
        let html = "<pre><code class=\"language-swift\">func test() {}</code></pre>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .code(let text, let language) = document.blocks[0] {
            XCTAssertEqual(text, "func test() {}")
            XCTAssertEqual(language, "swift")
        } else {
            XCTFail("Expected code block")
        }
    }
    
    // MARK: - Horizontal Rule Tests
    
    func testParseHorizontalRule() async throws {
        let html = "<p>Above</p><hr><p>Below</p>"
        let document = try await parseHTML(html)
        
        // Should have 3 blocks: paragraph, horizontalRule, paragraph
        XCTAssertEqual(document.blocks.count, 3)
        if case .paragraph = document.blocks[0],
           case .horizontalRule = document.blocks[1],
           case .paragraph = document.blocks[2] {
            // Success
        } else {
            XCTFail("Expected paragraph, horizontalRule, paragraph blocks")
        }
    }
    
    // MARK: - Table Tests
    
    func testParseTable() async throws {
        let html = """
        <table>
            <tr><th>Header 1</th><th>Header 2</th></tr>
            <tr><td>Cell 1</td><td>Cell 2</td></tr>
        </table>
        """
        let document = try await parseHTML(html)
        
        // Should have at least 3 blocks: empty, header row, separator, data row, empty
        XCTAssertGreaterThanOrEqual(document.blocks.count, 3)
        
        // Check that we have raw text blocks for the table
        let rawBlocks = document.blocks.filter { 
            if case .raw = $0 { return true }
            return false
        }
        XCTAssertGreaterThanOrEqual(rawBlocks.count, 3)
    }
    
    func testParseSimpleTable() async throws {
        let html = "<table><tr><td>A</td><td>B</td></tr></table>"
        let document = try await parseHTML(html)
        
        XCTAssertGreaterThan(document.blocks.count, 0)
    }
    
    // MARK: - HTML Entity Tests
    
    func testParseHTMLEntities() async throws {
        let html = "<p>Test &amp; &lt; &gt; &quot;</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("&"))
            XCTAssertTrue(text.contains("<"))
            XCTAssertTrue(text.contains(">"))
            XCTAssertTrue(text.contains("\""))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testParseNumericEntities() async throws {
        let html = "<p>Test &#8212; and &#8217;</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("—"))
            XCTAssertTrue(text.contains("'"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testParseHexEntities() async throws {
        let html = "<p>Test &#x2014; and &#x2019;</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("—"))
            XCTAssertTrue(text.contains("'"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testDecodingHTMLEntitiesExtension() {
        XCTAssertEqual("a &#8212; b".decodingHTMLEntities(), "a — b")
        XCTAssertEqual("a &#x2019; b".decodingHTMLEntities(), "a ' b")
        XCTAssertEqual("a &nbsp; b".decodingHTMLEntities(), "a   b")
        XCTAssertEqual("a &amp; b".decodingHTMLEntities(), "a & b")
    }
    
    // MARK: - Comment Tests
    
    func testIgnoreComments() async throws {
        let html = "<!-- This is a comment --><p>Content</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertEqual(text, "Content")
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    // MARK: - Script/Style Tests
    
    func testIgnoreScripts() async throws {
        let html = "<script>alert('test');</script><p>Content</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertEqual(text, "Content")
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testIgnoreStyles() async throws {
        let html = "<style>body { color: red; }</style><p>Content</p>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertEqual(text, "Content")
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    // MARK: - Complex HTML Tests
    
    func testParseComplexHTML() async throws {
        let html = """
        <html>
        <head><title>Test</title></head>
        <body>
        <h1>Title</h1>
        <p>Paragraph with <strong>bold</strong> and <em>italic</em>.</p>
        <ul><li>Item 1</li><li>Item 2</li></ul>
        <blockquote>Quote</blockquote>
        </body>
        </html>
        """
        let document = try await parseHTML(html)
        
        XCTAssertGreaterThanOrEqual(document.blocks.count, 4)
    }
    
    // MARK: - Edge Case Tests
    
    func testParseEmptyHTML() async throws {
        let html = ""
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 0)
    }
    
    func testParseHTMLWithWhitespace() async throws {
        let html = "   <p>   Content   </p>   "
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertEqual(text, "Content")
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    func testParseNestedElements() async throws {
        let html = "<div><p>Nested <strong>content</strong></p></div>"
        let document = try await parseHTML(html)
        
        XCTAssertEqual(document.blocks.count, 1)
        if case .paragraph(let text) = document.blocks[0] {
            XCTAssertTrue(text.contains("Nested"))
            XCTAssertTrue(text.contains("content"))
        } else {
            XCTFail("Expected paragraph block")
        }
    }
    
    // MARK: - Helper Methods
    
    private func parseHTML(_ html: String) async throws -> ParsedDocument {
        // Create a temporary file
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("test_\(UUID().uuidString).html")
        
        try html.write(to: tempURL, atomically: true, encoding: .utf8)
        
        defer {
            try? FileManager.default.removeItem(at: tempURL)
        }
        
        return try await parser.parse(tempURL)
    }
}
