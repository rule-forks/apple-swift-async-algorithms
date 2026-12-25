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
extension AsyncSequence where Self: Sendable {
    @available(AsyncAlgorithms 1.0, *)
    public func buffer(
        policy: AsyncBufferSequencePolicy
    ) -> AsyncBufferSequence<Self> {
        AsyncBufferSequence<Self>(base: self, policy: policy)
    }
}

@available(AsyncAlgorithms 1.0, *)
public struct AsyncBufferSequence<Base: AsyncSequence & Sendable>: AsyncSequence {
    enum StorageType {
        case transparent(Base.AsyncIterator)
        case buffered(Async.Sequence.Buffer<Transferred<Base>>.AsyncIterator)
    }

    public typealias Element = Base.Element
    public typealias AsyncIterator = Iterator

    let base: Base
    let policy: AsyncBufferSequencePolicy

    public func makeAsyncIterator() -> Iterator {
        let bound: Async.Sequence.Bound
        switch self.policy.policy {
        case .bounded(...0), .bufferingNewest(...0), .bufferingOldest(...0):
            return Iterator(storageType: .transparent(self.base.makeAsyncIterator()))

        case .bounded(let limit): bound = .waiting(Cardinal(UInt(limit)))
        case .unbounded: bound = .unbounded
        case .bufferingNewest(let limit): bound = .newest(Cardinal(UInt(limit)))
        case .bufferingOldest(let limit): bound = .oldest(Cardinal(UInt(limit)))
        }
        return Iterator(
            storageType: .buffered(Async.Sequence.Buffer(base: Transferred(base: self.base), bound: bound).makeAsyncIterator())
        )
    }

    public struct Iterator: AsyncIteratorProtocol {
        var storageType: StorageType

        public mutating func next() async rethrows -> Element? {
            switch self.storageType {
            case .transparent(var iterator):
                let element = try await iterator.next()
                self.storageType = .transparent(iterator)
                return element

            case .buffered(var iterator):
                let result: Result<Element?, any Swift.Error>
                do {
                    result = .success(try await iterator.next(isolation: nil)?.wrapped)
                } catch {
                    result = .failure(error)
                }
                self.storageType = .buffered(iterator)
                return try result._rethrowGet()
            }
        }
    }
}

@available(AsyncAlgorithms 1.0, *)
extension AsyncBufferSequence: Sendable where Base: Sendable {}

@available(*, unavailable)
extension AsyncBufferSequence.Iterator: Sendable {}
