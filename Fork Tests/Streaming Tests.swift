#if UnstableAsyncStreaming
    import AsyncStreaming
    import BasicContainers
    import ContainersPreview
    import DequeModule
    import Testing

    private struct Seed: RandomNumberGenerator {
        var state: UInt64
    }

    private struct Broken: Swift.Error, Equatable {}

    private struct Pieces: ~Copyable, AsyncReader {

        var pieces: ArraySlice<[Int]>
        var fails = false
    }

    private struct Source: ~Copyable, CallerAsyncReader {

        var elements: ArraySlice<Int>
        let most: Int
    }

    private final class Record {
        var elements: [Int] = []
        var ends: [String] = []
    }

    private struct Sink: ~Copyable, AsyncWriter {

        let record: Record
        let capacity: Int
    }

    @Suite(.timeLimit(.minutes(1)))
    struct `Streaming Tests` {
        private static func pieces(_ seed: inout Seed) -> [[Int]] {
            var next = 0
            return (0..<Int.random(in: 1...8, using: &seed)).map { _ in
                (0..<Int.random(in: 0...9, using: &seed)).map { _ in
                    next += 1
                    return next
                }
            }
        }

        @Test(arguments: 0..<100)
        func `every way to pipe gives each element once, in order, and the end once`(number: UInt64) async throws {
            var seed = Seed(state: number)
            let pieces = Self.pieces(&seed)
            let elements = pieces.flatMap(\.self)
            let capacity = Int.random(in: 1...5, using: &seed)
            let most = Int.random(in: 1...6, using: &seed)

            let copied = Record()
            try await Pieces(pieces: pieces[...]).pipe(copyingInto: Sink(record: copied, capacity: capacity))
            #expect(copied.elements == elements)
            #expect(copied.ends == ["end"])

            let adapted = Record()
            try await Pieces(pieces: pieces[...]).pipe(into: Sink(record: adapted, capacity: capacity).asCallerAsyncWriter())
            #expect(adapted.elements == elements)
            #expect(adapted.ends == ["end"])

            let lent = Record()
            try await Source(elements: elements[...], most: most).pipe(into: Sink(record: lent, capacity: capacity))
            #expect(lent.elements == elements)
            #expect(lent.ends == ["end"])

            let twice = Record()
            try await Source(elements: elements[...], most: most).pipe(
                into: Sink(record: twice, capacity: capacity).asCallerAsyncWriter().asAsyncWriter(initialCapacity: most)
            )
            #expect(twice.elements == elements)
            #expect(twice.ends == ["end"])

            let buffered = Record()
            try await Source(elements: elements[...], most: most).pipe(
                bufferingInto: Sink(record: buffered, capacity: capacity).asCallerAsyncWriter(),
                intermediateCapacity: Int.random(in: 1...7, using: &seed)
            )
            #expect(buffered.elements == elements)
            #expect(buffered.ends == ["end"])
        }

        @Test(arguments: 0..<100)
        func `collect gives everything, or says what does not fit`(number: UInt64) async {
            var seed = Seed(state: number)
            let fails = Int.random(in: 0..<4, using: &seed) == 0
            let pieces = Self.pieces(&seed)
            let elements = pieces.flatMap(\.self)
            let limit = max(0, elements.count + Int.random(in: -2...2, using: &seed))
            let arrives = fails ? pieces.dropLast().reduce(0) { $0 + $1.count } : elements.count

            var target = UniqueArray<Int>()
            do throws(EitherError<Broken, AsyncReaderLeftOverElementsError>) {
                let end = try await Pieces(pieces: pieces[...], fails: fails).collect(into: &target, maximumSize: limit)
                #expect(end == "end")
                #expect(!fails && elements.count <= limit)
                #expect((0..<target.count).map { target[$0] } == elements)
            } catch {
                switch error {
                case .first: #expect(fails && arrives <= limit)
                case .second: #expect(arrives > limit)
                }
            }

            var exact = RigidArray<Int>(capacity: limit)
            do throws(EitherError<Broken, EitherError<AsyncReaderLeftOverElementsError, AsyncReaderInsufficientElementsError>>) {
                _ = try await Pieces(pieces: pieces[...], fails: fails).collect(exactlyInto: &exact)
                #expect(!fails && elements.count == limit)
                #expect((0..<exact.count).map { exact[$0] } == elements)
            } catch {
                switch error {
                case .first: #expect(fails && arrives <= limit)
                case .second(.first): #expect(arrives > limit)
                case .second(.second): #expect(!fails && elements.count < limit)
                }
            }
        }

        @Test(arguments: 0..<100)
        func `a channel gives each source's elements in order, and what a reader leaves comes again`(number: UInt64) async throws {
            var seed = Seed(state: number)
            let batches = (0..<3).map { _ in Self.pieces(&seed) }
            let low = Int.random(in: 1...3, using: &seed)
            let high = low + Int.random(in: 0...4, using: &seed)
            let most = Int.random(in: 1...6, using: &seed)

            let taken = try await MultiProducerSingleConsumerAsyncChannel.withChannel(
                of: Int.self,
                withFinalElement: String.self,
                backpressureStrategy: .watermark(low: low, high: high)
            ) { channel, source in
                var channel = channel
                var source = Optional(source)
                return try await withThrowingTaskGroup(of: Void.self) { group in
                    for (index, pieces) in batches.enumerated() {
                        var writer = source?.clone()
                        group.addTask {
                            var own = writer.take()!
                            for piece in pieces {
                                var buffer = UniqueArray<Int>(minimumCapacity: piece.count)
                                for element in piece { buffer.append(index * 1_000 + element) }
                                try await own.write(buffer: &buffer)
                                let left = buffer.count
                                #expect(left == 0)
                            }
                        }
                    }
                    let expected = batches.joined().joined().count
                    var taken: [Int] = []
                    while taken.count < expected {
                        try await channel.read { buffer, end in
                            #expect(end == nil)
                            var left = most
                            while left > 0, let element = buffer.popFirst() {
                                taken.append(element)
                                left -= 1
                            }
                        }
                    }
                    try await group.waitForAll()
                    source.take()?.finish(finalElement: "end")
                    try await channel.read { buffer, end in
                        let left = buffer.count
                        #expect(left == 0)
                        #expect(end == "end")
                    }
                    return taken
                }
            }
            for (index, pieces) in batches.enumerated() {
                #expect(taken.filter { $0 / 1_000 == index } == pieces.joined().map { index * 1_000 + $0 })
            }
        }
    }

    extension Seed {

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }
    }

    extension Pieces {
        typealias ReadElement = Int
        typealias Buffer = UniqueDeque<Int>
        typealias ReadFailure = Broken
        typealias FinalElement = String

        mutating func read<Return: ~Copyable, Failure: Swift.Error>(
            body: (inout UniqueDeque<Int>, consuming String?) async throws(Failure) -> Return
        ) async throws(EitherError<Broken, Failure>) -> Return {
            await Task.yield()
            let piece = pieces.popFirst() ?? []
            if pieces.isEmpty, fails { throw .first(Broken()) }
            var buffer = UniqueDeque<Int>()
            for element in piece { buffer.append(element) }
            do throws(Failure) {
                return try await body(&buffer, pieces.isEmpty ? "end" : nil)
            } catch {
                throw .second(error)
            }
        }
    }

    extension Source {
        typealias ReadElement = Int
        typealias ReadFailure = Never
        typealias FinalElement = String

        mutating func read<Buffer: RangeReplaceableContainer<Int> & ~Copyable>(
            into buffer: inout Buffer
        ) async throws(Never) -> String? {
            await Task.yield()
            var left = most
            while left > 0, buffer.freeCapacity > 0, let element = elements.popFirst() {
                buffer.append(element)
                left -= 1
            }
            return elements.isEmpty ? "end" : nil
        }
    }

    extension Sink {
        typealias WriteElement = Int
        typealias Buffer = RigidArray<Int>
        typealias WriteFailure = Never
        typealias FinalElement = String

        mutating func write<Return: ~Copyable, Failure: Swift.Error>(
            _ body: (inout RigidArray<Int>) async throws(Failure) -> Return
        ) async throws(EitherError<Never, Failure>) -> Return {
            var buffer = RigidArray<Int>(capacity: capacity)
            do throws(Failure) {
                let result = try await body(&buffer)
                for index in buffer.indices { record.elements.append(buffer[index]) }
                return result
            } catch {
                throw .second(error)
            }
        }

        consuming func finish(finalElement: consuming String) async throws(Never) { record.ends.append(finalElement) }
    }
#endif
