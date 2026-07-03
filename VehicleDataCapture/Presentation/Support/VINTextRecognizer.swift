import Foundation
import Vision
import UIKit

/// Extracts a VIN from an image. A protocol so the view model can depend on it without importing
/// Vision, and tests can inject a stub.
protocol VINTextRecognizer: Sendable {
    func recognizeVIN(in imageData: Data) async -> String?
}

/// Vision-backed VIN recognition using on-device text recognition.
struct VisionVINTextRecognizer: VINTextRecognizer {
    func recognizeVIN(in imageData: Data) async -> String? {
        guard let cgImage = UIImage(data: imageData)?.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let strings = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                continuation.resume(returning: Self.vinCandidate(in: strings))
            }
            request.recognitionLevel = .accurate

            // Vision's perform is blocking — keep it off the main actor.
            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    /// Pure helper: the first recognized token that looks like a VIN (17 alphanumeric characters).
    static func vinCandidate(in strings: [String]) -> String? {
        for raw in strings {
            let token = raw.uppercased().filter(\.isLetterOrNumberASCII)
            if token.count == 17 { return token }
        }
        return nil
    }
}

private extension Character {
    var isLetterOrNumberASCII: Bool { isLetter || isNumber }
}
