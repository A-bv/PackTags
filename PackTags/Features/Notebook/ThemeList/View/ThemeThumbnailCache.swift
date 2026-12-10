import UIKit

@MainActor
final class ThemeThumbnailCache {

    typealias Decode = @Sendable (Data) async -> UIImage?

    private let decode: Decode
    private let cache = NSCache<NSURL, UIImage>()
    private var keysBeingDecoded = Set<NSURL>()
    private var generation = 0

    init(decode: @escaping Decode = { await UIImage(data: $0)?.byPreparingForDisplay() }) {
        self.decode = decode
    }

    func cachedThumbnail(for key: NSURL) -> UIImage? {
        cache.object(forKey: key)
    }

    func removeAll() {
        cache.removeAllObjects()
        keysBeingDecoded.removeAll()
        generation += 1
    }

    func decodeAndStore(_ data: Data, for key: NSURL) async -> Bool {
        guard keysBeingDecoded.insert(key).inserted else { return false }
        let generationAtStart = generation
        let image = await decode(data)
        guard generationAtStart == generation else { return false }
        keysBeingDecoded.remove(key)
        guard let image else { return false }
        cache.setObject(image, forKey: key)
        return true
    }
}
