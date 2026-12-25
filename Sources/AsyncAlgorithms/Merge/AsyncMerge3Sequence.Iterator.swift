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
extension AsyncMerge3Sequence {
    @available(AsyncAlgorithms 1.0, *)
    public struct Iterator: AsyncIteratorProtocol {
        var iterator:
            Async.Sequence.Merge<Async.Sequence.Merge<Async.Sequence.Source<Base1, any Swift.Error>, Async.Sequence.Source<Base2, any Swift.Error>>, Async.Sequence.Source<Base3, any Swift.Error>>
                .AsyncIterator

        public mutating func next() async rethrows -> Element? {
            try await iterator.outcome()._rethrowGet()
        }
    }
}

@available(*, unavailable)
extension AsyncMerge3Sequence.Iterator: Sendable {}
