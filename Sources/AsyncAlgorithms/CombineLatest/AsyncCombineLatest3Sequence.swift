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
    Base2: AsyncSequence,
    Base3: AsyncSequence
>(_ base1: Base1, _ base2: Base2, _ base3: Base3) -> AsyncCombineLatest3Sequence<Base1, Base2, Base3>
where
    Base1: Sendable,
    Base1.Element: Sendable,
    Base2: Sendable,
    Base2.Element: Sendable,
    Base3: Sendable,
    Base3.Element: Sendable
{
    AsyncCombineLatest3Sequence(base1, base2, base3)
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncCombineLatest3Sequence<
    Base1: AsyncSequence,
    Base2: AsyncSequence,
    Base3: AsyncSequence
>: AsyncSequence, Sendable
where
    Base1: Sendable,
    Base1.Element: Sendable,
    Base2: Sendable,
    Base2.Element: Sendable,
    Base3: Sendable,
    Base3.Element: Sendable
{
    public typealias Element = (Base1.Element, Base2.Element, Base3.Element)
    public typealias AsyncIterator = Iterator

    let base1: Base1
    let base2: Base2
    let base3: Base3

    init(_ base1: Base1, _ base2: Base2, _ base3: Base3) {
        self.base1 = base1
        self.base2 = base2
        self.base3 = base3
    }

    public func makeAsyncIterator() -> AsyncIterator {
        Iterator(
            iterator: Async.Sequence.Combine(
                Async.Sequence.Source(base: base1) { $0 },
                Async.Sequence.Source(base: base2) { $0 },
                Async.Sequence.Source(base: base3) { $0 }
            ).makeAsyncIterator()
        )
    }

    public struct Iterator: AsyncIteratorProtocol {
        var iterator: Async.Sequence.Combine<any Swift.Error, Base1, Base2, Base3>.AsyncIterator

        public mutating func next() async rethrows -> Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }
}

@available(*, unavailable)
extension AsyncCombineLatest3Sequence.Iterator: Sendable {}
