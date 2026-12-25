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
public func chain<Base1: AsyncSequence, Base2: AsyncSequence>(
    _ s1: Base1,
    _ s2: Base2
) -> AsyncChain2Sequence<Base1, Base2> where Base1.Element == Base2.Element {
    AsyncChain2Sequence(s1, s2)
}

@available(AsyncAlgorithms 1.0, *)
@frozen
public struct AsyncChain2Sequence<Base1: AsyncSequence, Base2: AsyncSequence> where Base1.Element == Base2.Element {
    @usableFromInline
    let base1: Base1

    @usableFromInline
    let base2: Base2

    @usableFromInline
    init(_ base1: Base1, _ base2: Base2) {
        self.base1 = base1
        self.base2 = base2
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncChain2Sequence: AsyncSequence {
    public typealias Element = Base1.Element

    @available(AsyncAlgorithms 1.0, *)
    @frozen
    public struct Iterator: AsyncIteratorProtocol {
        @usableFromInline
        var iterator: Async.Sequence.Concatenation<Async.Sequence.Failing<Base1, any Swift.Error>, Async.Sequence.Failing<Base2, any Swift.Error>>.AsyncIterator

        @usableFromInline
        init(iterator: Async.Sequence.Concatenation<Async.Sequence.Failing<Base1, any Swift.Error>, Async.Sequence.Failing<Base2, any Swift.Error>>.AsyncIterator) {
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
        Iterator(iterator: Async.Sequence.Concatenation(first: Async.Sequence.Failing(base: base1) { $0 }, second: Async.Sequence.Failing(base: base2) { $0 }).makeAsyncIterator())
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncChain2Sequence: Sendable where Base1: Sendable, Base2: Sendable {}

@available(*, unavailable)
extension AsyncChain2Sequence.Iterator: Sendable {}
