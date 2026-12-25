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
extension AsyncSequence {
    @available(AsyncAlgorithms 1.0, *)
    @inlinable
    public func adjacentPairs() -> AsyncAdjacentPairsSequence<Self> {
        AsyncAdjacentPairsSequence(self)
    }
}

@available(AsyncAlgorithms 1.0, *)
@frozen
public struct AsyncAdjacentPairsSequence<Base: AsyncSequence>: AsyncSequence {
    public typealias Element = (Base.Element, Base.Element)

    @usableFromInline
    let base: Base

    @inlinable
    init(_ base: Base) {
        self.base = base
    }

    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        public typealias Element = (Base.Element, Base.Element)

        @usableFromInline
        var iterator: Async.Sequence.Pairs<Base>.AsyncIterator

        @usableFromInline
        init(iterator: Async.Sequence.Pairs<Base>.AsyncIterator) {
            self.iterator = iterator
        }

        @inlinable
        public mutating func next() async rethrows -> (Base.Element, Base.Element)? {
            try await iterator.outcome()._rethrowGet()
        }
    }

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(iterator: Async.Sequence.Pairs(base: base).makeAsyncIterator())
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncAdjacentPairsSequence: Sendable where Base: Sendable, Base.Element: Sendable {}

@available(*, unavailable)
extension AsyncAdjacentPairsSequence.Iterator: Sendable {}
