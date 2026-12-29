import SwiftUI

extension LinearGradient {
    static let aurora = LinearGradient(.auroraBlue, .auroraViolet)
    static let seeThroughAurora = LinearGradient(.glassBlue.opacity(0.88), .glassViolet.opacity(0.88))

    init(_ colors: Color...) {
        self.init(gradient: Gradient(colors: colors), startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
