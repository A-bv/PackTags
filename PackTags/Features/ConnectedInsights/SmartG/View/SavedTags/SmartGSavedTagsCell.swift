import SwiftUI

struct SmartGSavedTagsCell: View {
    let title: String
    let timeLeft: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(timeLeft)
        }
    }
}

#Preview {
    SmartGSavedTagsCell(title: "#example", timeLeft: "5 days left")
        .padding()
}
