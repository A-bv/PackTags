import SwiftUI
import NeumorphicSwiftUI

struct MonoCircleView: View {
    private enum Constants {
        static let textColor: Color = .brandAccentForeground
        static let circlePaddingRadius: CGFloat = 100
        static let smallestTextScale: CGFloat = 0.4
    }
    
    let valueText: String
    
    var body: some View {
        VStack {
            Text(valueText)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(Constants.textColor)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTextScale)
        }
        .padding(Constants.circlePaddingRadius)
        .background(
            Circle()
                .fill(Color.statsFillColor).neumorphicShadow()
        )
    }
}

#Preview {
    MonoCircleView(valueText: "12.1")
}
