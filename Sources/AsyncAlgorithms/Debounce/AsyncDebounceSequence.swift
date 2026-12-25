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

internal import Async_Sequence_Clock

@available(AsyncAlgorithms 1.0, *)
extension AsyncSequence {
    @available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
    public func debounce<C: _Concurrency.Clock>(
        for interval: C.Instant.Duration,
        tolerance: C.Instant.Duration? = nil,
        clock: C
    ) -> AsyncDebounceSequence<Self, C> where Self: Sendable, Self.Element: Sendable {
        AsyncDebounceSequence(self, interval: interval, tolerance: tolerance, clock: clock)
    }

    @available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
    public func debounce(
        for interval: Duration,
        tolerance: Duration? = nil
    ) -> AsyncDebounceSequence<Self, ContinuousClock> where Self: Sendable, Self.Element: Sendable {
        self.debounce(for: interval, tolerance: tolerance, clock: ContinuousClock())
    }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct AsyncDebounceSequence<Base: AsyncSequence & Sendable, C: _Concurrency.Clock>: Sendable where Base.Element: Sendable {
    private let base: Base
    private let clock: C
    private let interval: C.Instant.Duration
    private let tolerance: C.Instant.Duration?

    init(_ base: Base, interval: C.Instant.Duration, tolerance: C.Instant.Duration?, clock: C) {
        self.base = base
        self.interval = interval
        self.tolerance = tolerance
        self.clock = clock
    }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension AsyncDebounceSequence: AsyncSequence {
    public typealias Element = Base.Element

    public func makeAsyncIterator() -> Iterator {
        Iterator(
            iterator: Async.Sequence.Gather(base: base, pause: interval, tolerance: tolerance, clock: Timer(base: clock))
                .makeAsyncIterator()
        )
    }
}
