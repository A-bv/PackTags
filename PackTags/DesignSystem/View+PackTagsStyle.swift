import SwiftUI
import NeumorphicSwiftUI

extension Font {
    static let sectionTitle = Font.headline.weight(.bold)
}

extension View {
    func packTagsStyle() -> some View {
        neumorphicTheme(.app)
            .fontDesign(.rounded)
    }
}
