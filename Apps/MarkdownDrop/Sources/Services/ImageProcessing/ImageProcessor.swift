import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins
import AppKit

/// Protocol for image processing operations
/// Allows chaining multiple processors and creating custom processing pipelines
protocol ImageProcessor {
    /// Process an image to improve OCR results
    /// - Parameter image: The input image (NSImage)
    /// - Returns: The processed image (NSImage)
    func process(image: NSImage) async throws -> NSImage
}

// MARK: - Concrete Image Processors

/// No-op processor (returns the original image unchanged)
struct PassthroughImageProcessor: ImageProcessor {
    func process(image: NSImage) async throws -> NSImage {
        return image
    }
}

/// Converts image to grayscale for better OCR accuracy
struct GrayscaleImageProcessor: ImageProcessor {
    func process(image: NSImage) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        // Use Photo Effect Mono for better grayscale conversion
        guard let filter = CIFilter(name: "CIPhotoEffectMono") else {
            return image
        }
        
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        
        guard let outputImage = filter.outputImage else {
            return image
        }
        
        guard let outputCGImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }
        
        return NSImage(cgImage: outputCGImage, size: image.size)
    }
}

/// Enhances contrast for better text recognition
struct ContrastEnhancementProcessor: ImageProcessor {
    private let contrastAmount: Float
    private let brightnessAdjustment: Float
    private let saturation: Float
    
    /// Initialize with custom contrast settings
    /// - Parameters:
    ///   - contrastAmount: Contrast level (1.0 = normal, >1.0 = enhanced)
    ///   - brightnessAdjustment: Brightness adjustment (-1.0 to 1.0)
    ///   - saturation: Saturation level (0.0 = grayscale)
    init(contrastAmount: Float = 1.5, brightnessAdjustment: Float = 0.0, saturation: Float = 0.0) {
        self.contrastAmount = contrastAmount
        self.brightnessAdjustment = brightnessAdjustment
        self.saturation = saturation
    }
    
    func process(image: NSImage) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        guard let filter = CIFilter(name: "CIColorControls") else {
            return image
        }
        
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(contrastAmount, forKey: kCIInputContrastKey)
        filter.setValue(brightnessAdjustment, forKey: kCIInputBrightnessKey)
        filter.setValue(saturation, forKey: kCIInputSaturationKey)
        
        guard let outputImage = filter.outputImage else {
            return image
        }
        
        guard let outputCGImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }
        
        return NSImage(cgImage: outputCGImage, size: image.size)
    }
}

/// Applies sharpening to make text edges more distinct
struct SharpenImageProcessor: ImageProcessor {
    private let radius: Float
    private let intensity: Float
    
    /// Initialize with custom sharpening settings
    /// - Parameters:
    ///   - radius: Sharpening radius (0.0 to 10.0)
    ///   - intensity: Sharpening intensity (0.0 to 1.0)
    init(radius: Float = 1.0, intensity: Float = 0.5) {
        self.radius = radius
        self.intensity = intensity
    }
    
    func process(image: NSImage) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        guard let filter = CIFilter(name: "CIUnsharpMask") else {
            return image
        }
        
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        filter.setValue(intensity, forKey: kCIInputIntensityKey)
        
        guard let outputImage = filter.outputImage else {
            return image
        }
        
        guard let outputCGImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }
        
        return NSImage(cgImage: outputCGImage, size: image.size)
    }
}

/// Applies adaptive thresholding to create a black and white image
/// This is particularly useful for documents with clear text on light background
struct BinarizationProcessor: ImageProcessor {
    private let threshold: Float
    
    /// Initialize with custom threshold
    /// - Parameter threshold: Threshold value (0.0 to 1.0)
    init(threshold: Float = 0.5) {
        self.threshold = threshold
    }
    
    func process(image: NSImage) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        // First convert to grayscale
        guard let grayscaleFilter = CIFilter(name: "CIPhotoEffectMono") else {
            return image
        }
        grayscaleFilter.setValue(ciImage, forKey: kCIInputImageKey)
        
        guard let grayscaleImage = grayscaleFilter.outputImage else {
            return image
        }
        
        // Apply adaptive threshold using Area Maximum and Minimum
        // This creates a binarization effect
        guard let maxFilter = CIFilter(name: "CIAreaMaximum") else {
            return image
        }
        maxFilter.setValue(grayscaleImage, forKey: kCIInputImageKey)
        maxFilter.setValue(CIVector(x: 0, y: 0, z: 5, w: 5), forKey: kCIInputExtentKey)
        
        guard let maxOutput = maxFilter.outputImage else {
            return image
        }
        
        guard let minFilter = CIFilter(name: "CIAreaMinimum") else {
            return image
        }
        minFilter.setValue(grayscaleImage, forKey: kCIInputImageKey)
        minFilter.setValue(CIVector(x: 0, y: 0, z: 5, w: 5), forKey: kCIInputExtentKey)
        
        guard let minOutput = minFilter.outputImage else {
            return image
        }
        
        // Combine to create threshold effect
        guard let blendFilter = CIFilter(name: "CIBlendWithMask") else {
            return image
        }
        blendFilter.setValue(maxOutput, forKey: kCIInputImageKey)
        blendFilter.setValue(minOutput, forKey: kCIInputMaskImageKey)
        
        guard let blendedImage = blendFilter.outputImage else {
            return image
        }
        
        guard let outputCGImage = context.createCGImage(blendedImage, from: blendedImage.extent) else {
            return image
        }
        
        return NSImage(cgImage: outputCGImage, size: image.size)
    }
}

/// Applies noise reduction to clean up the image
struct DenoiseImageProcessor: ImageProcessor {
    private let noiseReductionAmount: Float
    private let sharpness: Float
    
    /// Initialize with custom denoise settings
    /// - Parameters:
    ///   - noiseReductionAmount: Amount of noise to reduce (0.0 to 1.0)
    ///   - sharpness: Sharpness to preserve (0.0 to 1.0)
    init(noiseReductionAmount: Float = 0.02, sharpness: Float = 0.4) {
        self.noiseReductionAmount = noiseReductionAmount
        self.sharpness = sharpness
    }
    
    func process(image: NSImage) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        guard let filter = CIFilter(name: "CINoiseReduction") else {
            return image
        }
        
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(noiseReductionAmount, forKey: kCIInputNoiseLevelKey)
        filter.setValue(sharpness, forKey: kCIInputSharpnessKey)
        
        guard let outputImage = filter.outputImage else {
            return image
        }
        
        guard let outputCGImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }
        
        return NSImage(cgImage: outputCGImage, size: image.size)
    }
}

/// Rotates the image to the correct orientation based on EXIF data
struct OrientationCorrectionProcessor: ImageProcessor {
    func process(image: NSImage) async throws -> NSImage {
        // NSImage typically handles orientation automatically
        // But we can force correction if needed
        
        // For now, just return the image as-is
        // In a production environment, we would:
        // 1. Check EXIF orientation
        // 2. Apply appropriate rotation
        // 3. Return corrected image
        
        return image
    }
}

// MARK: - Chained Image Processor

/// Combines multiple image processors into a processing pipeline
struct ChainedImageProcessor: ImageProcessor {
    private let processors: [ImageProcessor]
    
    /// Initialize with an array of processors
    /// - Parameter processors: Array of processors to apply in sequence
    init(processors: [ImageProcessor]) {
        self.processors = processors
    }
    
    func process(image: NSImage) async throws -> NSImage {
        var result = image
        
        for processor in processors {
            result = try await processor.process(image: result)
        }
        
        return result
    }
}

// MARK: - Image Processing Presets

/// Predefined processing pipelines for different use cases
enum ImageProcessingPreset: CaseIterable, Codable {
    case none
    case standard
    case highQuality
    case lowLight
    case handwritten
    case printedText
    case document
    
    /// Create the appropriate processor for this preset
    func createProcessor() -> ImageProcessor {
        switch self {
        case .none:
            return PassthroughImageProcessor()
            
        case .standard:
            // Good balance of speed and quality for general use
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                DenoiseImageProcessor(noiseReductionAmount: 0.01, sharpness: 0.4),
                ContrastEnhancementProcessor(contrastAmount: 1.3, brightnessAdjustment: 0.0, saturation: 0.0)
            ])
            
        case .highQuality:
            // Best quality, slower processing for high-resolution images
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                DenoiseImageProcessor(noiseReductionAmount: 0.02, sharpness: 0.3),
                GrayscaleImageProcessor(),
                ContrastEnhancementProcessor(contrastAmount: 1.5, brightnessAdjustment: 0.0, saturation: 0.0),
                SharpenImageProcessor(radius: 1.5, intensity: 0.7)
            ])
            
        case .lowLight:
            // For images with poor lighting conditions
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                DenoiseImageProcessor(noiseReductionAmount: 0.03, sharpness: 0.3),
                ContrastEnhancementProcessor(contrastAmount: 1.8, brightnessAdjustment: 0.1, saturation: 0.0),
                SharpenImageProcessor(radius: 2.0, intensity: 0.8)
            ])
            
        case .handwritten:
            // For handwritten text recognition
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                DenoiseImageProcessor(noiseReductionAmount: 0.01, sharpness: 0.5),
                ContrastEnhancementProcessor(contrastAmount: 1.4, brightnessAdjustment: 0.0, saturation: 0.0),
                SharpenImageProcessor(radius: 1.0, intensity: 0.6)
            ])
            
        case .printedText:
            // For printed documents (best for OCR)
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                GrayscaleImageProcessor(),
                DenoiseImageProcessor(noiseReductionAmount: 0.01, sharpness: 0.5),
                ContrastEnhancementProcessor(contrastAmount: 2.0, brightnessAdjustment: 0.0, saturation: 0.0),
                SharpenImageProcessor(radius: 1.0, intensity: 0.5)
            ])
            
        case .document:
            // Optimized for document images (scans, photos of documents)
            return ChainedImageProcessor(processors: [
                OrientationCorrectionProcessor(),
                GrayscaleImageProcessor(),
                BinarizationProcessor(threshold: 0.5),
                SharpenImageProcessor(radius: 0.5, intensity: 0.3)
            ])
        }
    }
    
    /// Get all available presets
    static var allCases: [ImageProcessingPreset] {
        return [.none, .standard, .highQuality, .lowLight, .handwritten, .printedText, .document]
    }
    
    /// Get preset by name
    static func fromString(_ name: String) -> ImageProcessingPreset {
        switch name.lowercased() {
        case "none": return .none
        case "standard": return .standard
        case "highquality", "high_quality": return .highQuality
        case "lowlight", "low_light": return .lowLight
        case "handwritten": return .handwritten
        case "printedtext", "printed_text": return .printedText
        case "document": return .document
        default: return .standard
        }
    }
}
