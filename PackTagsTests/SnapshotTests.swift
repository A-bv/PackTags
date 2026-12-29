import XCTest
import SwiftUI
import SnapshotTesting
@testable import PackTags

@MainActor
final class ViewSnapshotTests: XCTestCase {

    private func assertLightAndDark<V: View>(
        _ view: V,
        file: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line
    ) {
        for style: UIUserInterfaceStyle in [.light, .dark] {
            assertSnapshot(
                of: render(view, style: style),
                as: .image(precision: 0.99, perceptualPrecision: 0.98),
                named: style == .dark ? "dark" : "light",
                file: file, testName: testName, line: line)
        }
    }

    private func render<V: View>(_ view: V, style: UIUserInterfaceStyle) -> UIImage {
        let host = UIHostingController(rootView: view.packTagsStyle())
        host.safeAreaRegions = []
        host.overrideUserInterfaceStyle = style
        host.view.backgroundColor = .systemBackground
        let size = host.sizeThatFits(in: CGSize(width: 600, height: 2000))
        host.view.frame = CGRect(origin: .zero, size: size)

        let window = UIWindow(frame: host.view.frame)
        window.overrideUserInterfaceStyle = style
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))

        let renderer = UIGraphicsImageRenderer(bounds: host.view.bounds)
        let picture = renderer.image { _ in
            host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
        }
        return withTheColorsOfASavedPicture(picture)
    }

    private func withTheColorsOfASavedPicture(_ picture: UIImage) -> UIImage {
        picture.pngData().flatMap { UIImage(data: $0, scale: picture.scale) } ?? picture
    }

    func testSmartGHeader() {
        assertLightAndDark(SmartGHeaderView())
    }

    func testMonoCircle() {
        assertLightAndDark(MonoCircleView(valueText: MetricFormatter.text(for: 12.1, isRate: false)))
    }

    func testThemeCards() {
        let squarePicture: CGFloat = 167
        let caption = ThemeCardView.captionHeight(compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
        assertLightAndDark(
            HStack(alignment: .top, spacing: 16) {
                ThemeCardView(name: "Travel", detail: "24 hashtags", thumbnail: nil)
                NewThemeCardView()
            }
            .frame(width: 350, height: squarePicture + caption)
            .padding()
            .background(Color.bgFillColor))
    }

    func testPackRowHidesThePictureBehindIt() {
        assertLightAndDark(
            PackRowView(
                row: PackListViewModel.PackRow(firstTag: "#travel", count: "30 hashtags"),
                topCornerRadius: 22,
                onOpen: {},
                onCopy: {})
            .frame(width: 390)
            .background(Color.blue))
    }

    func testSelectedHashtagStandsOutFromUnselectedOne() {
        assertLightAndDark(
            HStack(spacing: 24) {
                FloatingTagView(hashtag: hashtag("#travel", isSelected: true), onTap: {})
                FloatingTagView(hashtag: hashtag("#beach", isSelected: false), onTap: {})
            }
            .padding(24)
            .background(Color.bgFillColor))
    }

    func testTwelvePostsFitTheSmallestIPhone() {
        let widthInsideTheSmallestIPhone: CGFloat = 335
        let posts = (0..<12).map { BarChartPostModel(id: $0, post: "", rate: 10, rateText: "10", barHeight: 40) }
        let chart = BarChartView(posts: posts, selectedPostId: 0, colors: [], averageBarHeight: 40, onSlide: { _ in })
            .analyticsWell()

        let size = UIHostingController(rootView: chart)
            .sizeThatFits(in: CGSize(width: widthInsideTheSmallestIPhone, height: 1_000))

        XCTAssertLessThanOrEqual(size.width, widthInsideTheSmallestIPhone)
    }

    private func hashtag(_ name: String, isSelected: Bool) -> CloudHashtag {
        CloudHashtag(name: name, isSelected: isSelected, prominence: 0.5, accessibilityLabel: name)
    }

    func testThemeListHeader() {
        assertLightAndDark(
            ThemeListHeaderView(onSettings: {}, onSmartHashtags: {}, onAnalytics: {})
                .frame(width: 375)
                .background(Color.bgFillColor))
    }
}
