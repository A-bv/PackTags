import CoreGraphics

/// Places the tags of the floating cloud. A tag's horizontal position comes from its
/// name, so it keeps its place across redraws instead of jumping on every render.
enum TagCloudLayout {
    /// The horizontal offset from the cloud's centre, clamped so a tag wider than the
    /// cloud stays centred.
    static func xOffset(for hashtag: String, tagWidth: CGFloat, cloudWidth: CGFloat, edgePadding: CGFloat) -> CGFloat {
        let maxOffset = max(0, cloudWidth / 2 - tagWidth / 2 - edgePadding)
        return horizontalSpread(for: hashtag) * maxOffset
    }

    /// A value in -1...1 that is the same for a hashtag on every launch. Built with
    /// FNV-1a because Swift seeds `hashValue` differently per launch.
    static func horizontalSpread(for hashtag: String) -> CGFloat {
        let hash = hashtag.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { hash, byte in
            (hash ^ UInt64(byte)) &* 1_099_511_628_211
        }
        return CGFloat(hash % 2_001) / 1_000 - 1
    }
}
