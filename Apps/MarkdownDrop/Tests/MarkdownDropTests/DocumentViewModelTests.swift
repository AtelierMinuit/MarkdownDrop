import XCTest
@testable import MarkdownDrop

@MainActor
final class DocumentViewModelTests: XCTestCase {
    
    private var viewModel: DocumentViewModel!
    private let tempDir = FileManager.default.temporaryDirectory
    
    override func setUp() {
        super.setUp()
        viewModel = DocumentViewModel()
    }
    
    override func tearDown() {
        super.tearDown()
        viewModel = nil
        cleanUpTestFiles()
    }
    
    private func cleanUpTestFiles() {
        let testFiles = ["test.txt", "test.html", "test.md"]
        for fileName in testFiles {
            let fileURL = tempDir.appendingPathComponent(fileName)
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    func testInitialState() {
        XCTAssertTrue(viewModel.fileItems.isEmpty)
        XCTAssertNil(viewModel.selectedFileItem)
        XCTAssertFalse(viewModel.isProcessing)
        XCTAssertNil(viewModel.errorMessage)
    }
    
    func testAddFiles() {
        let testURL = tempDir.appendingPathComponent("test.txt")
        try? "Contenido".write(to: testURL, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL])
        
        XCTAssertEqual(viewModel.fileItems.count, 1)
        XCTAssertEqual(viewModel.fileItems[0].fileName, "test.txt")
        XCTAssertEqual(viewModel.fileItems[0].state, .pending)
    }
    
    func testAddMultipleFiles() {
        let testURL1 = tempDir.appendingPathComponent("test1.txt")
        let testURL2 = tempDir.appendingPathComponent("test2.txt")
        
        try? "Contenido 1".write(to: testURL1, atomically: true, encoding: .utf8)
        try? "Contenido 2".write(to: testURL2, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL1, testURL2])
        
        XCTAssertEqual(viewModel.fileItems.count, 2)
    }
    
    func testAddDuplicateFiles() {
        let testURL = tempDir.appendingPathComponent("test_dup.txt")
        try? "Contenido".write(to: testURL, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL])
        viewModel.addFiles(from: [testURL])
        
        XCTAssertEqual(viewModel.fileItems.count, 1)
    }
    
    func testCanParseTXT() {
        let url = URL(fileURLWithPath: "/path/to/test.txt")
        XCTAssertTrue(viewModel.canParse(url: url))
    }
    
    func testCanParseHTML() {
        let url = URL(fileURLWithPath: "/path/to/test.html")
        XCTAssertTrue(viewModel.canParse(url: url))
    }
    
    func testCannotParsePDF() {
        let url = URL(fileURLWithPath: "/path/to/test.pdf")
        XCTAssertFalse(viewModel.canParse(url: url))
    }
    
    func testSupportedUTTypes() {
        XCTAssertFalse(viewModel.supportedUTTypes.isEmpty)
    }
    
    func testClearAllFiles() {
        let testURL = tempDir.appendingPathComponent("test_clear.txt")
        try? "Contenido".write(to: testURL, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL])
        XCTAssertEqual(viewModel.fileItems.count, 1)
        
        viewModel.clearAllFiles()
        
        XCTAssertTrue(viewModel.fileItems.isEmpty)
        XCTAssertNil(viewModel.selectedFileItem)
    }
    
    func testRemoveFile() {
        let testURL1 = tempDir.appendingPathComponent("test_rm1.txt")
        let testURL2 = tempDir.appendingPathComponent("test_rm2.txt")
        
        try? "Contenido 1".write(to: testURL1, atomically: true, encoding: .utf8)
        try? "Contenido 2".write(to: testURL2, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL1, testURL2])
        XCTAssertEqual(viewModel.fileItems.count, 2)
        
        let fileToRemove = viewModel.fileItems[0]
        viewModel.removeFile(fileToRemove)
        
        XCTAssertEqual(viewModel.fileItems.count, 1)
        XCTAssertNotEqual(viewModel.fileItems[0].id, fileToRemove.id)
    }
    
    func testSelectFile() {
        let testURL = tempDir.appendingPathComponent("test_sel.txt")
        try? "Contenido".write(to: testURL, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL])
        
        let fileItem = viewModel.fileItems[0]
        viewModel.selectedFileItem = fileItem
        
        XCTAssertEqual(viewModel.selectedFileItem?.id, fileItem.id)
    }
    
    func testSelectedMarkdownWithConvertedFile() async {
        let testURL = tempDir.appendingPathComponent("test_md.txt")
        let content = "# Encabezado\n\nPárrafo"
        try? content.write(to: testURL, atomically: true, encoding: .utf8)
        
        viewModel.addFiles(from: [testURL])
        
        // Wait for processing
        let expectation = XCTestExpectation(description: "Wait for file processing")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if case .converted(let document) = self.viewModel.fileItems[0].state {
                self.viewModel.selectedFileItem = self.viewModel.fileItems[0]
                expectation.fulfill()
            }
        }
        
        await fulfillment(of: [expectation], timeout: 2.0)
        
        let markdown = viewModel.selectedMarkdown
        XCTAssertNotNil(markdown)
        XCTAssertTrue(markdown!.contains("# Encabezado"))
    }
    
    func testCopyToClipboard() {
        // This test verifies the method doesn't crash
        // Actual clipboard testing is difficult in unit tests
        viewModel.copyAllToClipboard()
        viewModel.copySelectedToClipboard()
    }
    
    func testFileItemProperties() {
        let testURL = URL(fileURLWithPath: "/path/to/document.txt")
        let fileItem = FileItem(url: testURL)
        
        XCTAssertEqual(fileItem.fileName, "document.txt")
        XCTAssertEqual(fileItem.fileExtension, "txt")
        XCTAssertEqual(fileItem.state, .pending)
    }
    
    func testFileItemStateTransitions() {
        let testURL = URL(fileURLWithPath: "/path/to/document.txt")
        var fileItem = FileItem(url: testURL)
        
        // Test pending state
        XCTAssertEqual(fileItem.state, .pending)
        
        // Test processing state
        fileItem.state = .processing
        XCTAssertEqual(fileItem.state, .processing)
        
        // Test converted state
        let document = ParsedDocument()
        fileItem.state = .converted(document)
        if case .converted = fileItem.state {
            // Success
        } else {
            XCTFail("State should be converted")
        }
        
        // Test incompatible state
        fileItem.state = .incompatible
        XCTAssertEqual(fileItem.state, .incompatible)
        
        // Test error state
        fileItem.state = .error("Test error")
        if case .error(let message) = fileItem.state {
            XCTAssertEqual(message, "Test error")
        } else {
            XCTFail("State should be error")
        }
    }
}
