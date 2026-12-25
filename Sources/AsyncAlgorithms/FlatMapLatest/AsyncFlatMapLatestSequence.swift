// ===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Async Algorithms open source project
//
// Copyright (c) 2025 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
// ===----------------------------------------------------------------------===//

// Changed by rule-forks from the original. The changes are in the history of this repository.

internal import Async_Sequence

@available(AsyncAlgorithms 1.3, *)
extension AsyncSequence where Self: Sendable {

    public func flatMapLatest<T: AsyncSequence & Sendable>(
        _ transform: @escaping @Sendable (Element) -> T
    ) -> some AsyncSequence<T.Element, T.Failure> & Sendable
    where T.Failure == Failure, T.Element: Sendable, Element: Sendable {
        Async.Sequence.Switch(base: self, transform: transform)
    }

    @_disfavoredOverload
    public func flatMapLatest<T: AsyncSequence & Sendable>(
        _ transform: @escaping @Sendable (Element) -> T
    ) -> some AsyncSequence<T.Element, Failure> & Sendable
    where T.Failure == Never, T.Element: Sendable, Element: Sendable {
        Async.Sequence.Switch(base: self) { Async.Sequence.Source(base: transform($0)) { _ -> Failure in } }
    }

    @_disfavoredOverload
    public func flatMapLatest<T: AsyncSequence & Sendable>(
        _ transform: @escaping @Sendable (Element) -> T
    ) -> some AsyncSequence<T.Element, T.Failure> & Sendable
    where Failure == Never, T.Element: Sendable, Element: Sendable {
        Async.Sequence.Switch(base: Async.Sequence.Source(base: self) { _ -> T.Failure in }, transform: transform)
    }
}
