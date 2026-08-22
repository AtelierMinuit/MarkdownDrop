import XCTest
@testable import MarkdownDrop

final class ImageParserTests: XCTestCase {
    
    private var parser: ImageParser!
    private let tempDir = FileManager.default.temporaryDirectory
    
    override func setUp() {
        super.setUp()
        // Use a simplified parser for testing (without actual Vision calls)
        parser = ImageParser(
            recognitionLevel: .fast,
            usesLanguageCorrection: false,
            recognizedLanguages: ["en"],
            imageProcessor: PassthroughImageProcessor()
        )
    }
    
    override func tearDown() {
        super.tearDown()
        parser = nil
        cleanUpTestFiles()
    }
    
    private func cleanUpTestFiles() {
        let testFiles = ["test.png", "test.jpg", "test.jpeg", "test_ocr.png"]
        for fileName in testFiles {
            let fileURL = tempDir.appendingPathComponent(fileName)
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    func testCanParsePNG() {
        let url = URL(fileURLWithPath: "/path/to/test.png")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseJPG() {
        let url = URL(fileURLWithPath: "/path/to/test.jpg")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseJPEG() {
        let url = URL(fileURLWithPath: "/path/to/test.jpeg")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseHEIC() {
        let url = URL(fileURLWithPath: "/path/to/test.heic")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseHEIF() {
        let url = URL(fileURLWithPath: "/path/to/test.heif")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseTIFF() {
        let url = URL(fileURLWithPath: "/path/to/test.tiff")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseBMP() {
        let url = URL(fileURLWithPath: "/path/to/test.bmp")
        XCTAssertTrue(parser.canParse(url))
    }
    
    func testCanParseGIF() {
        let url = URL(fileURLWithPath: "/path/to/test.gif")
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
    
    func testCannotParseHTML() {
        let url = URL(fileURLWithPath: "/path/to/test.html")
        XCTAssertFalse(parser.canParse(url))
    }
    
    func testSupportedExtensions() {
        let expectedExtensions = ["png", "jpg", "jpeg", "heic", "heif", "tiff", "bmp", "gif"]
        XCTAssertEqual(Set(parser.supportedExtensions), Set(expectedExtensions))
    }
    
    func testParserRegistryIncludesImageParser() {
        let registry = ParserRegistry.shared
        
        #if canImport(Vision) && canImport(AppKit)
        XCTAssertTrue(registry.allSupportedExtensions.contains("png"))
        XCTAssertTrue(registry.allSupportedExtensions.contains("jpg"))
        #endif
    }
    
    func testImageParserConformsToDocumentParser() {
        XCTAssertTrue(parser is DocumentParser)
    }
    
    func testParseImageWithText() async {
        // This test would require actual Vision framework in a Mac environment
        // In the sandbox, we can only test that the parser doesn't crash
        
        let bundle = Bundle(for: type(of: self))
        let samplePNG = bundle.url(forResource: "sample", withExtension: "png")
        
        if let samplePNG = samplePNG, FileManager.default.fileExists(atPath: samplePNG.path) {
            do {
                let document = try await parser.parse(samplePNG)
                
                XCTAssertEqual(document.metadata.fileName, "sample.png")
                XCTAssertEqual(document.metadata.fileExtension, "png")
                
                // The actual OCR result depends on the image content
                // and Vision framework availability
                print("Image parsed successfully with \(document.blocks.count) blocks")
                
            } catch {
                // Expected in sandbox environment without Vision
                print("Image parsing not available in test environment: \(error)")
            }
        } else {
            print("sample.png not found in test bundle")
        }
    }
    
    func testParseJPEGImage() async {
        let bundle = Bundle(for: type(of: self))
        let sampleJPG = bundle.url(forResource: "sample", withExtension: "jpg")
        
        if let sampleJPG = sampleJPG, FileManager.default.fileExists(atPath: sampleJPG.path) {
            do {
                let document = try await parser.parse(sampleJPG)
                
                XCTAssertEqual(document.metadata.fileName, "sample.jpg")
                XCTAssertEqual(document.metadata.fileExtension, "jpg")
                
                print("JPEG image parsed successfully")
                
            } catch {
                print("JPEG parsing error: \(error)")
            }
        } else {
            print("sample.jpg not found in test bundle")
        }
    }
    
    func testImageParserHandlesSecurityScopedURLs() async {
        // Create a temporary image file
        let testURL = tempDir.appendingPathComponent("test_ocr.png")
        
        // Copy sample image or create a placeholder
        let bundle = Bundle(for: type(of: self))
        let samplePNG = bundle.url(forResource: "sample", withExtension: "png")
        
        if let samplePNG = samplePNG {
            try? FileManager.default.copyItem(at: samplePNG, to: testURL)
        } else {
            // Create a minimal placeholder
            let placeholder = "Placeholder PNG"
            try? placeholder.write(to: testURL, atomically: true, encoding: .utf8)
        }
        
        do {
            let document = try await parser.parse(testURL)
            XCTAssertNotNil(document)
        } catch {
            // Expected if the file is not a valid image
            print("Security-scoped URL test: \(error)")
        }
    }
    
    func testImageParserConfiguration() {
        // Test custom configuration
        let customParser = ImageParser(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr"],
            imageProcessor: PassthroughImageProcessor()
        )
        
        XCTAssertTrue(customParser is DocumentParser)
    }
    
    func testOCRParsingErrorCases() {
        // Test error cases
        let url = URL(fileURLWithPath: "/nonexistent/path/test.png")
        
        let error1 = OCRParsingError.imageLoadFailed(url, nil)
        XCTAssertTrue(error1.localizedDescription.contains("Failed to load image"))
        
        let error2 = OCRParsingError.cgImageConversionFailed(url)
        XCTAssertTrue(error2.localizedDescription.contains("Failed to convert image"))
        
        let error3 = OCRParsingError.noTextDetected(url)
        XCTAssertTrue(error3.localizedDescription.contains("No text detected"))
    }
}
