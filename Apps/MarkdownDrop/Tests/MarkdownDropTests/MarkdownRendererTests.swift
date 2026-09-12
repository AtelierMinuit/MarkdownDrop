import XCTest
@testable import MarkdownDrop

final class MarkdownRendererTests: XCTestCase {

    func testHeadingH1() {
        let attr = MarkdownRenderer.attributed(from: "# Título")
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("Título"))
    }

    func testBoldInline() {
        let attr = MarkdownRenderer.attributed(from: "Esto es **importante** texto")
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("importante"))
        XCTAssertFalse(str.contains("**"))
    }

    func testItalicInline() {
        let attr = MarkdownRenderer.attributed(from: "Texto *cursiva* aquí")
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("cursiva"))
        XCTAssertFalse(str.contains("*cursiva*"))
    }

    func testInlineCode() {
        let attr = MarkdownRenderer.attributed(from: "Usa `código` ahora")
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("código"))
        XCTAssertFalse(str.contains("`código`"))
    }

    func testBulletList() {
        let md = "- Uno\n- Dos\n- Tres"
        let attr = MarkdownRenderer.attributed(from: md)
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("Uno"))
        XCTAssertTrue(str.contains("Dos"))
        XCTAssertTrue(str.contains("Tres"))
    }

    func testOrderedList() {
        let md = "1. Primero\n2. Segundo"
        let attr = MarkdownRenderer.attributed(from: md)
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("Primero"))
        XCTAssertTrue(str.contains("Segundo"))
    }

    func testBlockquote() {
        let attr = MarkdownRenderer.attributed(from: "> Una cita")
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("Una cita"))
    }

    func testCodeBlock() {
        let md = "```\ncódigo\nmulti\nlínea\n```"
        let attr = MarkdownRenderer.attributed(from: md)
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("código"))
        XCTAssertTrue(str.contains("multi"))
        XCTAssertTrue(str.contains("línea"))
    }

    func testEmptyString() {
        let attr = MarkdownRenderer.attributed(from: "")
        XCTAssertEqual(String(attr.characters), "")
    }

    func testPlainText() {
        let attr = MarkdownRenderer.attributed(from: "Solo texto plano")
        XCTAssertTrue(String(attr.characters).contains("Solo texto plano"))
    }

    func testMixedContent() {
        let md = """
        # Encabezado

        Un párrafo con **negrita** y *cursiva*.

        - Item 1
        - Item 2

        > Cita

        ```
        bloque de código
        ```
        """
        let attr = MarkdownRenderer.attributed(from: md)
        let str = String(attr.characters)
        XCTAssertTrue(str.contains("Encabezado"))
        XCTAssertTrue(str.contains("negrita"))
        XCTAssertTrue(str.contains("cursiva"))
        XCTAssertTrue(str.contains("Item 1"))
        XCTAssertTrue(str.contains("Cita"))
        XCTAssertTrue(str.contains("bloque de código"))
    }
}
