import XCTest
@testable import MarkdownDrop

final class HTMLParserTests: XCTestCase {
    
    private let parser = HTMLParser()
    
    func testCanParseHTML() {
        let url = URL(fileURLWithPath: "/path/to/test.html")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseHTM() {
        let url = URL(fileURLWithPath: "/path/to/test.htm")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseXHTML() {
        let url = URL(fileURLWithPath: "/path/to/test.xhtml")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCannotParseTXT() {
        let url = URL(fileURLWithPath: "/path/to/test.txt")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testSupportedExtensions() {
        XCTAssertTrue(parser.supportedExtensions.contains("html"))
        XCTAssertTrue(parser.supportedExtensions.contains("htm"))
        XCTAssertTrue(parser.supportedExtensions.contains("xhtml"))
    }
    
    func testParseSimpleHTML() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_simple.html")
        
        let content = "<html><body><p>Hola mundo</p></body></html>"
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.metadata.fileName, "test_simple.html")
            XCTAssertEqual(document.metadata.fileExtension, "html")
            
            // Should have one paragraph block
            XCTAssertGreaterThanOrEqual(document.blocks.count, 1)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("Hola mundo"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithHeadings() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_headings.html")
        
        let content = """
        <html><body>
            <h1>Encabezado 1</h1>
            <h2>Encabezado 2</h2>
            <h3>Encabezado 3</h3>
            <h4>Encabezado 4</h4>
            <h5>Encabezado 5</h5>
            <h6>Encabezado 6</h6>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("# Encabezado 1"))
            XCTAssertTrue(markdown.contains("## Encabezado 2"))
            XCTAssertTrue(markdown.contains("### Encabezado 3"))
            XCTAssertTrue(markdown.contains("#### Encabezado 4"))
            XCTAssertTrue(markdown.contains("##### Encabezado 5"))
            XCTAssertTrue(markdown.contains("###### Encabezado 6"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithParagraphs() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_paragraphs.html")
        
        let content = """
        <html><body>
            <p>Primer párrafo</p>
            <p>Segundo párrafo</p>
            <p>Tercer párrafo</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("Primer párrafo"))
            XCTAssertTrue(markdown.contains("Segundo párrafo"))
            XCTAssertTrue(markdown.contains("Tercer párrafo"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithBoldAndItalic() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_formatting.html")
        
        let content = """
        <html><body>
            <p>Texto con <strong>negrita</strong> y <em>cursiva</em>.</p>
            <p>También <b>más negrita</b> y <i>más cursiva</i>.</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("**negrita**"))
            XCTAssertTrue(markdown.contains("*cursiva*"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithLinks() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_links.html")
        
        let content = """
        <html><body>
            <p><a href="https://ejemplo.com">Enlace a ejemplo</a></p>
            <p><a href="https://otro.com">Otro enlace</a></p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("[Enlace a ejemplo](https://ejemplo.com)"))
            XCTAssertTrue(markdown.contains("[Otro enlace](https://otro.com)"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithUnorderedLists() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_ul.html")
        
        let content = """
        <html><body>
            <ul>
                <li>Item 1</li>
                <li>Item 2</li>
                <li>Item 3</li>
            </ul>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("- Item 1"))
            XCTAssertTrue(markdown.contains("- Item 2"))
            XCTAssertTrue(markdown.contains("- Item 3"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithOrderedLists() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_ol.html")
        
        let content = """
        <html><body>
            <ol>
                <li>Primer elemento</li>
                <li>Segundo elemento</li>
                <li>Tercer elemento</li>
            </ol>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("1. Primer elemento"))
            XCTAssertTrue(markdown.contains("2. Segundo elemento"))
            XCTAssertTrue(markdown.contains("3. Tercer elemento"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithBlockquotes() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_blockquote.html")
        
        let content = """
        <html><body>
            <blockquote>
                <p>Esto es una cita en bloque.</p>
            </blockquote>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("> Esto es una cita en bloque"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithCodeBlocks() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_code.html")
        
        let content = """
        <html><body>
            <pre><code>
function hello() {
    return "Hola mundo";
}
            </code></pre>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("```"))
            XCTAssertTrue(markdown.contains("function hello()"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLIgnoresScripts() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_scripts.html")
        
        let content = """
        <html><head>
            <script>console.log("Este script debe ser ignorado");</script>
            <style>body { color: red; }</style>
        </head><body>
            <p>Contenido visible</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("Contenido visible"))
            XCTAssertFalse(markdown.contains("console.log"))
            XCTAssertFalse(markdown.contains("body { color: red; }"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithHTMLEntities() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_entities.html")
        
        let content = """
        <html><body>
            <p>&amp; &lt; &gt; &quot; &copy; &reg; &euro;</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("& < > \" © ® €"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithUnicode() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_unicode.html")
        
        let content = """
        <html><body>
            <p>¡Hola! ¿Cómo estás? ñ á é í ó ú</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("¡Hola! ¿Cómo estás? ñ á é í ó ú"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseEmptyHTML() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_empty.html")
        
        let content = ""
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            XCTAssertEqual(document.source, "")
            XCTAssertEqual(document.toMarkdown(), "")
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
    
    func testParseHTMLWithHorizontalRule() async {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("test_hr.html")
        
        let content = """
        <html><body>
            <p>Texto arriba</p>
            <hr>
            <p>Texto abajo</p>
        </body></html>
        """
        try? content.write(to: tempFile, atomically: true, encoding: .utf8)
        
        do {
            let document = try await parser.parse(tempFile)
            
            let markdown = document.toMarkdown()
            XCTAssertTrue(markdown.contains("Texto arriba"))
            XCTAssertTrue(markdown.contains("---"))
            XCTAssertTrue(markdown.contains("Texto abajo"))
        } catch {
            XCTFail("Parsing failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: tempFile)
        }
    }
}
