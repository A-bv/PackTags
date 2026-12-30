import ConnectedInsights
import Testing
@testable import PackTags

extension SmartGViewModelTests {
    @Test func spokenPool_readsTheHashtagsThatCopyTakes() async throws {
        let clipboard = FakeClipboard()
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: Array(repeating: "#a #b #c #d #e #f #g", count: 6))),
            hashtagRepository: SpyHashtagRepository(), clipboard: clipboard, themeRepository: makeThemeRepository())
        #expect(sut.spokenPool == nil)

        await sut.search("#travel")
        sut.copyHashtags()

        #expect(clipboard.string == "#a #b #c #d #e")
        #expect(sut.spokenPool == "Hashtags of the 6 top posts for hashtag travel. "
            + "hashtag a, hashtag b, hashtag c, hashtag d, hashtag e")
    }

    @Test func poolTitle_usesTheSingularForOnePost() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.poolTitle == "Hashtags of the top post for #travel")
    }

    @Test func poolTitle_namesTheTypedHashtagWithoutItsSign() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea", "#sun"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())
        sut.hashtagEntry = "#beach"

        await sut.submitSearch()

        #expect(sut.poolTitle == "Hashtags of the 2 top posts for #beach")
    }

    @Test func cloudHashtags_describeEachHashtagWithItsPostCount() async throws {
        let captions = ["#a #b #c", "#a #b", "#a #b", "#a", "#a", "#a"]
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: captions)),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.cloudHashtags.map(\.name) == ["#a", "#b", "#c"])
        #expect(sut.cloudHashtags.first?.accessibilityLabel == "hashtag a, 6 posts")
        #expect(sut.cloudHashtags.map(\.prominence) == [1, 0.5, 1.0 / 6])
    }

    @Test func saveSelectionInNewTheme_createsAThemeNamedAfterTheSearch() async throws {
        let themes = makeThemeRepository()
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelectionInNewTheme()

        let saved = try #require(themes.fetchAll().first)
        #expect(saved.name == "#travel")
        #expect(saved.content == "#sea #sun")
        #expect(sut.savingToTheme.themes.map(\.id) == [saved.id])
        #expect(sut.savingToTheme.confirmation == "Saved in #travel")
    }

    @Test func saveSelection_addsTheChosenHashtagsToTheTheme() async throws {
        let themes = makeThemeRepository()
        let theme = try themes.add(name: "Voyage", content: "#beach", image: nil, thumbnail: nil)
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelection(to: theme)

        #expect(themes.fetchAll().first?.content == "#beach #sea #sun")
    }

    @Test func search_preselectsAsManyTopHashtagsAsTheTopPostsUse() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.copyHashtags()

        #expect(sut.selectedHashtagNames == ["#sea", "#sun"])
        #expect(clipboard.string == "#sea #sun")
        #expect(sut.copyButtonTitle == "Copy 2 hashtags")
    }

    @Test func copyHashtags_copiesTheEditedSelectionInRankOrder() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.toggleSelection(ofHashtagNamed: "#sky")
        sut.toggleSelection(ofHashtagNamed: "#sea")
        sut.copyHashtags()

        #expect(clipboard.string == "#sun #sky")
        #expect(sut.copyButtonTitle == "Copy 2 hashtags")
    }

    @Test func copyButtonTitle_usesTheSingularForOneSelectedHashtag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sun")

        #expect(sut.copyButtonTitle == "Copy 1 hashtag")
    }

    @Test func copyButton_asksToChooseHashtags_whenNoneIsSelected() async throws {
        let clipboard = FakeClipboard()
        clipboard.string = "kept"
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.toggleSelection(ofHashtagNamed: "#sea")
        sut.toggleSelection(ofHashtagNamed: "#sun")
        sut.copyHashtags()

        #expect(!sut.canCopyHashtags)
        #expect(sut.copyButtonTitle == "Choose hashtags")
        #expect(clipboard.string == "kept")
    }

    @Test func copyButtonTitlesInEveryState_holdTheLongestTitleSoTheButtonKeepsOneWidth() async throws {
        let sut = try await makeSearchedSUT()

        #expect(sut.copyButtonTitlesInEveryState == ["Choose hashtags", "Copy 1 hashtag", "Copy 3 hashtags"])
    }

    @Test func toggleSelection_selectsThenDeselectsATag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sky")
        #expect(sut.cloudHashtags.filter(\.isSelected).map(\.name) == ["#sea", "#sun", "#sky"])

        sut.toggleSelection(ofHashtagNamed: "#sky")
        #expect(sut.cloudHashtags.filter(\.isSelected).map(\.name) == ["#sea", "#sun"])
    }

    @Test func newSearch_replacesTheEditedSelectionWithItsOwnPreselection() async throws {
        let sut = try await makeSearchedSUT()
        sut.toggleSelection(ofHashtagNamed: "#sky")

        sut.hashtagEntry = "#beach"
        await sut.submitSearch()

        #expect(sut.selectedHashtagNames == ["#sea", "#sun"])
    }

    @Test func copyHashtags_leavesTheClipboard_whenThereIsNothingToCopy() {
        let clipboard = FakeClipboard()
        clipboard.string = "kept"
        let sut = SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(),
            hashtagRepository: SpyHashtagRepository(),
            clipboard: clipboard,
            themeRepository: makeThemeRepository())

        sut.copyHashtags()

        #expect(!sut.canCopyHashtags)
        #expect(clipboard.string == "kept")
    }

    @Test func formatTip_namesTheFormatLeadingTheTopPosts() async throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(caption: "#sea #sun", mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea #sun #sky", mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea", mediaType: "IMAGE")
        ])
        let sut = SmartGViewModel(gateway: StubHashtagGateway(posts: posts), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == FormatTip(text: "Videos lead the top posts", systemImageName: "play.rectangle"))
    }

    @Test func formatTip_isMissing_whenThePostsHaveNoMediaType() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun", "#sea"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == nil)
    }

    @Test func formatTip_isMissing_whenTheSearchFindsNoPosts() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == nil)
    }
}
