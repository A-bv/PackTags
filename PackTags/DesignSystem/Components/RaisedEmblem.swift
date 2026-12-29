import SwiftUI
import NeumorphicSwiftUI

struct RaisedEmblem: View {
    private enum Constants {
        static let imageDiameter: CGFloat = 30
        static let inset: CGFloat = 11
    }

    let imageName: String

    var body: some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .frame(width: Constants.imageDiameter, height: Constants.imageDiameter)
            .padding(Constants.inset)
            .background { Circle().fill(LinearGradient(.mphStart, .mphEnd)).neumorphicShadow().neumorphicMetrics(.circleButton) }
    }
}

#Preview {
    RaisedEmblem(imageName: "logo")
        .padding()
        .background(Color.bgFillColor)
        .packTagsStyle()
}
