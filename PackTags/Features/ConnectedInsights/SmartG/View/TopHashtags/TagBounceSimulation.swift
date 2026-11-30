import CoreGraphics
import Foundation

struct TagBounceSimulation {
    struct Body: Equatable {
        var frame: CGRect
        var velocity: CGVector
    }

    static let longestStep: Double = 1.0 / 30
    static let minimumGap: CGFloat = 6
    static let kickSpeed: Double = 220
    static let frictionPerSecond: Double = 3
    static let restingSpeed: Double = 8

    private static let goldenAngleTurn = 0.381_966

    private(set) var bodies: [Body]
    let bounds: CGSize

    init(bodies: [Body], bounds: CGSize) {
        self.bodies = bodies
        self.bounds = bounds
    }

    init(restingFrames: [CGRect], bounds: CGSize) {
        self.init(bodies: restingFrames.map { Body(frame: $0, velocity: .zero) }, bounds: bounds)
    }

    var isAtRest: Bool {
        bodies.allSatisfy { $0.velocity == .zero }
    }

    static func kickVelocity(for seed: TagSeed, kickNumber: Int) -> CGVector {
        let turn = seed.fraction(channel: .kickDirection) + Double(kickNumber) * goldenAngleTurn
        let direction = turn * 2 * .pi
        return CGVector(dx: cos(direction) * kickSpeed, dy: sin(direction) * kickSpeed)
    }

    mutating func kick(bodyAt index: Int, with velocity: CGVector) {
        guard bodies.indices.contains(index) else { return }
        bodies[index].velocity = velocity
    }

    mutating func advance(by elapsedSeconds: Double) {
        let step = min(max(elapsedSeconds, 0), Self.longestStep)
        for index in bodies.indices {
            move(index, by: step)
        }
        pushApartOverlappingBodies()
        for index in bodies.indices {
            bounceOffEdges(index)
            slowDown(index, by: step)
        }
    }

    private mutating func move(_ index: Int, by step: Double) {
        bodies[index].frame.origin.x += bodies[index].velocity.dx * step
        bodies[index].frame.origin.y += bodies[index].velocity.dy * step
    }

    private mutating func slowDown(_ index: Int, by step: Double) {
        let keptShare = exp(-Self.frictionPerSecond * step)
        let velocity = CGVector(
            dx: bodies[index].velocity.dx * keptShare,
            dy: bodies[index].velocity.dy * keptShare)
        let speed = (velocity.dx * velocity.dx + velocity.dy * velocity.dy).squareRoot()
        bodies[index].velocity = speed < Self.restingSpeed ? .zero : velocity
    }

    private mutating func bounceOffEdges(_ index: Int) {
        var body = bodies[index]
        if body.frame.minX < 0 {
            body.frame.origin.x = 0
            body.velocity.dx = abs(body.velocity.dx)
        } else if body.frame.maxX > bounds.width {
            body.frame.origin.x = bounds.width - body.frame.width
            body.velocity.dx = -abs(body.velocity.dx)
        }
        if body.frame.minY < 0 {
            body.frame.origin.y = 0
            body.velocity.dy = abs(body.velocity.dy)
        } else if body.frame.maxY > bounds.height {
            body.frame.origin.y = bounds.height - body.frame.height
            body.velocity.dy = -abs(body.velocity.dy)
        }
        bodies[index] = body
    }

    private mutating func pushApartOverlappingBodies() {
        for first in bodies.indices {
            for second in bodies.indices where second > first {
                let overlap = Self.withGapAround(bodies[first].frame).intersection(bodies[second].frame)
                guard overlap.width > 0, overlap.height > 0 else { continue }
                if overlap.width < overlap.height {
                    pushApartHorizontally(first, second, by: overlap.width)
                } else {
                    pushApartVertically(first, second, by: overlap.height)
                }
            }
        }
    }

    private static func withGapAround(_ frame: CGRect) -> CGRect {
        frame.insetBy(dx: -minimumGap, dy: -minimumGap)
    }

    private mutating func pushApartHorizontally(_ first: Int, _ second: Int, by distance: CGFloat) {
        let firstMovesLeft = bodies[first].frame.midX <= bodies[second].frame.midX
        let halfDistance = distance / 2
        bodies[first].frame.origin.x += firstMovesLeft ? -halfDistance : halfDistance
        bodies[second].frame.origin.x += firstMovesLeft ? halfDistance : -halfDistance
        exchangeHorizontalVelocities(first, second)
    }

    private mutating func pushApartVertically(_ first: Int, _ second: Int, by distance: CGFloat) {
        let firstMovesUp = bodies[first].frame.midY <= bodies[second].frame.midY
        let halfDistance = distance / 2
        bodies[first].frame.origin.y += firstMovesUp ? -halfDistance : halfDistance
        bodies[second].frame.origin.y += firstMovesUp ? halfDistance : -halfDistance
        exchangeVerticalVelocities(first, second)
    }

    private mutating func exchangeHorizontalVelocities(_ first: Int, _ second: Int) {
        let firstVelocity = bodies[first].velocity.dx
        bodies[first].velocity.dx = bodies[second].velocity.dx
        bodies[second].velocity.dx = firstVelocity
    }

    private mutating func exchangeVerticalVelocities(_ first: Int, _ second: Int) {
        let firstVelocity = bodies[first].velocity.dy
        bodies[first].velocity.dy = bodies[second].velocity.dy
        bodies[second].velocity.dy = firstVelocity
    }
}
