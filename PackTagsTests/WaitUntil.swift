import Testing

@MainActor
func waitUntil(
    _ condition: () -> Bool,
    atMost longestWait: Duration = .seconds(5),
    sourceLocation: SourceLocation = #_sourceLocation
) async {
    let deadline = ContinuousClock.now + longestWait
    while !condition(), ContinuousClock.now < deadline { await Task.yield() }
    #expect(condition(), "The wait ended before the condition was met", sourceLocation: sourceLocation)
}
