import SwiftUI
import CoreData
import ConnectedInsights

struct SmartGContainerView: View {
    private let viewModel: SmartGViewModel

    init(gateway: any ConnectedInsightsGatewayProtocol, context: NSManagedObjectContext) {
        viewModel = SmartGViewModel(
            gateway: gateway,
            hashtagRepository: CoreDataHashtagRepository(context: context))
    }

    var body: some View {
        SmartGView(viewModel: viewModel)
    }
}

#Preview {
    SmartGContainerView(
        gateway: UnavailableConnectedInsightsGateway(),
        context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext)
}
