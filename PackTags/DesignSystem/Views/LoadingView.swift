import SwiftUI

struct LoadingView: View {
    private enum Strings {
        static let loading = "Loading...".localized()
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var loading: Bool
    private enum Constants {
        static let loadingIndicatorFrame: CGFloat = 70
        static let indicatorColor: Color = .brandAccentForeground
    }

    var body: some View {
        ZStack {
            Color.bgFillColor
                .edgesIgnoringSafeArea(.all)

            if loading {
                indicator
                    .frame(
                        width: Constants.loadingIndicatorFrame,
                        height: Constants.loadingIndicatorFrame,
                        alignment: .center)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(Strings.loading))
            }
        }
    }

    @ViewBuilder
    private var indicator: some View {
        if reduceMotion {
            ProgressView()
                .controlSize(.large)
                .tint(Constants.indicatorColor)
        } else {
            RotatingDotsIndicatorView()
                .foregroundColor(Constants.indicatorColor)
        }
    }
}

#Preview {
    LoadingView(loading: .constant(true))
}
