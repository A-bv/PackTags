import SwiftUI

/// A per-hashtag number that is the same on every launch, built with FNV-1a because
/// Swift seeds `hashValue` differently per launch. Each channel reads other bits, so the
/// values it gives vary independently.
struct TagSeed: Hashable {
    let value: UInt64

    init(value: UInt64) {
        self.value = value
    }

    init(hashtag: String) {
        value = hashtag.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { hash, byte in
            (hash ^ UInt64(byte)) &* 1_099_511_628_211
        }
    }

    /// A value in 0...1.
    func unit(_ channel: Int) -> Double {
        Double((value >> UInt64(channel * 10)) % 1_001) / 1_000
    }
}

struct TagSeedKey: LayoutValueKey {
    static let defaultValue = TagSeed(value: 0)
}

/// Scatters tags in loose rows: a row only fills part of the width, its free space is
/// shared out between its tags by their seeds, and each tag sits a little higher or
/// lower in its row. Tags never overlap, and the same hashtags land in the same places.
struct TagCloudLayout: Layout {
    struct Row: Equatable {
        var indices: [Int]
        var width: CGFloat
        var height: CGFloat
    }

    var spacing: CGFloat = 12
    var rowSpacing: CGFloat = 12
    /// The share of the width a row may fill, so every row keeps room to scatter in.
    var rowFill: CGFloat = 0.78
    var maxVerticalOffset: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = sizes(of: subviews)
        let width = proposal.width ?? sizes.reduce(0) { $0 + $1.width }
        let height = frames(sizes: sizes, seeds: seeds(of: subviews), width: width).map(\.maxY).max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = frames(sizes: sizes(of: subviews), seeds: seeds(of: subviews), width: bounds.width)
        for (index, frame) in frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(sizes: [CGSize], seeds: [TagSeed], width: CGFloat) -> [CGRect] {
        Self.frames(
            for: sizes, seeds: seeds, width: width, spacing: spacing,
            rowSpacing: rowSpacing, rowFill: rowFill, maxVerticalOffset: maxVerticalOffset)
    }

    private func sizes(of subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }

    private func seeds(of subviews: Subviews) -> [TagSeed] {
        subviews.map { $0[TagSeedKey.self] }
    }
}

extension TagCloudLayout {
    // swiftlint:disable:next function_parameter_count - each knob of the scatter is named at the call site
    static func frames(
        for sizes: [CGSize], seeds: [TagSeed], width: CGFloat, spacing: CGFloat,
        rowSpacing: CGFloat, rowFill: CGFloat, maxVerticalOffset: CGFloat
    ) -> [CGRect] {
        let fitted = sizes.map { CGSize(width: min($0.width, width), height: $0.height) }
        var frames = [CGRect](repeating: .zero, count: sizes.count)
        var bandTop: CGFloat = 0
        for row in rows(for: fitted, maxWidth: width * rowFill, spacing: spacing) {
            let bandHeight = row.height + 2 * maxVerticalOffset
            let gaps = gapWidths(in: row, seeds: seeds, width: width, spacing: spacing)
            var x = gaps[0]
            for (position, index) in row.indices.enumerated() {
                let size = fitted[index]
                let centredY = bandTop + (bandHeight - size.height) / 2
                let offset = (seeds[index].unit(1) * 2 - 1) * maxVerticalOffset
                frames[index] = CGRect(origin: CGPoint(x: x, y: centredY + offset), size: size)
                x += size.width + gaps[position + 1]
            }
            bandTop += bandHeight + rowSpacing
        }
        return frames
    }

    /// Groups sizes into rows, in order. An item wider than `maxWidth` gets its own row.
    static func rows(for sizes: [CGSize], maxWidth: CGFloat, spacing: CGFloat) -> [Row] {
        var rows: [Row] = []
        for (index, size) in sizes.enumerated() {
            if var last = rows.last, last.width + spacing + size.width <= maxWidth {
                last.indices.append(index)
                last.width += spacing + size.width
                last.height = max(last.height, size.height)
                rows[rows.count - 1] = last
            } else {
                rows.append(Row(indices: [index], width: size.width, height: size.height))
            }
        }
        return rows
    }

    /// The space before, between and after a row's tags: the spacing between tags, plus
    /// the row's free space shared out by the tags' seeds.
    private static func gapWidths(in row: Row, seeds: [TagSeed], width: CGFloat, spacing: CGFloat) -> [CGFloat] {
        let freeSpace = max(0, width - row.width)
        let lastIndex = row.indices[row.indices.count - 1]
        let weights = row.indices.map { 0.3 + seeds[$0].unit(0) } + [0.3 + seeds[lastIndex].unit(2)]
        let totalWeight = weights.reduce(0, +)
        return weights.enumerated().map { gap, weight in
            let between = gap > 0 && gap < row.indices.count ? spacing : 0
            return between + freeSpace * weight / totalWeight
        }
    }
}
