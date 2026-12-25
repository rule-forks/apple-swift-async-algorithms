internal import Clock_Concurrency

struct Timer<Base: _Concurrency.Clock>: Clock.`Protocol` {

    let base: Base
}

extension Timer {
    typealias Instant = Base.Instant

    var now: Base.Instant { base.now }

    var minimumResolution: Base.Instant.Duration { base.minimumResolution }

    nonisolated(nonsending) func sleep(until deadline: Base.Instant, tolerance: Base.Instant.Duration?) async throws {
        try await base.sleep(until: deadline, tolerance: tolerance)
    }
}
