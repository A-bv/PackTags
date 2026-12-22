import SwiftUI
import NeumorphicSwiftUI

struct MonoCircleView: View {
    private enum Constants {
        static let textColor: Color = .brandAccentForeground
        static let circlePaddingRadius: CGFloat = 100
        static let smallestTextScale: CGFloat = 0.4
    }
    
    let monoCircleValue: Double
    let isRate: Bool
    
    var body: some View {
        VStack {
            let text = MetricFormatter.text(for: monoCircleValue, isRate: isRate)
            Text(text)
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
    MonoCircleView(monoCircleValue: 12.1, isRate: false)
}
