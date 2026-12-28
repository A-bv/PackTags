import SwiftUI

extension LinearGradient {
    static let aurora = LinearGradient(.auroraBlue, .auroraViolet)

    init(_ colors: Color...) {
        self.init(gradient: Gradient(colors: colors), startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
