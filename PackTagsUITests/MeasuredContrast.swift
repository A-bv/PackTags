import UIKit

struct MeasuredContrast {
    static let readableText = 4.5
    private static let marginAroundTheMiddle = 0.2

    let ratio: Double

    init?(of image: UIImage) {
        guard let pixels = Self.pixels(of: image), let background = Self.mostCommon(in: pixels) else { return nil }
        ratio = Set(pixels).map { Self.ratio(between: $0, and: background) }.max() ?? 1
    }

    var isReadable: Bool { ratio >= Self.readableText }

    private struct Pixel: Hashable {
        let red: UInt8
        let green: UInt8
        let blue: UInt8

        var luminance: Double {
            0.2126 * Self.linear(red) + 0.7152 * Self.linear(green) + 0.0722 * Self.linear(blue)
        }

        private static func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
    }

    private static func ratio(between first: Pixel, and second: Pixel) -> Double {
        let lightest = max(first.luminance, second.luminance)
        let darkest = min(first.luminance, second.luminance)
        return (lightest + 0.05) / (darkest + 0.05)
    }

    private static func mostCommon(in pixels: [Pixel]) -> Pixel? {
        Dictionary(grouping: pixels) { $0 }.max { $0.value.count < $1.value.count }?.key
    }

    private static func middle(of image: CGImage) -> CGImage? {
        let whole = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let margin = min(whole.width, whole.height) * marginAroundTheMiddle
        return image.cropping(to: whole.insetBy(dx: margin, dy: margin).integral)
    }

    private static func pixels(of image: UIImage) -> [Pixel]? {
        guard let image = image.cgImage.flatMap(middle(of:)) else { return nil }
        let bytesPerPixel = 4
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * bytesPerPixel)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: image.width,
                height: image.height,
                bitsPerComponent: 8,
                bytesPerRow: image.width * bytesPerPixel,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard isDrawn else { return nil }
        return stride(from: 0, to: bytes.count, by: bytesPerPixel).map {
            Pixel(red: bytes[$0], green: bytes[$0 + 1], blue: bytes[$0 + 2])
        }
    }
}
