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
@inlinable
public func chain<Base1: AsyncSequence, Base2: AsyncSequence, Base3: AsyncSequence>(
    _ s1: Base1,
    _ s2: Base2,
    _ s3: Base3
) -> AsyncChain3Sequence<Base1, Base2, Base3> {
    AsyncChain3Sequence(s1, s2, s3)
}

@available(AsyncAlgorithms 1.0, *)
@frozen
public struct AsyncChain3Sequence<Base1: AsyncSequence, Base2: AsyncSequence, Base3: AsyncSequence>
where Base1.Element == Base2.Element, Base1.Element == Base3.Element {
    @usableFromInline
    let base1: Base1

    @usableFromInline
    let base2: Base2

    @usableFromInline
    let base3: Base3

    @usableFromInline
    init(_ base1: Base1, _ base2: Base2, _ base3: Base3) {
        self.base1 = base1
        self.base2 = base2
        self.base3 = base3
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncChain3Sequence: AsyncSequence {
    public typealias Element = Base1.Element

    @available(AsyncAlgorithms 1.0, *)
    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        @usableFromInline
        var iterator:
            Async.Sequence.Concatenation<
                Async.Sequence.Concatenation<Async.Sequence.Failing<Base1, any Swift.Error>, Async.Sequence.Failing<Base2, any Swift.Error>>, Async.Sequence.Failing<Base3, any Swift.Error>
            >.AsyncIterator

        @usableFromInline
        init(
            iterator: Async.Sequence.Concatenation<
                Async.Sequence.Concatenation<Async.Sequence.Failing<Base1, any Swift.Error>, Async.Sequence.Failing<Base2, any Swift.Error>>, Async.Sequence.Failing<Base3, any Swift.Error>
            >.AsyncIterator
        ) {
            self.iterator = iterator
        }

        @inlinable
        public mutating func next() async rethrows -> Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }

    @available(AsyncAlgorithms 1.0, *)
    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Concatenation(
                first: Async.Sequence.Concatenation(first: Async.Sequence.Failing(base: base1) { $0 }, second: Async.Sequence.Failing(base: base2) { $0 }),
                second: Async.Sequence.Failing(base: base3) { $0 }
            ).makeAsyncIterator()
        )
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncChain3Sequence: Sendable where Base1: Sendable, Base2: Sendable, Base3: Sendable {}

@available(*, unavailable)
extension AsyncChain3Sequence.Iterator: Sendable {}
