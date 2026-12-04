import SwiftUI

nonisolated(unsafe) private let imageMemoryCache = NSCache<NSURL, UIImage>()

struct CachedAsyncImage<Placeholder: View>: View {
    let url: URL
    @ViewBuilder var placeholder: () -> Placeholder

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable()
            } else {
                placeholder()
            }
        }
        .task(id: url) { await load() }
    }

    private func load() async {
        if let cached = imageMemoryCache.object(forKey: url as NSURL) {
            image = cached
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let decoded = UIImage(data: data) else { return }
            imageMemoryCache.setObject(decoded, forKey: url as NSURL)
            image = decoded
        } catch {
            AppLogger.ui.error("Image load failed: \(error.localizedDescription, privacy: .private)")
        }
    }
}
