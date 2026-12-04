import XCTest
import Vision
@testable import MarkdownDrop

final class OCRConfigurationTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Use an isolated UserDefaults so parallel test execution doesn't race
        // on the shared standard defaults.
        let suiteName = "OCRConfigurationTests-\(UUID().uuidString)"
        OCRConfigurationManager.shared.userDefaults = UserDefaults(suiteName: suiteName)!
    }
    
    override func tearDown() {
        OCRConfigurationManager.shared.userDefaults = .standard
        super.tearDown()
    }
    
    // MARK: - Default Configuration Tests
    
    func testDefaultConfiguration() {
        let config = OCRConfiguration.default
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertTrue(config.usesLanguageCorrection)
        XCTAssertTrue(config.recognizedLanguages.contains("en"))
        XCTAssertTrue(config.recognizedLanguages.contains("es"))
        XCTAssertEqual(config.imageProcessingPreset, .standard)
        XCTAssertNil(config.customImageProcessor)
        XCTAssertTrue(config.detectStructure)
        XCTAssertTrue(config.detectTables)
        XCTAssertTrue(config.detectHeadings)
        XCTAssertTrue(config.detectLists)
        XCTAssertTrue(config.detectCodeBlocks)
        XCTAssertTrue(config.detectQuotes)
        XCTAssertTrue(config.detectHorizontalRules)
        XCTAssertNil(config.maxImageSize)
        XCTAssertEqual(config.timeout, 60.0)
    }
    
    // MARK: - Preset Configuration Tests
    
    func testForDocumentsConfiguration() {
        let config = OCRConfiguration.forDocuments
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertEqual(config.imageProcessingPreset, .document)
    }
    
    func testForPrintedTextConfiguration() {
        let config = OCRConfiguration.forPrintedText
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertEqual(config.imageProcessingPreset, .printedText)
    }
    
    func testForHandwrittenConfiguration() {
        let config = OCRConfiguration.forHandwritten
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertEqual(config.imageProcessingPreset, .handwritten)
        XCTAssertFalse(config.detectStructure) // Handwritten disables structure detection
        XCTAssertFalse(config.detectTables)
        XCTAssertFalse(config.detectHeadings)
        XCTAssertEqual(config.timeout, 90.0)
    }
    
    func testForLowLightConfiguration() {
        let config = OCRConfiguration.forLowLight
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertEqual(config.imageProcessingPreset, .lowLight)
    }
    
    func testFastConfiguration() {
        let config = OCRConfiguration.fast
        
        XCTAssertEqual(config.recognitionLevel, .fast)
        XCTAssertFalse(config.usesLanguageCorrection)
        XCTAssertEqual(config.recognizedLanguages, ["en"])
        XCTAssertEqual(config.imageProcessingPreset, .none)
        XCTAssertFalse(config.detectStructure)
        XCTAssertEqual(config.timeout, 30.0)
        XCTAssertNotNil(config.maxImageSize)
        if let size = config.maxImageSize {
            XCTAssertEqual(size.width, 1000)
            XCTAssertEqual(size.height, 1000)
        }
    }
    
    func testHighQualityConfiguration() {
        let config = OCRConfiguration.highQuality
        
        XCTAssertEqual(config.recognitionLevel, .accurate)
        XCTAssertEqual(config.imageProcessingPreset, .highQuality)
        XCTAssertEqual(config.timeout, 120.0)
        XCTAssertTrue(config.recognizedLanguages.count > 6)
    }
    
    // MARK: - Custom Configuration Tests
    
    func testCustomConfiguration() {
        let config = OCRConfiguration(
            recognitionLevel: .fast,
            usesLanguageCorrection: false,
            recognizedLanguages: ["es"],
            imageProcessingPreset: .document,
            customImageProcessor: nil,
            detectStructure: false,
            detectTables: false,
            detectHeadings: false,
            detectLists: false,
            detectCodeBlocks: false,
            detectQuotes: false,
            detectHorizontalRules: false,
            maxImageSize: CGSize(width: 500, height: 500),
            timeout: 10.0
        )
        
        XCTAssertEqual(config.recognitionLevel, .fast)
        XCTAssertFalse(config.usesLanguageCorrection)
        XCTAssertEqual(config.recognizedLanguages, ["es"])
        XCTAssertEqual(config.imageProcessingPreset, .document)
        XCTAssertFalse(config.detectStructure)
        XCTAssertEqual(config.timeout, 10.0)
        XCTAssertNotNil(config.maxImageSize)
    }
    
    // MARK: - Preset Tests
    
    func testAllPresets() {
        let allPresets = OCRPreset.allCases
        XCTAssertEqual(allPresets.count, 7)
    }
    
    func testPresetDisplayNames() {
        XCTAssertEqual(OCRPreset.default.displayName, "Default")
        XCTAssertEqual(OCRPreset.forDocuments.displayName, "Documentos")
        XCTAssertEqual(OCRPreset.forPrintedText.displayName, "Texto Impreso")
        XCTAssertEqual(OCRPreset.forHandwritten.displayName, "Escritura a Mano")
        XCTAssertEqual(OCRPreset.forLowLight.displayName, "Poca Luz")
        XCTAssertEqual(OCRPreset.fast.displayName, "Rápido")
        XCTAssertEqual(OCRPreset.highQuality.displayName, "Alta Calidad")
    }
    
    func testPresetDescriptions() {
        XCTAssertTrue(OCRPreset.default.description.contains("equilibrada"))
        XCTAssertTrue(OCRPreset.forDocuments.description.contains("documentos"))
        XCTAssertTrue(OCRPreset.forPrintedText.description.contains("impreso"))
        XCTAssertTrue(OCRPreset.forHandwritten.description.contains("mano"))
        XCTAssertTrue(OCRPreset.forLowLight.description.contains("iluminación"))
        XCTAssertTrue(OCRPreset.fast.description.contains("rápido"))
        XCTAssertTrue(OCRPreset.highQuality.description.contains("calidad"))
    }
    
    // MARK: - From Preset Tests
    
    func testFromPresetDefault() {
        let config = OCRConfiguration.fromPreset(.default)
        XCTAssertEqual(config, .default)
    }
    
    func testFromPresetForDocuments() {
        let config = OCRConfiguration.fromPreset(.forDocuments)
        XCTAssertEqual(config, .forDocuments)
    }
    
    func testFromPresetAll() {
        for preset in OCRPreset.allCases {
            let config = OCRConfiguration.fromPreset(preset)
            XCTAssertNotNil(config)
        }
    }
    
    // MARK: - Recognition Level Tests
    
    func testRecognitionLevelFast() {
        let level = RecognitionLevel.fast
        XCTAssertEqual(level.vnRecognitionLevel, VNRequestTextRecognitionLevel.fast)
    }
    
    func testRecognitionLevelAccurate() {
        let level = RecognitionLevel.accurate
        XCTAssertEqual(level.vnRecognitionLevel, VNRequestTextRecognitionLevel.accurate)
    }
    
    // MARK: - Codable Tests
    
    func testConfigurationCodable() throws {
        let config = OCRConfiguration.default
        
        // Encode
        let encoder = JSONEncoder()
        let data = try encoder.encode(config)
        
        // Decode
        let decoder = JSONDecoder()
        let decodedConfig = try decoder.decode(OCRConfiguration.self, from: data)
        
        XCTAssertEqual(config, decodedConfig)
    }
    
    func testPresetCodable() throws {
        let preset = OCRPreset.forDocuments
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(preset)
        
        let decoder = JSONDecoder()
        let decodedPreset = try decoder.decode(OCRPreset.self, from: data)
        
        XCTAssertEqual(preset, decodedPreset)
    }
    
    // MARK: - Configuration Manager Tests
    
    func testConfigurationManagerSingleton() {
        let manager1 = OCRConfigurationManager.shared
        let manager2 = OCRConfigurationManager.shared
        
        XCTAssertTrue(manager1 === manager2)
    }
    
    func testConfigurationManagerDefault() {
        // Reset to ensure clean state
        OCRConfigurationManager.shared.resetToDefaults()
        
        let config = OCRConfigurationManager.shared.currentConfiguration
        XCTAssertEqual(config, .default)
    }
    
    func testConfigurationManagerSetPreset() {
        OCRConfigurationManager.shared.resetToDefaults()
        OCRConfigurationManager.shared.setPreset(.forHandwritten)
        
        let config = OCRConfigurationManager.shared.currentConfiguration
        XCTAssertEqual(config, .forHandwritten)
        
        // Reset
        OCRConfigurationManager.shared.resetToDefaults()
    }
    
    func testConfigurationManagerSaveCustom() {
        let customConfig = OCRConfiguration(
            recognitionLevel: .fast,
            usesLanguageCorrection: false,
            recognizedLanguages: ["es"],
            imageProcessingPreset: .document,
            timeout: 10.0
        )
        
        OCRConfigurationManager.shared.saveConfiguration(customConfig)
        
        let savedConfig = OCRConfigurationManager.shared.currentConfiguration
        XCTAssertEqual(savedConfig.recognitionLevel, .fast)
        XCTAssertFalse(savedConfig.usesLanguageCorrection)
        XCTAssertEqual(savedConfig.recognizedLanguages, ["es"])
        
        // Reset
        OCRConfigurationManager.shared.resetToDefaults()
    }
    
    // MARK: - Image Processor Type Tests
    
    func testImageProcessorTypeCreation() {
        XCTAssertTrue(OCRConfiguration.default.customImageProcessor == nil)
    }
    
    // MARK: - Equatable Tests
    
    func testConfigurationEquatable() {
        let config1 = OCRConfiguration.default
        let config2 = OCRConfiguration.default
        
        XCTAssertEqual(config1, config2)
    }
    
    func testConfigurationNotEqual() {
        let config1 = OCRConfiguration.default
        let config2 = OCRConfiguration.fast
        
        XCTAssertNotEqual(config1, config2)
    }
}
