struct Transferred<Base: AsyncSequence & Sendable>: AsyncSequence, Sendable {
    let base: Base

    struct Iterator: AsyncIteratorProtocol {
        var iterator: Base.AsyncIterator

        mutating func next(isolation actor: isolated (any Actor)?) async throws(Base.Failure) -> UnsafeTransfer<Base.Element>? {
            try await iterator.next(isolation: actor).map { UnsafeTransfer($0) }
        }
    }

    func makeAsyncIterator() -> Iterator {
        Iterator(iterator: base.makeAsyncIterator())
    }
}
