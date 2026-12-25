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

@available(AsyncAlgorithms 1.0, *)
public final class AsyncChannel<Element: Sendable>: AsyncSequence, Sendable {
    public typealias Element = Element
    public typealias AsyncIterator = Iterator

    let storage: ChannelStorage<Element, Never>

    public init() {
        self.storage = ChannelStorage()
    }

    public func send(_ element: Element) async {
        await self.storage.send(element: element)
    }

    public func finish() {
        self.storage.finish()
    }

    public func makeAsyncIterator() -> Iterator {
        Iterator(storage: self.storage)
    }

    public struct Iterator: AsyncIteratorProtocol {
        let storage: ChannelStorage<Element, Never>

        public mutating func next() async -> Element? {
            await self.storage.next()
        }
    }
}

@available(*, unavailable)
extension AsyncChannel.Iterator: Sendable {}
