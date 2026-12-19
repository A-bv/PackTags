import SwiftUI

struct SmartGErrorStateView: View {
    private enum Strings {
        static let errorState = "Oops! Could not find hashtags.\nCheck your entry.".localized()
    }
    
    private enum Constants {
        static let imageViewSize: CGFloat = 250
        static let interPadding: CGFloat = 30
        static let illustrationShadow: CGFloat = 0.8
    }

    private static let illustrationOrSearchSymbol = UIImage(named: "SearchingIllustration")
        ?? UIImage(systemName: "magnifyingglass")
        ?? UIImage()

    var body: some View {

        VStack(spacing: Constants.interPadding) {
            Image(uiImage: Self.illustrationOrSearchSymbol)
                .resizable()
                .scaledToFit()
                .frame(
                    width: Constants.imageViewSize,
                    height: Constants.imageViewSize)
                .shadow(radius: Constants.illustrationShadow)
                .accessibilityHidden(true)
            Text(Strings.errorState)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.horizontal)
    }
}

#Preview {
    SmartGErrorStateView()
}
