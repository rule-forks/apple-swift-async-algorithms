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
    public func compacted<Unwrapped>() -> AsyncCompactedSequence<Self, Unwrapped>
    where Element == Unwrapped? {
        AsyncCompactedSequence(self)
    }
}

@available(AsyncAlgorithms 1.0, *)
@frozen
public struct AsyncCompactedSequence<Base: AsyncSequence, Element>: AsyncSequence
where Base.Element == Element? {

    @usableFromInline
    let base: Base

    @inlinable
    init(_ base: Base) {
        self.base = base
    }

    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        @usableFromInline
        var iterator: Async.Sequence.Compact<Base, Element>.AsyncIterator

        @usableFromInline
        init(iterator: Async.Sequence.Compact<Base, Element>.AsyncIterator) {
            self.iterator = iterator
        }

        @inlinable
        public mutating func next() async rethrows -> Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(iterator: Async.Sequence.Compact(base: base).makeAsyncIterator())
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncCompactedSequence: Sendable where Base: Sendable, Base.Element: Sendable {}

@available(*, unavailable)
extension AsyncCompactedSequence.Iterator: Sendable {}
