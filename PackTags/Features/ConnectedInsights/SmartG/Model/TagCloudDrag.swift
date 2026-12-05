import CoreGraphics

struct TagCloudDrag: Equatable {
    private struct DragInProgress: Equatable {
        let name: String
        let offsetAtStart: CGSize
    }

    private(set) var offsets: [String: CGSize] = [:]
    private var namesFromBackToFront: [String] = []
    private var dragInProgress: DragInProgress?

    func offset(of name: String) -> CGSize {
        offsets[name] ?? .zero
    }

    func stackingPosition(of name: String) -> Double {
        namesFromBackToFront.firstIndex(of: name).map { Double($0 + 1) } ?? 0
    }

    mutating func drag(_ name: String, by translation: CGSize, restingFrame: CGRect, bounds: CGSize) {
        let offsetAtStart = startDragIfNeeded(of: name)
        let wanted = CGSize(
            width: offsetAtStart.width + translation.width,
            height: offsetAtStart.height + translation.height)
        offsets[name] = Self.offset(wanted, keeping: restingFrame, inside: bounds)
    }

    mutating func endDrag() {
        dragInProgress = nil
    }

    private mutating func startDragIfNeeded(of name: String) -> CGSize {
        if let dragInProgress, dragInProgress.name == name { return dragInProgress.offsetAtStart }
        let offsetAtStart = offset(of: name)
        dragInProgress = DragInProgress(name: name, offsetAtStart: offsetAtStart)
        namesFromBackToFront.removeAll { $0 == name }
        namesFromBackToFront.append(name)
        return offsetAtStart
    }

    private static func offset(_ offset: CGSize, keeping restingFrame: CGRect, inside bounds: CGSize) -> CGSize {
        CGSize(
            width: clamped(offset.width, from: -restingFrame.minX, to: bounds.width - restingFrame.maxX),
            height: clamped(offset.height, from: -restingFrame.minY, to: bounds.height - restingFrame.maxY))
    }

    private static func clamped(_ value: CGFloat, from lowest: CGFloat, to highest: CGFloat) -> CGFloat {
        guard lowest <= highest else { return 0 }
        return min(max(value, lowest), highest)
    }
}
