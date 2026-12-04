import Testing
import UIKit
@testable import PackTags

@MainActor
@Suite struct ThemeImagePickerTests {

    @Test func showsLoadingBeforePresenting_andHidesOncePresented() {
        let picker = ThemeImagePicker()
        let host = UIViewController()
        host.loadViewIfNeeded()

        var loadingWhilePresenting: Bool?
        var overlayOnScreenWhilePresenting: Bool?
        picker.presentPicker = { _, _, onPresented in
            loadingWhilePresenting = picker.isLoading
            overlayOnScreenWhilePresenting = !host.view.subviews.isEmpty
            onPresented()
        }

        #expect(picker.isLoading == false)
        #expect(host.view.subviews.isEmpty)

        picker.present(from: host) { _ in }

        #expect(loadingWhilePresenting == true)
        #expect(overlayOnScreenWhilePresenting == true)
        #expect(picker.isLoading == false)
        #expect(host.view.subviews.isEmpty)
    }
}
