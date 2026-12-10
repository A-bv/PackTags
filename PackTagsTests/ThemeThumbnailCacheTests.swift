import Testing
import UIKit
@testable import PackTags

@MainActor
private final class HeldDecodes {

    private var held: [CheckedContinuation<UIImage?, Never>] = []

    var heldCount: Int { held.count }

    func decode(_ data: Data) async -> UIImage? {
        await withCheckedContinuation { held.append($0) }
    }

    func waitUntilHolding(_ count: Int) async {
        for _ in 0..<1_000 where held.count < count {
            await Task.yield()
        }
    }

    func finish(_ index: Int, with image: UIImage) {
        held[index].resume(returning: image)
    }
}

@MainActor
@Suite struct ThemeThumbnailCacheTests {

    private let key = URL(string: "packtags://theme/1")! as NSURL

    @Test func decodeAndStore_cachesTheDecodedImage() async {
        let image = UIImage()
        let thumbnails = ThemeThumbnailCache(decode: { _ in image })

        #expect(await thumbnails.decodeAndStore(Data([0]), for: key))
        #expect(thumbnails.cachedThumbnail(for: key) === image)
    }

    @Test func removeAll_discardsADecodeStartedBefore_andLetsTheNewOneStore() async throws {
        let decodes = HeldDecodes()
        let thumbnails = ThemeThumbnailCache(decode: { await decodes.decode($0) })
        let oldImage = UIImage()
        let newImage = UIImage()

        let oldDecode = Task { await thumbnails.decodeAndStore(Data([0]), for: key) }
        await decodes.waitUntilHolding(1)
        thumbnails.removeAll()
        let newDecode = Task { await thumbnails.decodeAndStore(Data([1]), for: key) }
        await decodes.waitUntilHolding(2)
        try #require(decodes.heldCount == 2)

        decodes.finish(1, with: newImage)
        #expect(await newDecode.value)
        decodes.finish(0, with: oldImage)
        #expect(await oldDecode.value == false)
        #expect(thumbnails.cachedThumbnail(for: key) === newImage)
    }
}
