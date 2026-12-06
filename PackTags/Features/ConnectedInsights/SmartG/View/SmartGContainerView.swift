import SwiftUI
import ConnectedInsights

struct SmartGContainerView: View {
    private let viewModel: SmartGViewModel

    init(gateway: any ConnectedInsightsGatewayProtocol, hashtagRepository: any HashtagRepositoryProtocol) {
        viewModel = SmartGViewModel(gateway: gateway, hashtagRepository: hashtagRepository)
    }

    var body: some View {
        SmartGView(viewModel: viewModel)
    }
}

#Preview {
    SmartGContainerView(
        gateway: UnavailableConnectedInsightsGateway(),
        hashtagRepository: CoreDataHashtagRepository(
            context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext))
}
