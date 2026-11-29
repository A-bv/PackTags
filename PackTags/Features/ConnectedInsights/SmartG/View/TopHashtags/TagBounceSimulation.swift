import CoreGraphics

struct TagBounceSimulation {
    struct Body: Equatable {
        var frame: CGRect
        var velocity: CGVector
    }

    static let slowestSpeed: Double = 10
    static let fastestSpeed: Double = 18
    static let longestStep: Double = 1.0 / 30
    static let minimumGap: CGFloat = 6

    private(set) var bodies: [Body]
    let bounds: CGSize

    init(bodies: [Body], bounds: CGSize) {
        self.bodies = bodies
        self.bounds = bounds
    }

    init(restingFrames: [CGRect], seeds: [TagSeed], bounds: CGSize) {
        let bodies = zip(restingFrames, seeds).map { frame, seed in
            Body(frame: frame, velocity: Self.velocity(for: seed))
        }
        self.init(bodies: bodies, bounds: bounds)
    }

    static func velocity(for seed: TagSeed) -> CGVector {
        let direction = seed.fraction(channel: .driftDirection) * 2 * .pi
        let speed = slowestSpeed + seed.fraction(channel: .driftSpeed) * (fastestSpeed - slowestSpeed)
        return CGVector(dx: cos(direction) * speed, dy: sin(direction) * speed)
    }

    mutating func advance(by elapsedSeconds: Double) {
        let step = min(max(elapsedSeconds, 0), Self.longestStep)
        for index in bodies.indices {
            move(index, by: step)
        }
        pushApartOverlappingBodies()
        for index in bodies.indices {
            bounceOffEdges(index)
        }
    }

    private mutating func move(_ index: Int, by step: Double) {
        bodies[index].frame.origin.x += bodies[index].velocity.dx * step
        bodies[index].frame.origin.y += bodies[index].velocity.dy * step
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
