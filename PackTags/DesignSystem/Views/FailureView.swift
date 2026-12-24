import SwiftUI
import NeumorphicSwiftUI

struct FailureView: View {
    let message: String
    let recoveryTitle: String
    let onRecover: () async -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundColor(Color(UIColor.label))
            Button {
                Task { await onRecover() }
            } label: {
                Text(recoveryTitle)
                    .foregroundColor(.brandAccentForeground)
            }
            .buttonStyle(NeumorphicButtonStyle())
        }
        .padding()
    }
}
