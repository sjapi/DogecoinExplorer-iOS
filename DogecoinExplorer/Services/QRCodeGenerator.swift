//
//  QRCodeGenerator.swift
//  DogecoinExplorer
//

import CoreImage.CIFilterBuiltins
import UIKit

/// QR codes drawn with CoreImage.
enum QRCodeGenerator {
    /// A black-on-white QR code of `text`, at least `side` pixels wide; nil when there is nothing to encode.
    static func image(for text: String, side: CGFloat) -> UIImage? {
        guard !text.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage, output.extent.width > 0 else { return nil }
        // whole pixels per module: sharp edges, no blur
        let scale = max(1, (side / output.extent.width).rounded(.up))
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
