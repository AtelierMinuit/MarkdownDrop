import XCTest
@testable import MarkdownDrop

final class MarkdownExporterTests: XCTestCase {
    
    private let exporter = MarkdownExporter()
    private let tempDir = FileManager.default.temporaryDirectory
    
    override func tearDown() {
        super.tearDown()
        // Clean up any test files
        cleanUpTestFiles()
    }
    
    private func cleanUpTestFiles() {
        let testFiles = ["test.md", "test.txt.md", "test-2.md", "test-3.md"]
        for fileName in testFiles {
            let fileURL = tempDir.appendingPathComponent(fileName)
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    func testExportSimpleDocument() async {
        let document = ParsedDocument(
            source: "Hola mundo",
            metadata: DocumentMetadata(
                fileName: "test.txt",
                fileExtension: "txt",
                originalURL: nil,
                encoding: "UTF-8",
                characterCount: 11,
                lineCount: 1
            ),
            blocks: [.paragraph(text: "Hola mundo")]
        )
        
        let outputURL = tempDir.appendingPathComponent("test.md")
        
        do {
            let savedURL = try await exporter.export(document, to: outputURL)
            
            XCTAssertTrue(FileManager.default.fileExists(atPath: savedURL.path))
            
            let content = try String(contentsOf: savedURL, encoding: .utf8)
            XCTAssertEqual(content, "Hola mundo")
        } catch {
            XCTFail("Export failed: \(error)")
        }
    }
    
    func testExportDocumentWithMultipleBlocks() async {
        let document = ParsedDocument(
            blocks: [
                .heading(level: 1, text: "Encabezado"),
                .paragraph(text: "Un párrafo"),
                .listItem(text: "Item 1", isOrdered: false),
                .code(text: "let x = 5", language: "swift")
            ]
        )
        
        let outputURL = tempDir.appendingPathComponent("test_multi.md")
        
        do {
            let savedURL = try await exporter.export(document, to: outputURL)
            
            XCTAssertTrue(FileManager.default.fileExists(atPath: savedURL.path))
            
            let content = try String(contentsOf: savedURL, encoding: .utf8)
            XCTAssertTrue(content.contains("# Encabezado"))
            XCTAssertTrue(content.contains("Un párrafo"))
            XCTAssertTrue(content.contains("- Item 1"))
            XCTAssertTrue(content.contains("```swift"))
            XCTAssertTrue(content.contains("let x = 5"))
        } catch {
            XCTFail("Export failed: \(error)")
        }
    }
    
    func testExportMultipleDocuments() async {
        let doc1 = ParsedDocument(
            metadata: DocumentMetadata(fileName: "file1.txt", fileExtension: "txt"),
            blocks: [.paragraph(text: "Contenido 1")]
        )
        
        let doc2 = ParsedDocument(
            metadata: DocumentMetadata(fileName: "file2.html", fileExtension: "html"),
            blocks: [.paragraph(text: "Contenido 2")]
        )
        
        let outputDir = tempDir.appendingPathComponent("test_output")
        
        do {
            let savedURLs = try await exporter.exportMultiple([doc1, doc2], to: outputDir)
            
            XCTAssertEqual(savedURLs.count, 2)
            
            for url in savedURLs {
                XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
            }
            
            // Check file names
            let fileNames = savedURLs.map { $0.lastPathComponent }
            XCTAssertTrue(fileNames.contains("file1.md"))
            XCTAssertTrue(fileNames.contains("file2.md"))
        } catch {
            XCTFail("Export failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: outputDir)
        }
    }
    
    func testGenerateOutputURL() {
        let sourceURL = URL(fileURLWithPath: "/path/to/document.txt")
        let destinationDir = URL(fileURLWithPath: "/output/")
        
        let outputURL = exporter.generateOutputURL(for: sourceURL, in: destinationDir)
        
        XCTAssertEqual(outputURL.lastPathComponent, "document.md")
        XCTAssertEqual(outputURL.path, "/output/document.md")
    }
    
    func testGenerateOutputURLWithMultipleExtensions() {
        let sourceURL = URL(fileURLWithPath: "/path/to/document.final.txt")
        let destinationDir = URL(fileURLWithPath: "/output/")
        
        let outputURL = exporter.generateOutputURL(for: sourceURL, in: destinationDir)
        
        XCTAssertEqual(outputURL.lastPathComponent, "document.final.md")
    }
    
    func testGenerateUniqueURL() {
        // Create a test file first
        let originalURL = tempDir.appendingPathComponent("test.md")
        try? "Contenido existente".write(to: originalURL, atomically: true, encoding: .utf8)
        
        let uniqueURL = exporter.generateUniqueURL(from: originalURL)
        
        XCTAssertNotEqual(uniqueURL, originalURL)
        XCTAssertTrue(uniqueURL.lastPathComponent.hasPrefix("test-"))
        XCTAssertTrue(uniqueURL.lastPathComponent.hasSuffix(".md"))
    }
    
    func testGenerateUniqueURLMultipleConflicts() {
        // Create multiple test files
        let baseURL = tempDir.appendingPathComponent("test.md")
        try? "1".write(to: baseURL, atomically: true, encoding: .utf8)
        
        let url2 = tempDir.appendingPathComponent("test-2.md")
        try? "2".write(to: url2, atomically: true, encoding: .utf8)
        
        let uniqueURL1 = exporter.generateUniqueURL(from: baseURL)
        XCTAssertEqual(uniqueURL1.lastPathComponent, "test-2.md")
        
        // Now create test-2.md and try again
        let uniqueURL2 = exporter.generateUniqueURL(from: baseURL)
        XCTAssertEqual(uniqueURL2.lastPathComponent, "test-3.md")
    }
    
    func testCreateDirectoryIfNeeded() {
        let newDir = tempDir.appendingPathComponent("new_directory")
        
        XCTAssertFalse(FileManager.default.fileExists(atPath: newDir.path))
        
        do {
            try exporter.createDirectoryIfNeeded(at: newDir)
            
            var isDirectory: ObjCBool = false
            XCTAssertTrue(FileManager.default.fileExists(atPath: newDir.path, isDirectory: &isDirectory))
            XCTAssertTrue(isDirectory.boolValue)
        } catch {
            XCTFail("Directory creation failed: \(error)")
        } finally {
            try? FileManager.default.removeItem(at: newDir)
        }
    }
    
    func testResolveFileConflict() {
        let testURL = tempDir.appendingPathComponent("conflict_test.md")
        
        // Test when file doesn't exist
        do {
            let resolvedURL = try exporter.resolveFileConflict(for: testURL)
            XCTAssertEqual(resolvedURL, testURL)
        } catch {
            XCTFail("Should not throw when file doesn't exist")
        }
        
        // Test when file exists
        try? "Contenido".write(to: testURL, atomically: true, encoding: .utf8)
        
        do {
            let resolvedURL = try exporter.resolveFileConflict(for: testURL)
            XCTAssertNotEqual(resolvedURL, testURL)
            XCTAssertTrue(resolvedURL.lastPathComponent.hasPrefix("conflict_test-"))
        } catch {
            XCTFail("Should not throw when file exists")
        } finally {
            try? FileManager.default.removeItem(at: testURL)
        }
    }
    
    func testExportWithUnicodeContent() async {
        let document = ParsedDocument(
            blocks: [.paragraph(text: "¡Hola! ¿Cómo estás? ñ á é í ó ú")]
        )
        
        let outputURL = tempDir.appendingPathComponent("unicode.md")
        
        do {
            let savedURL = try await exporter.export(document, to: outputURL)
            
            XCTAssertTrue(FileManager.default.fileExists(atPath: savedURL.path))
            
            let content = try String(contentsOf: savedURL, encoding: .utf8)
            XCTAssertEqual(content, "¡Hola! ¿Cómo estás? ñ á é í ó ú")
        } catch {
            XCTFail("Export failed: \(error)")
        }
    }
    
    func testExportWithLongContent() async {
        let longText = String(repeating: "Este es un texto muy largo. ", count: 1000)
        let document = ParsedDocument(
            blocks: [.paragraph(text: longText)]
        )
        
        let outputURL = tempDir.appendingPathComponent("long.md")
        
        do {
            let savedURL = try await exporter.export(document, to: outputURL)
            
            XCTAssertTrue(FileManager.default.fileExists(atPath: savedURL.path))
            
            let content = try String(contentsOf: savedURL, encoding: .utf8)
            XCTAssertEqual(content.count, longText.count)
        } catch {
            XCTFail("Export failed: \(error)")
        }
    }
}
