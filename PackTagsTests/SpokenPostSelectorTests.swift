import ConnectedInsights
import SwiftUI
import Testing
@testable import PackTags

@MainActor
@Suite struct SpokenPostSelectorTests {
    @Test func enteringTheSelector_leavesOnlyThePosts_untilOneIsConfirmed() async throws {
        try turnOnAccessibility()
        let post = (likes: 1, comments: 1, reach: 1, impressions: 1, engagement: 1)
        let profile = try makeProfile(medias: [post, post, post])
        let viewModel = AnalyticsViewModel(gateway: StubGateway(profile: profile))
        let window = try show(AnalyticsView(viewModel: viewModel))
        #expect(await reads(in: window, isTheWholePage))

        #expect(try element("Post selector", in: window).accessibilityActivate())
        #expect(await reads(in: window) { $0 == [
            "Selected post: 1 of 3, the oldest",
            "Selected post: 2 of 3",
            "Selected post: 3 of 3, the latest"
        ] })

        #expect(try element("Selected post: 2 of 3", in: window).accessibilityActivate())
        #expect(await reads(in: window, isTheWholePage))
        #expect(viewModel.selectedPostId == 1)
    }

    @Test func aFarPost_canBeChosenDirectly_andThePostsCoverTheirBars() async throws {
        try turnOnAccessibility()
        let post = (likes: 1, comments: 1, reach: 1, impressions: 1, engagement: 1)
        let profile = try makeProfile(medias: [post, post, post])
        let viewModel = AnalyticsViewModel(gateway: StubGateway(profile: profile))
        let window = try show(AnalyticsView(viewModel: viewModel))
        #expect(await reads(in: window, isTheWholePage))
        let selector = try element("Post selector", in: window)
        let chart = selector.accessibilityFrame

        #expect(selector.accessibilityActivate())
        #expect(await reads(in: window) { $0.contains("Selected post: 1 of 3, the oldest") })
        let oldest = try element("Selected post: 1 of 3, the oldest", in: window)
        let newest = try element("Selected post: 3 of 3, the latest", in: window)
        let roomBeforeTheBars = oldest.accessibilityFrame.minX - chart.minX
        let roomForTheAverageLabel = chart.maxX - newest.accessibilityFrame.maxX
        #expect(roomBeforeTheBars > 0)
        #expect(roomForTheAverageLabel > roomBeforeTheBars)

        #expect(oldest.accessibilityActivate())
        #expect(await reads(in: window, isTheWholePage))
        #expect(viewModel.selectedPostId == 2)
    }

    private func isTheWholePage(_ labels: [String]) -> Bool {
        labels.starts(with: [
            "Analytics", "packtags", "Close analytics", "Post result"
        ]) && labels.contains("Post selector")
    }

    private func turnOnAccessibility() throws {
        let library = try #require(dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW))
        let symbol = try #require(dlsym(library, "_AXSApplicationAccessibilitySetEnabled"))
        typealias SetEnabled = @convention(c) (Int32) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(1)
    }

    private func show(_ view: some View) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view.packTagsStyle())
        window.isHidden = false
        window.layoutIfNeeded()
        return window
    }

    private func element(_ label: String, in window: UIWindow) throws -> NSObject {
        try #require(elements(under: window).first { $0.accessibilityLabel == label })
    }

    private func reads(in window: UIWindow, _ isExpected: ([String]) -> Bool) async -> Bool {
        for _ in 0..<40 {
            if isExpected(elements(under: window).compactMap(\.accessibilityLabel)) { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private func elements(under object: NSObject) -> [NSObject] {
        if object.isAccessibilityElement { return [object] }
        let count = object.accessibilityElementCount()
        let children = count > 0 && count != NSNotFound
            ? (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }
            : (object as? UIView)?.subviews ?? []
        return children.flatMap(elements(under:))
    }
}
