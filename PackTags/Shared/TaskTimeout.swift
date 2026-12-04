import Foundation

func withThrowingTimeout(
    seconds: Double,
    _ operation: @escaping @Sendable @MainActor () async throws -> Void
) async throws {
    try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(for: .seconds(seconds))
            throw TimedOutError()
        }
        try await group.next()
        group.cancelAll()
    }
}

struct TimedOutError: Error {}
