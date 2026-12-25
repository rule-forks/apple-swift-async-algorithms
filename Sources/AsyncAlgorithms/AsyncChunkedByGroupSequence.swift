// ===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Async Algorithms open source project
//
// Copyright (c) 2021 Apple Inc. and the Swift project authors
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
    public func chunked<Collected: RangeReplaceableCollection>(
        into: Collected.Type,
        by belongInSameGroup: @escaping @Sendable (Element, Element) -> Bool
    ) -> AsyncChunkedByGroupSequence<Self, Collected> where Collected.Element == Element {
        AsyncChunkedByGroupSequence(self, grouping: belongInSameGroup)
    }

    @available(AsyncAlgorithms 1.0, *)
    @inlinable
    public func chunked(
        by belongInSameGroup: @escaping @Sendable (Element, Element) -> Bool
    ) -> AsyncChunkedByGroupSequence<Self, [Element]> {
        chunked(into: [Element].self, by: belongInSameGroup)
    }
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncChunkedByGroupSequence<Base: AsyncSequence, Collected: RangeReplaceableCollection>: AsyncSequence
where Collected.Element == Base.Element {
    public typealias Element = Collected

    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        @usableFromInline
        var iterator: Async.Sequence.Map<Async.Sequence.Chunk<Base>, Collected>.AsyncIterator

        @usableFromInline
        init(iterator: Async.Sequence.Map<Async.Sequence.Chunk<Base>, Collected>.AsyncIterator) {
            self.iterator = iterator
        }

        @inlinable
        public mutating func next() async rethrows -> Collected? {
            try await iterator.outcome()._rethrowGet()
        }
    }

    @usableFromInline
    let base: Base

    @usableFromInline
    let grouping: @Sendable (Base.Element, Base.Element) -> Bool

    @usableFromInline
    init(_ base: Base, grouping: @escaping @Sendable (Base.Element, Base.Element) -> Bool) {
        self.base = base
        self.grouping = grouping
    }

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Map(base: Async.Sequence.Chunk(base: base, belong: { [grouping] first, second throws(Base.Failure) in grouping(first, second) })) { Collected($0) }
                .makeAsyncIterator()
        )
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncChunkedByGroupSequence: Sendable where Base: Sendable, Base.Element: Sendable {}

@available(*, unavailable)
extension AsyncChunkedByGroupSequence.Iterator: Sendable {}
