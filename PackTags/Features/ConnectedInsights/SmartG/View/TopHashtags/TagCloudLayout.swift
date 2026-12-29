import SwiftUI

struct TagSeed: Hashable {
    enum Channel: Int {
        case horizontalShare
        case verticalOffset
        case trailingShare
        case kickDirection
    }

    private static let bitsPerChannel = 10
    private static let fnvOffsetBasis: UInt64 = 14_695_981_039_346_656_037
    private static let fnvPrime: UInt64 = 1_099_511_628_211

    let value: UInt64

    init(value: UInt64) {
        self.value = value
    }

    init(hashtag: String) {
        value = Self.fnv1aHash(of: hashtag)
    }

    func fraction(channel: Channel) -> Double {
        Double((value >> UInt64(channel.rawValue * Self.bitsPerChannel)) % 1_001) / 1_000
    }

    private static func fnv1aHash(of text: String) -> UInt64 {
        text.utf8.reduce(fnvOffsetBasis) { hash, byte in
            (hash ^ UInt64(byte)) &* fnvPrime
        }
    }
}

struct TagSeedKey: LayoutValueKey {
    static let defaultValue = TagSeed(value: 0)
}

struct TagCloudLayout: Layout {
    struct Row: Equatable {
        var indices: [Int]
        var width: CGFloat
        var height: CGFloat
    }

    var spacing: CGFloat = 12
    var rowSpacing: ClosedRange<CGFloat> = 12...12
    var maxRowWidthShare: CGFloat = 0.92
    var maxVerticalOffset: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = sizes(of: subviews)
        let width = proposal.width ?? sizes.reduce(0) { $0 + $1.width }
        let rows = Self.rows(for: sizes, maxWidth: width * maxRowWidthShare, spacing: spacing)
        let bandsHeight = Self.bandsHeight(of: rows, maxVerticalOffset: maxVerticalOffset)
        let gap = Self.gapFilling(proposal.height, around: bandsHeight, rowCount: rows.count, within: rowSpacing)
        return CGSize(width: width, height: bandsHeight + gap * CGFloat(max(0, rows.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = restingFrames(sizes: sizes(of: subviews), seeds: seeds(of: subviews), width: bounds.width, height: bounds.height)
        for (index, frame) in frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size))
        }
    }

    func restingFrames(sizes: [CGSize], seeds: [TagSeed], width: CGFloat, height: CGFloat?) -> [CGRect] {
        Self.frames(
            for: sizes, seeds: seeds, width: width, height: height, spacing: spacing, rowSpacing: rowSpacing,
            maxRowWidthShare: maxRowWidthShare, maxVerticalOffset: maxVerticalOffset)
    }

    private func sizes(of subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }

    private func seeds(of subviews: Subviews) -> [TagSeed] {
        subviews.map { $0[TagSeedKey.self] }
    }
}

extension TagCloudLayout {
    private static let minimumFreeSpaceShare = 0.3

    // swiftlint:disable:next function_parameter_count
    static func frames(
        for sizes: [CGSize], seeds: [TagSeed], width: CGFloat, height: CGFloat? = nil, spacing: CGFloat,
        rowSpacing: ClosedRange<CGFloat>, maxRowWidthShare: CGFloat, maxVerticalOffset: CGFloat
    ) -> [CGRect] {
        let fittedSizes = sizes.map { CGSize(width: min($0.width, width), height: $0.height) }
        var frames = [CGRect](repeating: .zero, count: sizes.count)
        var bandTop: CGFloat = 0
        let rows = rows(for: fittedSizes, maxWidth: width * maxRowWidthShare, spacing: spacing)
        let bandsHeight = bandsHeight(of: rows, maxVerticalOffset: maxVerticalOffset)
        let gapBetweenRows = gapFilling(height, around: bandsHeight, rowCount: rows.count, within: rowSpacing)
        for row in rows {
            let bandHeight = row.height + 2 * maxVerticalOffset
            let gaps = gapsSharingFreeSpace(in: row, seeds: seeds, width: width, spacing: spacing)
            var x = gaps[0]
            for (position, index) in row.indices.enumerated() {
                let size = fittedSizes[index]
                let y = centredTop(of: size, bandTop: bandTop, bandHeight: bandHeight)
                    + verticalOffset(for: seeds[index], maxOffset: maxVerticalOffset)
                frames[index] = CGRect(origin: CGPoint(x: x, y: y), size: size)
                x += size.width + gaps[position + 1]
            }
            bandTop += bandHeight + gapBetweenRows
        }
        return frames
    }

    private static func bandsHeight(of rows: [Row], maxVerticalOffset: CGFloat) -> CGFloat {
        rows.reduce(0) { $0 + $1.height + 2 * maxVerticalOffset }
    }

    static func gapFilling(
        _ height: CGFloat?, around bandsHeight: CGFloat, rowCount: Int, within limits: ClosedRange<CGFloat>
    ) -> CGFloat {
        guard let height, rowCount > 1 else { return limits.lowerBound }
        let gap = (height - bandsHeight) / CGFloat(rowCount - 1)
        return min(max(gap, limits.lowerBound), limits.upperBound)
    }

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

    private static func gapsSharingFreeSpace(
        in row: Row, seeds: [TagSeed], width: CGFloat, spacing: CGFloat
    ) -> [CGFloat] {
        let freeSpace = max(0, width - row.width)
        let shares = freeSpaceShares(in: row, seeds: seeds)
        let totalShare = shares.reduce(0, +)
        return shares.enumerated().map { gap, share in
            spacingBefore(gap: gap, in: row, spacing: spacing) + freeSpace * share / totalShare
        }
    }

    private static func freeSpaceShares(in row: Row, seeds: [TagSeed]) -> [Double] {
        let lastIndex = row.indices[row.indices.count - 1]
        let leadingAndBetweenShares = row.indices.map {
            minimumFreeSpaceShare + seeds[$0].fraction(channel: .horizontalShare)
        }
        let trailingShare = minimumFreeSpaceShare + seeds[lastIndex].fraction(channel: .trailingShare)
        return leadingAndBetweenShares + [trailingShare]
    }

    private static func spacingBefore(gap: Int, in row: Row, spacing: CGFloat) -> CGFloat {
        let isBetweenTwoTags = gap > 0 && gap < row.indices.count
        return isBetweenTwoTags ? spacing : 0
    }

    private static func centredTop(of size: CGSize, bandTop: CGFloat, bandHeight: CGFloat) -> CGFloat {
        bandTop + (bandHeight - size.height) / 2
    }

    private static func verticalOffset(for seed: TagSeed, maxOffset: CGFloat) -> CGFloat {
        (seed.fraction(channel: .verticalOffset) * 2 - 1) * maxOffset
    }
}
