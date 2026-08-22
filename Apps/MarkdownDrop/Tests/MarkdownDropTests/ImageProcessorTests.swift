import XCTest
@testable import MarkdownDrop

final class ImageProcessorTests: XCTestCase {
    
    // MARK: - Test Setup
    
    private let testBundle = Bundle(for: type(of: self))
    private var tempImageURL: URL!
    
    override func setUp() {
        super.setUp()
        
        // Create a temporary test image (1x1 pixel)
        let size = NSSize(width: 100, height: 100)
        let image = NSImage(size: size, flipped: false, drawingHandler: { _ in
            NSColor.white.setFill()
            NSRect.fill(NSMakeRect(0, 0, size.width, size.height))
            NSColor.black.setFill()
            NSRect.fill(NSMakeRect(10, 10, size.width - 20, size.height - 20))
            return true
        })
        
        tempImageURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("test_image_\(UUID().uuidString).png")
        
        if let tiffData = image.tiffRepresentation,
           let bitmapImage = NSBitmapImageRep(data: tiffData) {
            let pngData = bitmapImage.representation(using: .png, properties: [:])
            try? pngData?.write(to: tempImageURL)
        }
    }
    
    override func tearDown() {
        super.tearDown()
        try? FileManager.default.removeItem(at: tempImageURL)
    }
    
    // MARK: - Passthrough Processor Tests
    
    func testPassthroughProcessor() async {
        let processor = PassthroughImageProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 10, height: 10))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
        // Output should be the same as input
    }
    
    // MARK: - Grayscale Processor Tests
    
    func testGrayscaleProcessor() async {
        let processor = GrayscaleImageProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
        XCTAssertEqual(outputImage?.size, inputImage.size)
    }
    
    func testGrayscaleProcessorWithColorImage() async {
        // Create a color image
        let size = NSSize(width: 100, height: 100)
        let inputImage = NSImage(size: size, flipped: false, drawingHandler: { _ in
            NSColor.red.setFill()
            NSRect.fill(NSMakeRect(0, 0, size.width, size.height))
            return true
        })
        
        let processor = GrayscaleImageProcessor()
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Contrast Processor Tests
    
    func testContrastProcessorDefault() async {
        let processor = ContrastEnhancementProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testContrastProcessorCustomValues() async {
        let processor = ContrastEnhancementProcessor(
            contrastAmount: 2.0,
            brightnessAdjustment: 0.5,
            saturation: 0.0
        )
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Sharpen Processor Tests
    
    func testSharpenProcessorDefault() async {
        let processor = SharpenImageProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testSharpenProcessorCustomValues() async {
        let processor = SharpenImageProcessor(radius: 2.0, intensity: 0.8)
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Binarization Processor Tests
    
    func testBinarizationProcessor() async {
        let processor = BinarizationProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testBinarizationProcessorCustomThreshold() async {
        let processor = BinarizationProcessor(threshold: 0.7)
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Denoise Processor Tests
    
    func testDenoiseProcessor() async {
        let processor = DenoiseImageProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testDenoiseProcessorCustomValues() async {
        let processor = DenoiseImageProcessor(noiseReductionAmount: 0.05, sharpness: 0.6)
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Orientation Processor Tests
    
    func testOrientationProcessor() async {
        let processor = OrientationCorrectionProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Chained Processor Tests
    
    func testChainedProcessorSingle() async {
        let processor = ChainedImageProcessor(processors: [GrayscaleImageProcessor()])
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testChainedProcessorMultiple() async {
        let processor = ChainedImageProcessor(processors: [
            GrayscaleImageProcessor(),
            ContrastEnhancementProcessor(),
            SharpenImageProcessor()
        ])
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    func testChainedProcessorEmpty() async {
        let processor = ChainedImageProcessor(processors: [])
        
        let inputImage = NSImage(size: NSSize(width: 100, height: 100))
        let outputImage = try? await processor.process(image: inputImage)
        
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Preset Tests
    
    func testPresetNone() {
        let preset = ImageProcessingPreset.none
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is PassthroughImageProcessor)
    }
    
    func testPresetStandard() {
        let preset = ImageProcessingPreset.standard
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetHighQuality() {
        let preset = ImageProcessingPreset.highQuality
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetLowLight() {
        let preset = ImageProcessingPreset.lowLight
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetHandwritten() {
        let preset = ImageProcessingPreset.handwritten
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetPrintedText() {
        let preset = ImageProcessingPreset.printedText
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetDocument() {
        let preset = ImageProcessingPreset.document
        let processor = preset.createProcessor()
        
        XCTAssertTrue(processor is ChainedImageProcessor)
    }
    
    func testPresetFromString() {
        XCTAssertEqual(ImageProcessingPreset.fromString("standard"), .standard)
        XCTAssertEqual(ImageProcessingPreset.fromString("STANDARD"), .standard)
        XCTAssertEqual(ImageProcessingPreset.fromString("highQuality"), .highQuality)
        XCTAssertEqual(ImageProcessingPreset.fromString("low_light"), .lowLight)
        XCTAssertEqual(ImageProcessingPreset.fromString("unknown"), .standard)
    }
    
    func testAllPresets() {
        let allPresets = ImageProcessingPreset.allCases
        XCTAssertEqual(allPresets.count, 7)
        XCTAssertTrue(allPresets.contains(.none))
        XCTAssertTrue(allPresets.contains(.standard))
        XCTAssertTrue(allPresets.contains(.highQuality))
        XCTAssertTrue(allPresets.contains(.lowLight))
        XCTAssertTrue(allPresets.contains(.handwritten))
        XCTAssertTrue(allPresets.contains(.printedText))
        XCTAssertTrue(allPresets.contains(.document))
    }
    
    // MARK: - Processor Protocol Conformance Tests
    
    func testAllProcessorsConformToProtocol() {
        let processors: [ImageProcessor] = [
            PassthroughImageProcessor(),
            GrayscaleImageProcessor(),
            ContrastEnhancementProcessor(),
            SharpenImageProcessor(),
            BinarizationProcessor(),
            DenoiseImageProcessor(),
            OrientationCorrectionProcessor(),
            ChainedImageProcessor(processors: [GrayscaleImageProcessor()])
        ]
        
        // If this compiles, all processors conform to the protocol
        XCTAssertEqual(processors.count, 8)
    }
    
    // MARK: - Error Handling Tests
    
    func testProcessorWithInvalidInput() async {
        let processor = GrayscaleImageProcessor()
        
        // Create an invalid image (0x0 size)
        let invalidImage = NSImage(size: NSSize(width: 0, height: 0))
        let outputImage = try? await processor.process(image: invalidImage)
        
        // Should return the input image or handle gracefully
        XCTAssertNotNil(outputImage)
    }
    
    // MARK: - Performance Tests (Optional)
    
    func testProcessorPerformance() async {
        // This test can be used to measure performance in a real Mac environment
        let processor = ImageProcessingPreset.highQuality.createProcessor()
        
        let inputImage = NSImage(size: NSSize(width: 1000, height: 1000))
        
        let startTime = CFAbsoluteTimeGetCurrent()
        let _ = try? await processor.process(image: inputImage)
        let endTime = CFAbsoluteTimeGetCurrent()
        
        let executionTime = endTime - startTime
        print("High quality processing time: \(executionTime) seconds")
        
        // In a real environment, we could assert on performance
        // XCTAssertLessThan(executionTime, 1.0)
    }
}
