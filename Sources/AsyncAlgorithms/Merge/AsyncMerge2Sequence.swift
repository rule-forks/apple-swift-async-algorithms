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
public func merge<Base1: AsyncSequence, Base2: AsyncSequence>(
    _ base1: Base1,
    _ base2: Base2
) -> AsyncMerge2Sequence<Base1, Base2>
where
    Base1.Element == Base2.Element,
    Base1: Sendable,
    Base2: Sendable,
    Base1.Element: Sendable
{
    return AsyncMerge2Sequence(base1, base2)
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncMerge2Sequence<
    Base1: AsyncSequence,
    Base2: AsyncSequence
>: Sendable
where
    Base1.Element == Base2.Element,
    Base1: Sendable,
    Base2: Sendable,
    Base1.Element: Sendable
{

    private let base1: Base1
    private let base2: Base2

    init(
        _ base1: Base1,
        _ base2: Base2
    ) {
        self.base1 = base1
        self.base2 = base2
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncMerge2Sequence: AsyncSequence {
    @available(AsyncAlgorithms 1.0, *)
    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Merge(first: Async.Sequence.Source(base: base1) { $0 }, second: Async.Sequence.Source(base: base2) { $0 }).makeAsyncIterator()
        )
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncMerge2Sequence {
    public typealias Element = Base1.Element
}
