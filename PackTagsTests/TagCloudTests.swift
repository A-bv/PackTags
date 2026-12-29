import Testing
import Foundation
import CoreGraphics
@testable import PackTags

// MARK: - TagCloudLayout

@Suite struct TagCloudLayoutTests {
    private let hashtags = ["#travel", "#wanderlust", "#explore", "#adventure", "#nature",
                            "#beach", "#mountains", "#sunset", "#trip", "#vacation"]
    private let widths: [CGFloat] = [120, 150, 110, 140, 100, 90, 130, 95, 70, 115]

    private func frames(width: CGFloat = 340, height: CGFloat? = nil, sizes: [CGSize]? = nil) -> [CGRect] {
        let sizes = sizes ?? widths.map { CGSize(width: $0, height: 36) }
        return TagCloudLayout.frames(
            for: sizes, seeds: hashtags.prefix(sizes.count).map(TagSeed.init(hashtag:)), width: width, height: height,
            spacing: 12, rowSpacing: 2...28, maxRowWidthShare: 0.92, maxVerticalOffset: 6)
    }

    @Test func frames_neverOverlap() {
        let frames = frames()
        for first in frames.indices {
            for second in frames.indices where second > first {
                #expect(!frames[first].intersects(frames[second]), "\(hashtags[first]) overlaps \(hashtags[second])")
            }
        }
    }

    @Test func frames_stayInsideTheCloudWidth() {
        for frame in frames() {
            #expect(frame.minX >= 0 && frame.maxX <= 340)
        }
    }

    @Test func frames_areTheSameForTheSameHashtags() {
        #expect(frames() == frames())
    }

    @Test func frames_fitATagWiderThanTheCloud() {
        let frame = frames(width: 300, sizes: [CGSize(width: 500, height: 36)])[0]

        #expect(frame.minX == 0 && frame.width == 300)
    }

    @Test func frames_spreadOverTheHeightAvailable() {
        let lowestTag = { (frames: [CGRect]) in frames.map(\.maxY).max() ?? 0 }

        #expect(lowestTag(frames(height: 350)) > lowestTag(frames()))
        #expect(lowestTag(frames(height: 350)) <= 350)
    }

    @Test func gapFilling_staysWithinItsLimits() {
        let gap = { TagCloudLayout.gapFilling($0, around: 100, rowCount: 3, within: 2...28) }

        #expect(gap(nil) == 2)
        #expect(gap(90) == 2)
        #expect(gap(120) == 10)
        #expect(gap(900) == 28)
    }

    @Test func gapFilling_ignoresTheHeightForASingleRow() {
        #expect(TagCloudLayout.gapFilling(900, around: 40, rowCount: 1, within: 2...28) == 2)
    }

    @Test func rows_wrapBeforeTheRowFillsTheWidth() {
        let sizes = [40, 40, 40].map { CGSize(width: $0, height: 30) }

        #expect(TagCloudLayout.rows(for: sizes, maxWidth: 100, spacing: 10).map(\.indices) == [[0, 1], [2]])
    }

    @Test func seed_isPinnedPerHashtag_unlikeHashValue_soTagsKeepTheirPlaceAcrossLaunches() {
        #expect(TagSeed(hashtag: "#travel").value == 3_996_516_458_361_874_566)
    }
}

// MARK: - TagCloudDrag

@Suite struct TagCloudDragTests {
    private let area = CGRect(x: 0, y: 0, width: 100, height: 100)
    private let restingFrame = CGRect(x: 40, y: 40, width: 20, height: 20)

    @Test func tags_startWhereTheLayoutPutThem() {
        let sut = TagCloudDrag()

        #expect(sut.offset(of: "#travel") == .zero)
        #expect(sut.stackingPosition(of: "#travel") == 0)
    }

    @Test func drag_movesTheTagByTheTranslation() {
        var sut = TagCloudDrag()

        sut.drag("#travel", by: CGSize(width: 10, height: -5), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 10, height: -5))
    }

    @Test func drag_keepsTheTagInsideTheCloud() {
        var sut = TagCloudDrag()

        sut.drag("#travel", by: CGSize(width: 500, height: -500), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 40, height: -40))
    }

    @Test func drag_reachesTheWholeWellAroundAShorterCloud() {
        var sut = TagCloudDrag()
        let well = CGRect(x: -10, y: -30, width: 120, height: 160)

        sut.drag("#travel", by: CGSize(width: 500, height: 500), restingFrame: restingFrame, area: well)

        #expect(sut.offset(of: "#travel") == CGSize(width: 50, height: 70))
    }

    @Test func aSecondDrag_startsFromWhereTheTagWasDropped() {
        var sut = TagCloudDrag()
        sut.drag("#travel", by: CGSize(width: 10, height: 0), restingFrame: restingFrame, area: area)
        sut.endDrag()

        sut.drag("#travel", by: CGSize(width: 5, height: 5), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 15, height: 5))
    }

    @Test func theLastDraggedTag_goesOverTheOthers() {
        var sut = TagCloudDrag()
        sut.drag("#travel", by: .zero, restingFrame: restingFrame, area: area)
        sut.endDrag()
        sut.drag("#beach", by: .zero, restingFrame: restingFrame, area: area)
        sut.endDrag()

        #expect(sut.stackingPosition(of: "#beach") > sut.stackingPosition(of: "#travel"))
        #expect(sut.stackingPosition(of: "#travel") > sut.stackingPosition(of: "#nature"))
    }
}
