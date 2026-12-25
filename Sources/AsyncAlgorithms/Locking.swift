internal import Lock

final class ManagedCriticalState<State>: Sendable {
    // SAFETY: Apple's tests read and write the state from synchronous code on any thread, so an actor cannot hold it, and it is no single number that an atomic could hold.
    private let state: Lock<State>

    init(_ initial: State) {
        // SAFETY: Apple's initializer does not ask for `sending`; its callers build the state in the call and keep no second reference.
        nonisolated(unsafe) let initial = initial
        state = Lock(initial)
    }
}

extension ManagedCriticalState {

    func withCriticalRegion<Result>(_ critical: (inout State) throws -> Result) rethrows -> Result {
        // SAFETY: the state is used under the lock alone, and Apple's callers take only values out of it.
        var result: Result?
        try unsafe state.unchecked { state in result = try critical(&state) }
        guard let result else { preconditionFailure("the lock ran no work") }
        return result
    }

    func withLock<Result>(_ critical: (inout State) throws -> Result) rethrows -> Result {
        try withCriticalRegion(critical)
    }
}
