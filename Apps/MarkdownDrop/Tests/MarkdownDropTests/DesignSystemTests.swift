import XCTest
@testable import MarkdownDrop

@MainActor
final class DesignSystemTests: XCTestCase {

    // MARK: - AppDesign status color / labels

    func testStatusColorPendingDoesNotCrash() {
        _ = AppDesign.statusColor(for: .pending)
    }

    func testStatusColorConvertedDoesNotCrash() {
        _ = AppDesign.statusColor(for: .converted(ParsedDocument()))
    }

    func testStatusColorErrorDoesNotCrash() {
        _ = AppDesign.statusColor(for: .error("fail"))
    }

    func testStatusLabelConverted() {
        let label = AppDesign.statusLabel(for: .converted(ParsedDocument()))
        XCTAssertEqual(label, "Convertido")
    }

    func testShortStatusLabelPending() {
        let label = AppDesign.shortStatusLabel(for: .pending)
        XCTAssertEqual(label, "En cola")
    }

    func testStatusLabelErrorIncludesMessage() {
        let label = AppDesign.statusLabel(for: .error("algo falló"))
        XCTAssertTrue(label.contains("algo falló"))
    }

    // MARK: - Settings enums

    func testExportFormatAllCases() {
        XCTAssertEqual(ExportFormat.allCases.count, 3)
    }

    func testAppThemeAllCases() {
        XCTAssertEqual(AppTheme.allCases.count, 3)
    }

    // MARK: - ViewModel new methods

    func testCopyFilePathDoesNotCrash() {
        let vm = DocumentViewModel()
        let url = URL(fileURLWithPath: "/tmp/test_design.txt")
        let item = FileItem(url: url)
        vm.copyFilePath(item)
    }

    func testDismissErrorClearsMessage() {
        let vm = DocumentViewModel()
        vm.errorMessage = "algo"
        vm.dismissError()
        XCTAssertNil(vm.errorMessage)
    }

    func testRetryFileResetsToPending() async {
        let vm = DocumentViewModel()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("retry_test_\(UUID().uuidString).txt")
        try? "contenido de prueba".write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        vm.addFiles(from: [url])
        await Task.yield()
        try? await Task.sleep(nanoseconds: 500_000_000)

        guard !vm.fileItems.isEmpty else {
            XCTFail("File not added")
            return
        }
        let item = vm.fileItems[0]
        vm.retryFile(item)
        XCTAssertEqual(vm.fileItems[0].state, .pending)
    }
}
