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
internal import Cardinal

@available(AsyncAlgorithms 1.0, *)
public struct AsyncBufferSequencePolicy: Sendable {
    enum _Policy {
        case bounded(Int)
        case unbounded
        case bufferingNewest(Int)
        case bufferingOldest(Int)
    }

    let policy: _Policy

    public static func bounded(_ limit: Int) -> Self {
        precondition(limit >= 0, "The limit should be positive or equal to 0.")
        return Self(policy: .bounded(limit))
    }

    public static var unbounded: Self {
        return Self(policy: .unbounded)
    }

    public static func bufferingLatest(_ limit: Int) -> Self {
        precondition(limit >= 0, "The limit should be positive or equal to 0.")
        return Self(policy: .bufferingNewest(limit))
    }

    public static func bufferingOldest(_ limit: Int) -> Self {
        precondition(limit >= 0, "The limit should be positive or equal to 0.")
        return Self(policy: .bufferingOldest(limit))
    }
}
