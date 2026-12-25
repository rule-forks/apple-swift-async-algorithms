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

internal import Async_Sequence

@available(AsyncAlgorithms 1.0, *)
public func combineLatest<
    Base1: AsyncSequence,
    Base2: AsyncSequence
>(_ base1: Base1, _ base2: Base2) -> AsyncCombineLatest2Sequence<Base1, Base2>
where
    Base1: Sendable,
    Base1.Element: Sendable,
    Base2: Sendable,
    Base2.Element: Sendable
{
    AsyncCombineLatest2Sequence(base1, base2)
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncCombineLatest2Sequence<
    Base1: AsyncSequence,
    Base2: AsyncSequence
>: AsyncSequence, Sendable
where
    Base1: Sendable,
    Base1.Element: Sendable,
    Base2: Sendable,
    Base2.Element: Sendable
{
    public typealias Element = (Base1.Element, Base2.Element)
    public typealias AsyncIterator = Iterator

    let base1: Base1
    let base2: Base2

    init(_ base1: Base1, _ base2: Base2) {
        self.base1 = base1
        self.base2 = base2
    }

    public func makeAsyncIterator() -> AsyncIterator {
        Iterator(
            iterator: Async.Sequence.Combine(
                Async.Sequence.Source(base: base1) { $0 },
                Async.Sequence.Source(base: base2) { $0 }
            ).makeAsyncIterator()
        )
    }

    public struct Iterator: AsyncIteratorProtocol {
        var iterator: Async.Sequence.Combine<any Swift.Error, Base1, Base2>.AsyncIterator

        public mutating func next() async rethrows -> Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }
}

@available(*, unavailable)
extension AsyncCombineLatest2Sequence.Iterator: Sendable {}
