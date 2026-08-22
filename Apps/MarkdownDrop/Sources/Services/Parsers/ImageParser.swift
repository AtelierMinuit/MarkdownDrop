import Foundation
import Vision
import UniformTypeIdentifiers
import AppKit

/// Parser for image files that extracts text using OCR (Optical Character Recognition)
/// Uses Apple's Vision framework for native, on-device text recognition
final class ImageParser: DocumentParser {
    
    let supportedExtensions: [String] = ["png", "jpg", "jpeg", "heic", "heif", "tiff", "bmp", "gif"]
    
    let supportedUTTypes: [UTType] = [
        .png,
        .jpeg,
        .heic,
        .heif,
        .tiff,
        .bmp,
        .gif,
        UTType(filenameExtension: "jpg") ?? .jpeg
    ]
    
    // OCR configuration
    private let recognitionLevel: VNRequestTextRecognitionLevel
    private let usesLanguageCorrection: Bool
    private let recognizedLanguages: [String]
    private let imageProcessor: ImageProcessor
    private let imageProcessingPreset: ImageProcessingPreset
    
    /// Initialize with custom configuration
    /// - Parameters:
    ///   - recognitionLevel: Accuracy vs speed tradeoff (.fast or .accurate)
    ///   - usesLanguageCorrection: Whether to correct recognized text
    ///   - recognizedLanguages: Languages to recognize (e.g., ["en", "es", "fr"])
    ///   - imageProcessor: Custom processor to apply before OCR
    ///   - imageProcessingPreset: Predefined processing preset
    init(recognitionLevel: VNRequestTextRecognitionLevel = .accurate,
         usesLanguageCorrection: Bool = true,
         recognizedLanguages: [String] = ["en", "es", "fr", "de", "it", "pt"],
         imageProcessor: ImageProcessor? = nil,
         imageProcessingPreset: ImageProcessingPreset = .standard) {
        self.recognitionLevel = recognitionLevel
        self.usesLanguageCorrection = usesLanguageCorrection
        self.recognizedLanguages = recognizedLanguages
        
        // Use custom processor if provided, otherwise use preset
        if let imageProcessor = imageProcessor {
            self.imageProcessor = imageProcessor
            self.imageProcessingPreset = .none
        } else {
            self.imageProcessor = imageProcessingPreset.createProcessor()
            self.imageProcessingPreset = imageProcessingPreset
        }
    }
    
    /// Default initializer with standard settings
    /// Uses .standard preset for image processing
    convenience init() {
        self.init(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessor: nil,
            imageProcessingPreset: .standard
        )
    }
    
    /// Initialize with a specific preset
    /// - Parameter preset: The image processing preset to use
    convenience init(preset: ImageProcessingPreset) {
        self.init(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessor: nil,
            imageProcessingPreset: preset
        )
    }
    
    /// Initialize for document OCR (optimized for printed documents)
    convenience init(forDocuments: Bool = true) {
        self.init(
            recognitionLevel: .accurate,
            usesLanguageCorrection: true,
            recognizedLanguages: ["en", "es", "fr", "de", "it", "pt"],
            imageProcessor: nil,
            imageProcessingPreset: forDocuments ? .document : .standard
        )
    }
    
    func canParse(_ url: URL) -> Bool {
        let extensionCheck = supportedExtensions.contains(url.pathExtension.lowercased())
        
        if #available(macOS 13.0, *) {
            let type = UTType(filenameExtension: url.pathExtension) ?? UTType(importedFrom: url as CFURL)
            let utTypeCheck = supportedUTTypes.contains { $0 == type }
            return extensionCheck || utTypeCheck
        }
        
        return extensionCheck
    }
    
    func parse(_ url: URL) async throws -> ParsedDocument {
        let securityScopedURL = try url.startAccessingSecurityScopedResource()
        defer { url.stopAccessingSecurityScopedResource() }
        
        do {
            // Load the image
            guard let image = NSImage(contentsOf: securityScopedURL) else {
                throw OCRParsingError.imageLoadFailed(url)
            }
            
            // Process the image to improve OCR results
            let processedImage = try await imageProcessor.process(image: image)
            
            // Convert to CGImage (Vision works with CGImage)
            guard let cgImage = processedImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw OCRParsingError.cgImageConversionFailed(url)
            }
            
            // Perform OCR
            let (extractedText, observations) = try await performOCR(on: cgImage, url: url)
            
            // Parse observations into structured blocks
            let blocks = parseObservations(observations, imageSize: NSSize(width: cgImage.width, height: cgImage.height))
            
            // Create metadata
            let metadata = DocumentMetadata(
                fileName: url.lastPathComponent,
                fileExtension: url.pathExtension.lowercased(),
                originalURL: url,
                encoding: "UTF-8",
                characterCount: extractedText.count,
                lineCount: extractedText.components(separatedBy: .newlines).count
            )
            
            return ParsedDocument(source: extractedText, metadata: metadata, blocks: blocks)
            
        } catch let error as NSError where error.domain == NSCocoaErrorDomain {
            throw OCRParsingError.imageLoadFailed(url, error)
        } catch {
            throw OCRParsingError.ocrFailed(url, error)
        }
    }
    
    /// Perform OCR on the given image
    private func performOCR(on cgImage: CGImage, url: URL) async throws -> (String, [VNRecognizedTextObservation]) {
        // Create a text recognition request
        let request = VNRecognizeTextRequest { request, error in
            if let error = error {
                throw OCRParsingError.ocrFailed(url, error)
            }
            
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                throw OCRParsingError.noTextDetected(url)
            }
            
            // Extract all text
            let extractedText = observations.compactMap { observation in
                observation.topCandidates(1).first?.string
            }.joined(separator: "\n")
            
            return (extractedText, observations)
        }
        
        // Configure the request
        request.recognitionLevel = recognitionLevel
        request.usesLanguageCorrection = usesLanguageCorrection
        request.recognitionLanguages = recognizedLanguages
        request.automaticallyDetectsLanguage = true
        
        // Create a request handler
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        // Perform the request asynchronously
        return try await withCheckedThrowingContinuation { continuation in
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Parse OCR observations into structured blocks
    private func parseObservations(_ observations: [VNRecognizedTextObservation], imageSize: NSSize) -> [BlockType] {
        var blocks: [BlockType] = []
        
        // Group observations by vertical position to detect paragraphs
        let groupedObservations = groupObservationsByParagraph(observations)
        
        for group in groupedObservations {
            // Sort by horizontal position (left to right)
            let sortedGroup = group.sorted { 
                $0.boundingBox.minX < $1.boundingBox.minX 
            }
            
            // Extract text from each observation in the group
            let texts = sortedGroup.compactMap { observation in
                observation.topCandidates(1).first?.string
            }
            
            let combinedText = texts.joined(separator: " ")
            
            if !combinedText.isEmpty {
                // Clean the text
                let cleanedText = cleanOCRText(combinedText)
                
                // Try to detect if this is a heading (large text at top of image)
                if isLikelyHeading(group, imageSize: imageSize) {
                    let headingLevel = detectHeadingLevel(group)
                    blocks.append(.heading(level: headingLevel, text: cleanedText))
                } else if isLikelyCode(group) {
                    blocks.append(.code(text: cleanedText, language: nil))
                } else if isLikelyListItem(group, imageSize: imageSize) {
                    blocks.append(.listItem(text: cleanedText, isOrdered: false))
                } else if isLikelyTable(group, imageSize: imageSize) {
                    // Try to parse as table
                    if let tableBlocks = parseTable(from: group) {
                        blocks.append(contentsOf: tableBlocks)
                        continue
                    }
                } else if isLikelyQuote(group) {
                    blocks.append(.quote(text: cleanedText))
                } else if isLikelyHorizontalRule(group) {
                    blocks.append(.horizontalRule)
                } else {
                    blocks.append(.paragraph(text: cleanedText))
                }
            }
        }
        
        // If we couldn't create any structured blocks, fall back to simple paragraphs
        if blocks.isEmpty && !observations.isEmpty {
            let allText = observations.compactMap { 
                $0.topCandidates(1).first?.string 
            }.joined(separator: "\n")
            
            let paragraphs = allText.components(separatedBy: "\n\n")
            for paragraph in paragraphs {
                let trimmed = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    blocks.append(.paragraph(text: cleanOCRText(trimmed)))
                }
            }
        }
        
        return blocks
    }
    
    /// Group observations by vertical proximity to detect paragraphs
    private func groupObservationsByParagraph(_ observations: [VNRecognizedTextObservation]) -> [[VNRecognizedTextObservation]] {
        guard !observations.isEmpty else { return [] }
        
        // Sort by vertical position (top to bottom)
        let sortedObservations = observations.sorted { 
            $0.boundingBox.minY < $1.boundingBox.minY 
        }
        
        var groups: [[VNRecognizedTextObservation]] = []
        var currentGroup: [VNRecognizedTextObservation] = [sortedObservations[0]]
        
        let verticalThreshold: CGFloat = 0.02 // 2% of image height
        
        for i in 1..<sortedObservations.count {
            let prev = sortedObservations[i-1]
            let curr = sortedObservations[i]
            
            // Check if current observation is close vertically to the previous one
            let verticalDistance = curr.boundingBox.minY - prev.boundingBox.maxY
            
            if verticalDistance <= verticalThreshold {
                // Same paragraph
                currentGroup.append(curr)
            } else {
                // New paragraph
                groups.append(currentGroup)
                currentGroup = [curr]
            }
        }
        
        // Don't forget the last group
        if !currentGroup.isEmpty {
            groups.append(currentGroup)
        }
        
        return groups
    }
    
    /// Detect if a group of observations is likely a heading
    private func isLikelyHeading(_ group: [VNRecognizedTextObservation], imageSize: NSSize) -> Bool {
        // Headings are typically:
        // 1. At the top of the image
        // 2. Larger text
        // 3. Fewer words
        
        guard !group.isEmpty else { return false }
        
        // Check if at top of image (top 10%)
        let isAtTop = group.allSatisfy { 
            $0.boundingBox.minY < 0.1 
        }
        
        // Check average text height
        let avgHeight = group.reduce(0.0) { sum, obs in
            sum + obs.boundingBox.height
        } / Double(group.count)
        
        // Heading text is typically larger (more than 5% of image height)
        let isLargeText = avgHeight > 0.05
        
        // Headings typically have fewer words
        let wordCount = group.compactMap { 
            $0.topCandidates(1).first?.string 
        }.joined(separator: " ").components(separatedBy: .whitespaces).count
        
        let isShort = wordCount <= 5
        
        return isAtTop && isLargeText && isShort
    }
    
    /// Detect heading level based on text characteristics
    private func detectHeadingLevel(_ group: [VNRecognizedTextObservation]) -> Int {
        // Calculate average text height as percentage of image
        let avgHeight = group.reduce(0.0) { sum, obs in
            sum + obs.boundingBox.height
        } / Double(group.count)
        
        // Larger text = higher importance = lower heading level
        if avgHeight > 0.15 {
            return 1 // Very large text
        } else if avgHeight > 0.10 {
            return 2
        } else if avgHeight > 0.07 {
            return 3
        } else if avgHeight > 0.05 {
            return 4
        } else {
            return 5 // Small but still heading-like
        }
    }
    
    /// Detect if a group is likely a code block
    private func isLikelyCode(_ group: [VNRecognizedTextObservation]) -> Bool {
        // Code blocks typically:
        // 1. Have consistent indentation
        // 2. Contain special characters like {}, [], (), ;, etc.
        // 3. Have monospaced-like spacing
        
        let text = group.compactMap { 
            $0.topCandidates(1).first?.string 
        }.joined(separator: " ")
        
        // Check for code-like characters
        let codeCharacters: [Character] = ["{", "}", "[", "]", "(", ")", ";", ":", ".", ",", "<", ">", "=", "+", "-", "*", "/", "\\", "|"]
        let codeCharCount = text.filter { codeCharacters.contains($0) }.count
        let codeCharRatio = Double(codeCharCount) / Double(max(text.count, 1))
        
        // If more than 20% of characters are code-like, it's probably code
        return codeCharRatio > 0.2
    }
    
    /// Detect if a group is likely a list item
    private func isLikelyListItem(_ group: [VNRecognizedTextObservation], imageSize: NSSize) -> Bool {
        // List items typically:
        // 1. Start with a bullet or number
        // 2. Have consistent indentation
        
        guard !group.isEmpty else { return false }
        
        let firstObservation = group[0]
        let firstText = firstObservation.topCandidates(1).first?.string.lowercased() ?? ""
        
        // Check for bullet characters
        let bulletCharacters: [String] = ["•", "-", "*", "o", "○"]
        let isBullet = bulletCharacters.contains { firstText.hasPrefix($0) }
        
        // Check for numbered items
        let isNumbered = firstText.range(of: "^\\d+[.)]$", options: .regularExpression) != nil
        
        return isBullet || isNumbered
    }
    
    /// Detect if a group is likely a table
    private func isLikelyTable(_ group: [VNRecognizedTextObservation], imageSize: NSSize) -> Bool {
        // Tables typically have:
        // 1. Multiple text elements aligned vertically and horizontally
        // 2. Consistent spacing between elements
        // 3. Grid-like structure
        
        guard group.count >= 4 else { return false } // At least 4 cells for a 2x2 table
        
        // Check if observations form a grid pattern
        // This is a simplified detection
        let xPositions = group.map { $0.boundingBox.minX }
        let yPositions = group.map { $0.boundingBox.minY }
        
        // Check for at least 2 distinct X positions (columns)
        let uniqueX = Set(xPositions.map { Int($0 * 1000) })
        let uniqueY = Set(yPositions.map { Int($0 * 1000) })
        
        return uniqueX.count >= 2 && uniqueY.count >= 2
    }
    
    /// Parse a group of observations as a table
    private func parseTable(from group: [VNRecognizedTextObservation]) -> [BlockType]? {
        // Sort by Y position (rows), then by X position (columns)
        let sortedByRow = group.sorted { $0.boundingBox.minY < $1.boundingBox.minY }
        
        // Group by row (similar Y positions)
        var rows: [[VNRecognizedTextObservation]] = []
        var currentRow: [VNRecognizedTextObservation] = []
        
        let rowThreshold: CGFloat = 0.02
        
        for i in 0..<sortedByRow.count {
            if i == 0 {
                currentRow = [sortedByRow[i]]
                continue
            }
            
            let prev = sortedByRow[i-1]
            let curr = sortedByRow[i]
            
            if curr.boundingBox.minY - prev.boundingBox.maxY <= rowThreshold {
                currentRow.append(curr)
            } else {
                rows.append(currentRow)
                currentRow = [curr]
            }
        }
        
        if !currentRow.isEmpty {
            rows.append(currentRow)
        }
        
        // If we don't have at least 2 rows with at least 2 cells each, it's not a table
        guard rows.count >= 2 else { return nil }
        
        for row in rows {
            guard row.count >= 2 else { return nil }
        }
        
        // Sort each row by X position
        let sortedRows = rows.map { row in
            row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
        }
        
        // Extract text from each cell
        var tableBlocks: [BlockType] = []
        
        // Add table header separator
        tableBlocks.append(.raw(text: ""))
        
        for row in sortedRows {
            let cells = row.compactMap { $0.topCandidates(1).first?.string }
            let rowText = "| " + cells.joined(separator: " | ") + " |"
            tableBlocks.append(.raw(text: rowText))
            
            // Add separator for header
            if row == sortedRows[0] {
                let separator = "|" + String(repeating: "-", count: cells.map { $0.count }.reduce(0, +) + cells.count * 3) + "|"
                tableBlocks.append(.raw(text: separator))
            }
        }
        
        tableBlocks.append(.raw(text: ""))
        
        return tableBlocks
    }
    
    /// Detect if a group is likely a quote
    private func isLikelyQuote(_ group: [VNRecognizedTextObservation]) -> Bool {
        // Quotes typically:
        // 1. Have text with a vertical bar or ">" at the beginning
        // 2. Have consistent indentation
        
        guard !group.isEmpty else { return false }
        
        let firstText = group[0].topCandidates(1).first?.string ?? ""
        
        // Check for quote indicators
        let quoteIndicators = ["|", ">", "»", "“"]
        return quoteIndicators.contains { firstText.hasPrefix($0) }
    }
    
    /// Detect if a group is likely a horizontal rule
    private func isLikelyHorizontalRule(_ group: [VNRecognizedTextObservation]) -> Bool {
        // Horizontal rules typically:
        // 1. Have many short text elements in a row
        // 2. All elements have similar Y position
        // 3. Elements are short (1-3 characters)
        
        guard group.count >= 5 else { return false }
        
        // Check if all elements are short
        let allShort = group.allSatisfy { obs in
            let text = obs.topCandidates(1).first?.string ?? ""
            return text.count <= 3
        }
        
        // Check if all elements are on the same horizontal line
        let yPositions = group.map { $0.boundingBox.minY }
        let maxY = yPositions.max() ?? 0
        let minY = yPositions.min() ?? 0
        let yRange = maxY - minY
        
        return allShort && yRange < 0.01
    }
    
    /// Clean and normalize OCR text
    private func cleanOCRText(_ text: String) -> String {
        var result = text
        
        // Fix common OCR errors (ligatures)
        result = result.replacingOccurrences(of: "ﬁ", with: "fi")
        result = result.replacingOccurrences(of: "ﬂ", with: "fl")
        result = result.replacingOccurrences(of: "ﬀ", with: "ff")
        result = result.replacingOccurrences(of: "ﬃ", with: "ffi")
        result = result.replacingOccurrences(of: "ﬄ", with: "ffl")
        result = result.replacingOccurrences(of: "ﬅ", with: "st")
        
        // Fix common OCR misreadings
        result = result.replacingOccurrences(of: "0", with: "O")
        result = result.replacingOccurrences(of: "1", with: "l")
        result = result.replacingOccurrences(of: "|", with: "I")
        
        // Normalize whitespace
        result = result.replacingOccurrences(of: "[\\t\\r]+", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
        
        // Normalize newlines
        result = result.replacingOccurrences(of: "\\n{3,}", with: "\n\n", options: .regularExpression)
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - OCR Error Types

enum OCRParsingError: Error {
    case imageLoadFailed(URL, Error?)
    case cgImageConversionFailed(URL)
    case ocrFailed(URL, Error)
    case noTextDetected(URL)
    case unsupportedImageFormat(URL)
    
    var localizedDescription: String {
        switch self {
        case .imageLoadFailed(let url, let error):
            return "Failed to load image at \(url.path): \(error?.localizedDescription ?? "Unknown error")"
        case .cgImageConversionFailed(let url):
            return "Failed to convert image to CGImage: \(url.path)"
        case .ocrFailed(let url, let error):
            return "OCR failed for \(url.path): \(error.localizedDescription)"
        case .noTextDetected(let url):
            return "No text detected in image: \(url.path)"
        case .unsupportedImageFormat(let url):
            return "Unsupported image format: \(url.path)"
        }
    }
}

// MARK: - Image Processing Protocol

/// Protocol for image processing operations
protocol ImageProcessor {
    /// Process an image to improve OCR results
    /// - Parameter image: The input image (NSImage)
    /// - Returns: The processed image (NSImage)
    func process(image: NSImage) async throws -> NSImage
}

/// Default image processor (no processing)
struct PassthroughImageProcessor: ImageProcessor {
    func process(image: NSImage) async throws -> NSImage {
        return image
    }
}

// MARK: - Image Processing Presets

/// Predefined processing pipelines for different use cases
enum ImageProcessingPreset: CaseIterable {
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
            // For printed documents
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
