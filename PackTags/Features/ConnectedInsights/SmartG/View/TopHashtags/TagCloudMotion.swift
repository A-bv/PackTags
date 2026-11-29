import Foundation
import CoreGraphics

final class TagCloudMotion {
    private var simulation: TagBounceSimulation?
    private var simulatedRestingFrames: [String: CGRect] = [:]
    private var simulatedBounds: CGSize = .zero
    private var simulatedNames: [String] = []
    private var lastDate: Date?

    func offsets(at date: Date, restingFrames: [String: CGRect], bounds: CGSize) -> [String: CGSize] {
        restartIfTheCloudChanged(restingFrames: restingFrames, bounds: bounds)
        guard var simulation else { return [:] }

        simulation.advance(by: lastDate.map { date.timeIntervalSince($0) } ?? 0)
        self.simulation = simulation
        lastDate = date

        return Dictionary(uniqueKeysWithValues: zip(simulatedNames, simulation.bodies).map { name, body in
            let restingOrigin = simulatedRestingFrames[name]?.origin ?? .zero
            return (name, CGSize(width: body.frame.minX - restingOrigin.x, height: body.frame.minY - restingOrigin.y))
        })
    }

    private func restartIfTheCloudChanged(restingFrames: [String: CGRect], bounds: CGSize) {
        guard restingFrames != simulatedRestingFrames || bounds != simulatedBounds else { return }
        simulatedRestingFrames = restingFrames
        simulatedBounds = bounds
        simulatedNames = restingFrames.keys.sorted()
        lastDate = nil
        guard !restingFrames.isEmpty, bounds.width > 0, bounds.height > 0 else {
            simulation = nil
            return
        }
        simulation = TagBounceSimulation(
            restingFrames: simulatedNames.compactMap { restingFrames[$0] },
            seeds: simulatedNames.map(TagSeed.init(hashtag:)),
            bounds: bounds)
    }
}
