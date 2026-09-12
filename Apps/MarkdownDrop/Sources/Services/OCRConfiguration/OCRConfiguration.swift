import Foundation
import Vision

/// Configuration for OCR (Optical Character Recognition) processing
/// Allows customization of recognition parameters for different use cases
struct OCRConfiguration: Codable, Equatable {
    
    // Recognition settings
    var recognitionLevel: RecognitionLevel
    var usesLanguageCorrection: Bool
    var recognizedLanguages: [String]
    
    // Image preprocessing settings
    var imageProcessingPreset: ImageProcessingPreset
    var customImageProcessor: ImageProcessorType?
    
    // Structure detection settings
    var detectStructure: Bool
    var detectTables: Bool
    var detectHeadings: Bool
    var detectLists: Bool
    var detectCodeBlocks: Bool
    var detectQuotes: Bool
    var detectHorizontalRules: Bool
    
    // Performance settings
    var maxImageSize: CGSize?
    var timeout: TimeInterval
    
    /// Default configuration
    static var `default`: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessingPreset: .standard,
            customImageProcessor: nil,
            detectStructure: true,
            detectTables: true,
            detectHeadings: true,
            detectLists: true,
            detectCodeBlocks: true,
            detectQuotes: true,
            detectHorizontalRules: true,
            maxImageSize: nil,
            timeout: 60.0
        )
    }
    
    /// Configuration optimized for documents
    static var forDocuments: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessingPreset: .document,
            customImageProcessor: nil,
            detectStructure: true,
            detectTables: true,
            detectHeadings: true,
            detectLists: true,
            detectCodeBlocks: true,
            detectQuotes: true,
            detectHorizontalRules: true,
            maxImageSize: nil,
            timeout: 60.0
        )
    }
    
    /// Configuration optimized for printed text
    static var forPrintedText: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessingPreset: .printedText,
            customImageProcessor: nil,
            detectStructure: true,
            detectTables: true,
            detectHeadings: true,
            detectLists: true,
            detectCodeBlocks: true,
            detectQuotes: true,
            detectHorizontalRules: true,
            maxImageSize: nil,
            timeout: 60.0
        )
    }
    
    /// Configuration optimized for handwritten text
    static var forHandwritten: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessingPreset: .handwritten,
            customImageProcessor: nil,
            detectStructure: false, // Handwritten text is harder to structure
            detectTables: false,
            detectHeadings: false,
            detectLists: false,
            detectCodeBlocks: false,
            detectQuotes: false,
            detectHorizontalRules: false,
            maxImageSize: nil,
            timeout: 90.0 // More time for handwritten recognition
        )
    }
    
    /// Configuration optimized for low light conditions
    static var forLowLight: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessingPreset: .lowLight,
            customImageProcessor: nil,
            detectStructure: true,
            detectTables: true,
            detectHeadings: true,
            detectLists: true,
            detectCodeBlocks: true,
            detectQuotes: true,
            detectHorizontalRules: true,
            maxImageSize: nil,
            timeout: 60.0
        )
    }
    
    /// Configuration for fast recognition (lower accuracy)
    static var fast: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .fast,
            usesLanguageCorrection: false,
            recognizedLanguages: ["en"],
            imageProcessingPreset: .none,
            customImageProcessor: nil,
            detectStructure: false,
            detectTables: false,
            detectHeadings: false,
            detectLists: false,
            detectCodeBlocks: false,
            detectQuotes: false,
            detectHorizontalRules: false,
            maxImageSize: CGSize(width: 1000, height: 1000),
            timeout: 30.0
        )
    }
    
    /// Configuration for high quality (slower)
    static var highQuality: OCRConfiguration {
        OCRConfiguration(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt", "ru", "zh", "ja"],
            imageProcessingPreset: .highQuality,
            customImageProcessor: nil,
            detectStructure: true,
            detectTables: true,
            detectHeadings: true,
            detectLists: true,
            detectCodeBlocks: true,
            detectQuotes: true,
            detectHorizontalRules: true,
            maxImageSize: nil,
            timeout: 120.0
        )
    }
    
    // MARK: - Initializers
    
    init(recognitionLevel: RecognitionLevel = .accurate,
         usesLanguageCorrection: Bool = true,
         recognizedLanguages: [String] = ["en"],
         imageProcessingPreset: ImageProcessingPreset = .standard,
         customImageProcessor: ImageProcessorType? = nil,
         detectStructure: Bool = true,
         detectTables: Bool = true,
         detectHeadings: Bool = true,
         detectLists: Bool = true,
         detectCodeBlocks: Bool = true,
         detectQuotes: Bool = true,
         detectHorizontalRules: Bool = true,
         maxImageSize: CGSize? = nil,
         timeout: TimeInterval = 60.0) {
        
        self.recognitionLevel = recognitionLevel
        self.usesLanguageCorrection = usesLanguageCorrection
        self.recognizedLanguages = recognizedLanguages
        self.imageProcessingPreset = imageProcessingPreset
        self.customImageProcessor = customImageProcessor
        self.detectStructure = detectStructure
        self.detectTables = detectTables
        self.detectHeadings = detectHeadings
        self.detectLists = detectLists
        self.detectCodeBlocks = detectCodeBlocks
        self.detectQuotes = detectQuotes
        self.detectHorizontalRules = detectHorizontalRules
        self.maxImageSize = maxImageSize
        self.timeout = timeout
    }
    
    // MARK: - Presets
    
    static var allPresets: [OCRPreset] {
        [
            .default,
            .forDocuments,
            .forPrintedText,
            .forHandwritten,
            .forLowLight,
            .fast,
            .highQuality
        ]
    }
    
    /// Get configuration from preset
    static func fromPreset(_ preset: OCRPreset) -> OCRConfiguration {
        switch preset {
        case .default: return .default
        case .forDocuments: return .forDocuments
        case .forPrintedText: return .forPrintedText
        case .forHandwritten: return .forHandwritten
        case .forLowLight: return .forLowLight
        case .fast: return .fast
        case .highQuality: return .highQuality
        }
    }
}

// MARK: - Recognition Level

enum RecognitionLevel: String, Codable {
    case fast
    case accurate
    
    var vnRecognitionLevel: VNRequestTextRecognitionLevel {
        switch self {
        case .fast: return .fast
        case .accurate: return .accurate
        }
    }
}

// MARK: - OCR Preset

enum OCRPreset: String, CaseIterable, Codable {
    case `default` = "Default"
    case forDocuments = "Documentos"
    case forPrintedText = "Texto Impreso"
    case forHandwritten = "Escritura a Mano"
    case forLowLight = "Poca Luz"
    case fast = "Rápido"
    case highQuality = "Alta Calidad"
    
    var displayName: String {
        rawValue
    }
    
    var description: String {
        switch self {
        case .default: return "Configuración equilibrada para uso general"
        case .forDocuments: return "Optimizado para documentos escaneados o fotografiados"
        case .forPrintedText: return "Optimizado para texto impreso claro"
        case .forHandwritten: return "Optimizado para escritura a mano"
        case .forLowLight: return "Optimizado para imágenes con poca iluminación"
        case .fast: return "Reconocimiento rápido (menor precisión)"
        case .highQuality: return "Máxima calidad (más lento)"
        }
    }
}

// MARK: - Image Processor Type

enum ImageProcessorType: String, Codable {
    case none
    case grayscale
    case contrastEnhancement
    case sharpen
    case binarization
    case denoise
    case chained
    
    func createProcessor() -> ImageProcessor {
        switch self {
        case .none: return PassthroughImageProcessor()
        case .grayscale: return GrayscaleImageProcessor()
        case .contrastEnhancement: return ContrastEnhancementProcessor()
        case .sharpen: return SharpenImageProcessor()
        case .binarization: return BinarizationProcessor()
        case .denoise: return DenoiseImageProcessor()
        case .chained: return ChainedImageProcessor(processors: [])
        }
    }
}

// MARK: - OCR Configuration Manager

/// Manages OCR configuration with persistence
final class OCRConfigurationManager {
    
    static let shared = OCRConfigurationManager()
    
    private let userDefaults = UserDefaults.standard
    private let configurationKey = "OCRConfiguration"
    
    private init() {}
    
    /// Get current configuration
    var currentConfiguration: OCRConfiguration {
        get {
            if let data = userDefaults.data(forKey: configurationKey),
               let config = try? JSONDecoder().decode(OCRConfiguration.self, from: data) {
                return config
            }
            return .default
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                userDefaults.set(data, forKey: configurationKey)
            }
        }
    }
    
    /// Get current preset
    var currentPreset: OCRPreset {
        // Try to match current configuration with a preset
        // This is a simplified approach
        for preset in OCRPreset.allCases {
            let presetConfig = OCRConfiguration.fromPreset(preset)
            if currentConfiguration == presetConfig {
                return preset
            }
        }
        return .default
    }
    
    /// Set configuration from preset
    func setPreset(_ preset: OCRPreset) {
        currentConfiguration = OCRConfiguration.fromPreset(preset)
    }
    
    /// Reset to default configuration
    func resetToDefaults() {
        currentConfiguration = .default
    }
    
    /// Save custom configuration
    func saveConfiguration(_ configuration: OCRConfiguration) {
        currentConfiguration = configuration
    }
}
