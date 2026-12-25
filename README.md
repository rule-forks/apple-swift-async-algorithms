# swift-async-algorithms

Building this package gives a work under the AGPL 3.0 (`LICENSE`) or under rule.codes' commercial licence, sold at https://rule.codes.

A fork of `apple/swift-async-algorithms`. Not affiliated with `apple`.

The API of Apple's [swift-async-algorithms](https://github.com/apple/swift-async-algorithms) 1.1.7, over rule.codes' [async-sequence](https://github.com/rule-codes/async-sequence) and [async](https://github.com/rule-codes/async). An operator that those packages do not give with Apple's behaviour holds Apple's code, and the table says why.

Code that is written against Apple's library builds against this one when its manifest changes the lines below. The modules keep their names, and Apple's own tests pass against it.

| Apple's name | What gives it here |
|---|---|
| `merge`, `zip`, `combineLatest`, of two and of three | `Merge`, `Zip` and `Latest` of async-sequence; a merge of three is a merge of a merge |
| `chain`, `adjacentPairs()`, `compacted()`, `joined()`, `chunked(by:)`, `mapError`, `flatMapLatest`, `.async` | the operators of async-sequence |
| `debounce` | `Gather` of async-sequence, over any clock of the standard library |
| `buffer(policy:)` | the buffer of async-sequence |
| `AsyncChannel`, `AsyncThrowingChannel` | a channel of async without room for a waiting element, so that a sender waits for its reader |
| `chunks` and `chunked` with a signal or a timer | Apple's code, over the merge and the chain above |
| `chunks(ofCount:)` | Apple's code: its iterator is `Sendable` where its base is, and that of async-sequence is not |
| `chunked(on:)` | Apple's code: that of async-sequence gives the same pieces, at five times the cost for each element |
| `reductions`, `removeDuplicates` | Apple's code: they take an async closure that runs apart from the caller's actor, on elements that need not be `Sendable`. Those of async-sequence run it where the caller runs, and the compiler refuses the one for the other |
| `joined(separator:)` | Apple's code: it reads the separator once and repeats it, and async-sequence reads it anew at each gap |
| `interspersed` | Apple's code: it can place a separator after every so many elements, and make it in a closure |
| `AsyncTimerSequence` | Apple's code: it gives the moment it woke, and takes an interval of zero or less. That of async-sequence gives the planned moment and refuses such an interval |
| `throttle` | Apple's code: it starts no timer and measures when an element arrives |
| `share` | Apple's code: it holds the source back for the slowest reader. The broadcast of async drops old elements or keeps all, and holds no source back |
| `MultiProducerSingleConsumerAsyncChannel` | Apple's code: after a stop it lets producers go on as soon as fewer elements wait than the high mark, and async only below the low mark. It also calls back at termination and takes a batch as one |
| `AsyncBufferedByteIterator` | Apple's code: rule.codes has no iterator of bytes over a read function |
| The initializers of `Array`, `Dictionary` and `Set` from an asynchronous sequence | Apple's code |
| `AsyncSequenceValidation`, `AsyncAlgorithms_XCTest` | Apple's code, which its tests run on |
| `AsyncStreaming`, behind the trait `UnstableAsyncStreaming`: `AsyncReader`, `AsyncWriter`, `CallerAsyncReader`, `CallerAsyncWriter`, their adapters and `EitherError` | Apple's code, over the containers of the [fork of swift-collections](https://github.com/rule-forks/swift-collections). The protocols lend Apple's own `Container` types and carry any element; the readers and writers of [stream](https://github.com/rule-codes/stream) carry bytes, in spans. `Either` of [either](https://github.com/rule-codes/either) names its cases `left` and `right`, and Apple's `first` and `second` |
| `AsyncStreaming`: `MultiProducerSingleConsumerAsyncChannel`, `DuplexAsyncChannel` | Apple's code, and its elements wait in the `UniqueDeque` of that fork, which stands on [buffer](https://github.com/rule-codes/buffer). The first source that finishes ends it for all, one read takes all that waits, and what a reader leaves counts against the marks again. A channel of async ends when its last sender has gone, and gives one element at a time |

```swift
// Apple's package
.package(url: "https://github.com/apple/swift-async-algorithms", from: "1.1.7")
.product(name: "AsyncAlgorithms", package: "swift-async-algorithms")

// This fork
.package(url: "https://github.com/rule-forks/swift-async-algorithms", branch: "main")
.product(name: "AsyncAlgorithms", package: "swift-async-algorithms")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, which is the upstream's name here, so the `package:` names stay. Where another dependency still takes `https://github.com/apple/swift-async-algorithms`, the root package also sets a mirror, and SwiftPM fetches this fork in its place. SwiftPM reads the address with `.git` at its end as another one, so write the address as the other dependency writes it: set the line that fits, or both. This fork takes the fork of swift-collections, so a dependency that takes Apple's needs that mirror too:

```sh
swift package config set-mirror --original https://github.com/apple/swift-async-algorithms --mirror https://github.com/rule-forks/swift-async-algorithms
swift package config set-mirror --original https://github.com/apple/swift-async-algorithms.git --mirror https://github.com/rule-forks/swift-async-algorithms
swift package config set-mirror --original https://github.com/apple/swift-collections --mirror https://github.com/rule-forks/swift-collections
swift package config set-mirror --original https://github.com/apple/swift-collections.git --mirror https://github.com/rule-forks/swift-collections
```

A dependency that names a version of the upstream then takes this fork's `main` as well, because the root package names that branch. A scratch package on Linux with Swift 6.4.4 that also takes swift-service-lifecycle 2.13.0 proved these lines on 25 December 2026: with the mirrors it builds and runs. Without them the build still passes, with a warning that the two addresses have one identity, which SwiftPM says will become an error.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4.

The trait `UnstableAsyncStreaming` is off by default, as in Apple's package, and without it the library `AsyncStreaming` is empty. A manifest that uses it names the trait, with Apple's package and with this one:

```swift
.package(url: "https://github.com/rule-forks/swift-async-algorithms", branch: "main", traits: ["UnstableAsyncStreaming"])
.product(name: "AsyncStreaming", package: "swift-async-algorithms")
```

The fork also holds what Apple changed after 1.1.7, up to its commit `a3419f0`: among it, `flatMapLatest` no longer hangs or crashes under one consumer, and `debounce` keeps a failure that comes while nobody reads.

Some operators cost more for each element than Apple's. Measured on Linux in a release build: `merge` of two 1.4 times, `merge` of three 2.8 times, `flatMapLatest` 1.5 times, `chunks` with a signal 1.8 times, and `debounce` over a burst without pauses 57 times.

The fork's own tests, in `Fork Tests`, compare the operators, and the readers, writers and channel of `AsyncStreaming`, with a plain model on random input. They pass against Apple's commit `a3419f0` too.

No rule.codes package depends on this one.

## License

This package's own code is under AGPL 3.0 only, in `LICENSE`. rule.codes sells a commercial licence for it at https://rule.codes. The names, tests and the code marked above as Apple's are Apple's and the Swift project authors', under the Apache 2.0 licence with Runtime Library Exception in `LICENSE-APACHE`. Each file that comes from the upstream keeps its header, and a changed one says so.
