// ===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Async Algorithms open source project
//
// Copyright (c) 2022 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
// ===----------------------------------------------------------------------===//

// Changed by rule-forks from the original. The changes are in the history of this repository.

public import Async_Sequence

@available(AsyncAlgorithms 1.0, *)
extension AsyncSequence where Element: AsyncSequence {
    @available(AsyncAlgorithms 1.0, *)
    @inlinable
    public func joined() -> AsyncJoinedSequence<Self> {
        return AsyncJoinedSequence(self)
    }
}

@available(AsyncAlgorithms 1.0, *)
@frozen
public struct AsyncJoinedSequence<Base: AsyncSequence>: AsyncSequence where Base.Element: AsyncSequence {
    public typealias Element = Base.Element.Element
    public typealias AsyncIterator = Iterator

    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        @usableFromInline
        var iterator: Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Failing<Base, any Swift.Error>, Async.Sequence.Failing<Base.Element, any Swift.Error>>>.AsyncIterator

        @usableFromInline
        init(iterator: Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Failing<Base, any Swift.Error>, Async.Sequence.Failing<Base.Element, any Swift.Error>>>.AsyncIterator) {
            self.iterator = iterator
        }

        @inlinable
        public mutating func next() async rethrows -> Base.Element.Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }

    @usableFromInline
    let base: Base

    @usableFromInline
    init(_ base: Base) {
        self.base = base
    }

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Join(
                base: Async.Sequence.Map(base: Async.Sequence.Failing(base: base) { $0 }) { Async.Sequence.Failing(base: $0) { $0 } }
            ).makeAsyncIterator()
        )
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncJoinedSequence: Sendable
where Base: Sendable, Base.Element: Sendable, Base.Element.Element: Sendable {}

@available(*, unavailable)
extension AsyncJoinedSequence.Iterator: Sendable {}
