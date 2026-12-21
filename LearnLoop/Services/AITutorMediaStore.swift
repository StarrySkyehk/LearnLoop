import Foundation
import UIKit

enum AITutorMediaStore {
    static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("AITutorImages", isDirectory: true)
    }

    /// Resizes an image so its longest side is at most `maxDimension` and compresses it to JPEG.
    static func compressToJPEG(_ image: UIImage, maxDimension: CGFloat = 1024, quality: CGFloat = 0.72) -> Data? {
        let resized = resizeIfNeeded(image, maxDimension: maxDimension)
        return resized.jpegData(compressionQuality: quality)
    }

    /// Saves JPEG data to disk and returns the generated filename.
    @discardableResult
    static func saveImage(
        _ image: UIImage,
        directory: URL = defaultDirectory,
        maxDimension: CGFloat = 1024,
        quality: CGFloat = 0.72
    ) -> String? {
        guard let data = compressToJPEG(image, maxDimension: maxDimension, quality: quality) else {
            return nil
        }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let fileName = "\(UUID().uuidString).jpg"
            let url = directory.appendingPathComponent(fileName)
            try data.write(to: url, options: .atomic)
            return fileName
        } catch {
            return nil
        }
    }

    /// Loads a saved `UIImage` from disk.
    static func loadImage(fileName: String, directory: URL = defaultDirectory) -> UIImage? {
        let url = directory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    /// Returns a `data:image/jpeg;base64,...` data URL suitable for OpenAI-compatible vision payloads.
    static func loadBase64DataURL(fileName: String, directory: URL = defaultDirectory) -> String? {
        let url = directory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return "data:image/jpeg;base64,\(data.base64EncodedString())"
    }

    static func deleteImage(fileName: String, directory: URL = defaultDirectory) {
        let url = directory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }

    private static func resizeIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension, maxSide > 0 else {
            return image
        }
        let scale = maxDimension / maxSide
        let targetSize = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            UIColor.white.setFill()
            UIRectFill(CGRect(origin: .zero, size: targetSize))
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
