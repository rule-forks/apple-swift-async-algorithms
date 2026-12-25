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

#if compiler(>=6.0)
    @available(AsyncAlgorithms 1.2, *)
    extension AsyncSequence {

        @available(AsyncAlgorithms 1.2, *)
        public func mapError<MappedError: Error>(
            _ transform: @Sendable @escaping (Self.Failure) -> MappedError
        ) -> some AsyncSequence<Self.Element, MappedError> {
            Async.Sequence.Failing(base: self, transform: transform)
        }

        @available(AsyncAlgorithms 1.2, *)
        public func mapError<MappedError: Error>(
            _ transform: @Sendable @escaping (Self.Failure) -> MappedError
        ) -> (some AsyncSequence<Self.Element, MappedError> & Sendable) where Self: Sendable, Self.Element: Sendable {
            Async.Sequence.Source(base: self, transform: transform)
        }
    }
#endif
