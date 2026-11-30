import Foundation
import CoreGraphics
import Observation

@MainActor
@Observable
final class TagCloudMotion {
    private(set) var offsets: [String: CGSize] = [:]
    private(set) var kickCount = 0

    @ObservationIgnored private var simulation: TagBounceSimulation?
    @ObservationIgnored private var names: [String] = []
    @ObservationIgnored private var restingFrames: [String: CGRect] = [:]
    @ObservationIgnored private var bounds: CGSize = .zero

    private static let frameInterval: Duration = .milliseconds(16)

    var isMoving: Bool {
        simulation.map { !$0.isAtRest } ?? false
    }

    func prepare(restingFrames: [String: CGRect], bounds: CGSize) {
        guard restingFrames != self.restingFrames || bounds != self.bounds else { return }
        self.restingFrames = restingFrames
        self.bounds = bounds
        names = restingFrames.keys.sorted()
        offsets = [:]
        guard !restingFrames.isEmpty, bounds.width > 0, bounds.height > 0 else {
            simulation = nil
            return
        }
        simulation = TagBounceSimulation(restingFrames: names.compactMap { restingFrames[$0] }, bounds: bounds)
    }

    func kick(_ name: String) {
        guard let index = names.firstIndex(of: name) else { return }
        let velocity = TagBounceSimulation.kickVelocity(for: TagSeed(hashtag: name), kickNumber: kickCount)
        simulation?.kick(bodyAt: index, with: velocity)
        kickCount += 1
    }

    func advance(by seconds: Double) {
        guard var simulation else { return }
        simulation.advance(by: seconds)
        self.simulation = simulation
        offsets = offsetsFromRest(of: simulation)
    }

    func settle() async {
        let clock = ContinuousClock()
        var previousFrame = clock.now
        while isMoving, !Task.isCancelled {
            try? await Task.sleep(for: Self.frameInterval)
            let currentFrame = clock.now
            advance(by: Self.seconds(in: currentFrame - previousFrame))
            previousFrame = currentFrame
        }
    }

    private func offsetsFromRest(of simulation: TagBounceSimulation) -> [String: CGSize] {
        Dictionary(uniqueKeysWithValues: zip(names, simulation.bodies).map { name, body in
            let restingOrigin = restingFrames[name]?.origin ?? .zero
            return (name, CGSize(width: body.frame.minX - restingOrigin.x, height: body.frame.minY - restingOrigin.y))
        })
    }

    private static func seconds(in duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }
}
