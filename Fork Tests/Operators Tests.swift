import AsyncAlgorithms
import Testing

private struct Seed: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

private struct Broken: Swift.Error, Equatable {}

private struct Script<Element: Sendable>: AsyncSequence, Sendable {
    struct Step: Sendable {
        let element: Element
        let pauses: Int
    }

    struct Iterator: AsyncIteratorProtocol {
        var steps: ArraySlice<Step>
        var fails: Bool

        mutating func next() async throws -> Element? {
            guard let step = steps.popFirst() else {
                defer { fails = false }
                if fails { throw Broken() }
                return nil
            }
            for _ in 0..<step.pauses { await Task.yield() }
            return step.element
        }
    }

    var steps: [Step]
    var fails = false

    var elements: [Element] { steps.map(\.element) }

    func makeAsyncIterator() -> Iterator { Iterator(steps: steps[...], fails: fails) }
}

extension Script {
    init(_ elements: [Element], fails: Bool = false, _ seed: inout Seed) {
        self.init(
            steps: elements.map { Step(element: $0, pauses: Int.random(in: 0...3, using: &seed)) },
            fails: fails
        )
    }
}

private struct Outcome<Element> {
    var elements: [Element] = []
    var isBroken = false
}

extension Outcome {
    init<Source: AsyncSequence>(_ source: Source) async where Source.Element == Element {
        self.init()
        var iterator = source.makeAsyncIterator()
        do {
            while let element = try await iterator.next(isolation: #isolation) { elements.append(element) }
        } catch {
            isBroken = true
        }
    }
}

private final class Box {
    let value: Int

    init(_ value: Int) { self.value = value }
}

private struct Boxes: AsyncSequence, Sendable {
    struct Iterator: AsyncIteratorProtocol {
        var base: Script<Int>.Iterator

        mutating func next() async throws -> Box? { try await base.next().map(Box.init) }
    }

    let base: Script<Int>

    func makeAsyncIterator() -> Iterator { Iterator(base: base.makeAsyncIterator()) }
}

private struct Mine {}

extension AsyncSequence {
    fileprivate func debounced<Timer: Clock>(for pause: Timer.Duration, clock: Timer) -> Mine { Mine() }
    fileprivate func merged<Other: AsyncSequence>(with other: Other) -> Mine { Mine() }
    fileprivate func pairs() -> Mine { Mine() }
}

@Suite
struct `Operators Tests` {
    private static func numbers(_ seed: inout Seed, from start: Int = 0, most: Int = 12) -> [Int] {
        (0..<Int.random(in: 0...most, using: &seed)).map { start + $0 }
    }

    @Test(arguments: 0..<100)
    func `an operator without tasks gives what the same work on arrays gives`(number: UInt64) async {
        var seed = Seed(state: number)
        let fails = Bool.random(using: &seed)
        let first = Script(Self.numbers(&seed).map { _ in Int.random(in: 0...3, using: &seed) }, &seed)
        let second = Script(Self.numbers(&seed, from: 100), fails: fails, &seed)
        let third = Script(Self.numbers(&seed, from: 200), &seed)

        let chained = await Outcome(chain(first, second))
        #expect(chained.elements == first.elements + second.elements)
        #expect(chained.isBroken == fails)

        let three = await Outcome(chain(first, second, third))
        #expect(three.elements == first.elements + second.elements + (fails ? [] : third.elements))
        #expect(three.isBroken == fails)

        let pairs = await Outcome(second.adjacentPairs())
        #expect(pairs.elements.map(\.0) == Array(second.elements.dropLast()))
        #expect(pairs.elements.map(\.1) == Array(second.elements.dropFirst()))
        #expect(pairs.isBroken == fails)

        let optionals = Script(first.elements.map { $0 == 0 ? nil : $0 }, fails: fails, &seed)
        let compacted = await Outcome(optionals.compacted())
        #expect(compacted.elements == first.elements.filter { $0 != 0 })
        #expect(compacted.isBroken == fails)

        let joined = await Outcome(Script([first, second, third], &seed).joined())
        #expect(joined.elements == three.elements)
        #expect(joined.isBroken == fails)

        let elements = await Outcome(first.elements.async)
        #expect(elements.elements == first.elements)
    }

    @Test(arguments: 0..<100)
    func `chunks hold neighbours that belong together and lose nothing`(number: UInt64) async {
        var seed = Seed(state: number)
        let base = Script(Self.numbers(&seed, most: 20).map { _ in Int.random(in: 0...3, using: &seed) }, &seed)
        let expected = base.elements.reduce(into: [[Int]]()) { chunks, element in
            if chunks.last?.last == element { chunks[chunks.count - 1].append(element) } else { chunks.append([element]) }
        }

        let equal = await Outcome(base.chunked(into: ContiguousArray<Int>.self) { $0 == $1 })
        #expect(equal.elements.map(Array.init) == expected)

        let subjects = await Outcome(base.chunked { "\($0)" })
        #expect(subjects.elements.map(\.1) == expected)
        #expect(subjects.elements.map(\.0) == expected.map { "\($0[0])" })

        let broken = await Outcome(Script(base.elements, fails: true, &seed).chunked { $0 == $1 })
        #expect(broken.elements == Array(expected.dropLast()))
        #expect(broken.isBroken)
    }

    @Test(arguments: 0..<100)
    func `a merge gives every element once, in the order of its source`(number: UInt64) async {
        var seed = Seed(state: number)
        let sources = (0..<3).map { Script(Self.numbers(&seed, from: $0 * 100), &seed) }

        let two = await Outcome(merge(sources[0], sources[1]))
        let three = await Outcome(merge(sources[0], sources[1], sources[2]))
        #expect(two.elements.sorted() == sources[0].elements + sources[1].elements)
        #expect(three.elements.sorted() == sources.flatMap(\.elements))
        for source in 0..<3 {
            #expect(three.elements.filter { $0 / 100 == source } == sources[source].elements)
        }

        let broken = await Outcome(merge(sources[0], Script(sources[1].elements, fails: true, &seed)))
        #expect(broken.isBroken)
        #expect(sources[0].elements.starts(with: broken.elements.filter { $0 < 100 }))
        #expect(sources[1].elements.starts(with: broken.elements.filter { $0 >= 100 }))
    }

    @Test(arguments: 0..<100)
    func `a zip ends with its shortest source, or with the error that comes before`(number: UInt64) async {
        var seed = Seed(state: number)
        let first = Self.numbers(&seed)
        let second = Self.numbers(&seed, from: 100)
        let third = Self.numbers(&seed, from: 200)
        let count = min(first.count, second.count)

        let two = await Outcome(zip(Script(first, &seed), Script(second, &seed)))
        #expect(two.elements.map(\.0) == Array(first.prefix(count)))
        #expect(two.elements.map(\.1) == Array(second.prefix(count)))

        let three = await Outcome(zip(Script(first, &seed), Script(second, &seed), Script(third, &seed)))
        #expect(three.elements.map(\.2) == Array(third.prefix(min(count, third.count))))

        guard first.count != second.count else { return }
        let broken = await Outcome(zip(Script(first, fails: true, &seed), Script(second, &seed)))
        #expect(broken.elements.map(\.0) == Array(first.prefix(count)))
        #expect(broken.isBroken == (first.count < second.count))
    }

    @Test(arguments: 0..<100)
    func `combineLatest goes forward in each source and ends with the newest of both`(number: UInt64) async throws {
        var seed = Seed(state: number)
        let first = Self.numbers(&seed)
        let second = Self.numbers(&seed, from: 100)
        let combined = await Outcome(combineLatest(Script(first, &seed), Script(second, &seed)))
        guard let one = first.last, let other = second.last else {
            #expect(combined.elements.isEmpty)
            return
        }
        let last = try #require(combined.elements.last)
        #expect(last == (one, other))
        #expect(combined.elements.map(\.0) == combined.elements.map(\.0).sorted())
        #expect(combined.elements.map(\.1) == combined.elements.map(\.1).sorted())
        #expect(combined.elements.count < first.count + second.count)

        let broken = await Outcome(combineLatest(Script(first, fails: true, &seed), Script(second, &seed)))
        #expect(broken.isBroken)
    }

    @Test(arguments: 0..<100)
    func `a buffer keeps the order, the error, and elements that are not Sendable`(number: UInt64) async {
        var seed = Seed(state: number)
        let fails = Bool.random(using: &seed)
        let base = Script(Self.numbers(&seed, most: 40), fails: fails, &seed)
        let limit = Int.random(in: 0...5, using: &seed)
        for policy in [AsyncBufferSequencePolicy.unbounded, .bounded(limit), .bufferingLatest(100), .bufferingOldest(100)] {
            let buffered = await Outcome(Boxes(base: base).buffer(policy: policy))
            #expect(buffered.elements.map(\.value) == base.elements)
            #expect(buffered.isBroken == fails)
        }
    }

    @Test(arguments: 0..<100)
    func `flatMapLatest never goes back to an older sequence and ends the newest one`(number: UInt64) async {
        var seed = Seed(state: number)
        let sources = (1..<5).map { Script(Self.numbers(&seed, from: $0 * 100), &seed) }
        let outer = Script(Array(0..<4), &seed)
        let latest = await Outcome(outer.flatMapLatest { sources[$0] })
        #expect(latest.elements == latest.elements.sorted())
        #expect(latest.elements.filter { $0 >= 400 } == sources[3].elements)
        #expect(!latest.isBroken)

        let broken = await Outcome(outer.flatMapLatest { $0 == 3 ? Script(steps: sources[3].steps, fails: true) : sources[$0] })
        #expect(broken.isBroken)
    }

    @Test(arguments: 0..<20)
    func `debounce gives the last of a burst at the end, and the error of its source`(number: UInt64) async {
        var seed = Seed(state: number)
        let burst = Self.numbers(&seed)
        let debounced = await Outcome(Script(burst, &seed).debounce(for: .seconds(600)))
        #expect(debounced.elements == burst.suffix(1))
        let broken = await Outcome(Script(burst, fails: true, &seed).debounce(for: .seconds(600)))
        #expect(broken.isBroken)
    }

    @Test(arguments: 0..<100)
    func `a channel gives each element to one reader`(number: UInt64) async {
        var seed = Seed(state: number)
        let writers = (0..<Int.random(in: 1...4, using: &seed)).map { Self.numbers(&seed, from: $0 * 100) }
        let readers = Int.random(in: 1...4, using: &seed)
        let channel = AsyncChannel<Int>()
        let read = await withTaskGroup(of: [Int].self) { group in
            for _ in 0..<readers {
                group.addTask {
                    var elements: [Int] = []
                    for await element in channel { elements.append(element) }
                    return elements
                }
            }
            await withTaskGroup(of: Void.self) { sending in
                for writer in writers {
                    sending.addTask { for element in writer { await channel.send(element) } }
                }
            }
            channel.finish()
            return await group.reduce(into: []) { $0.append($1) }
        }
        #expect(read.flatMap(\.self).sorted() == writers.flatMap(\.self))
        for elements in read {
            for writer in writers.indices {
                let own = elements.filter { $0 / 100 == writer }
                #expect(own == own.sorted())
            }
        }
    }

    @Test
    func `a channel that failed gives its error once and lets its senders go`() async {
        let channel = AsyncThrowingChannel<Int, any Swift.Error>()
        let senders = (0..<3).map { number in Task { await channel.send(number) } }
        channel.fail(Broken())
        for sender in senders { await sender.value }
        await channel.send(9)
        let first = await Outcome(channel)
        #expect(first.elements.isEmpty)
        #expect(first.isBroken)
        let second = await Outcome(channel)
        #expect(!second.isBroken)
    }

    @Test
    func `a project's own helpers on AsyncSequence are not ambiguous`() {
        let base = AsyncStream<Int> { $0.finish() }
        #expect(type(of: base.debounced(for: .seconds(1), clock: ContinuousClock())) == Mine.self)
        #expect(type(of: base.merged(with: base)) == Mine.self)
        #expect(type(of: base.pairs()) == Mine.self)
    }
}
