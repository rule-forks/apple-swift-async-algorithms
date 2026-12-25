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
public func merge<
    Base1: AsyncSequence,
    Base2: AsyncSequence,
    Base3: AsyncSequence
>(_ base1: Base1, _ base2: Base2, _ base3: Base3) -> AsyncMerge3Sequence<Base1, Base2, Base3>
where
    Base1.Element == Base2.Element,
    Base1.Element == Base3.Element,
    Base1: Sendable,
    Base2: Sendable,
    Base3: Sendable,
    Base1.Element: Sendable
{
    return AsyncMerge3Sequence(base1, base2, base3)
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncMerge3Sequence<
    Base1: AsyncSequence,
    Base2: AsyncSequence,
    Base3: AsyncSequence
>: Sendable
where
    Base1.Element == Base2.Element,
    Base1.Element == Base3.Element,
    Base1: Sendable,
    Base2: Sendable,
    Base3: Sendable,
    Base1.Element: Sendable
{

    private let base1: Base1
    private let base2: Base2
    private let base3: Base3

    init(
        _ base1: Base1,
        _ base2: Base2,
        _ base3: Base3
    ) {
        self.base1 = base1
        self.base2 = base2
        self.base3 = base3
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncMerge3Sequence: AsyncSequence {
    @available(AsyncAlgorithms 1.0, *)
    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Merge(
                first: Async.Sequence.Merge(first: Async.Sequence.Source(base: base1) { $0 }, second: Async.Sequence.Source(base: base2) { $0 }),
                second: Async.Sequence.Source(base: base3) { $0 }
            ).makeAsyncIterator()
        )
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncMerge3Sequence {
    public typealias Element = Base1.Element
}
