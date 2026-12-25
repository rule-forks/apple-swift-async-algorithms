internal import Async_Channel
internal import Lock

final class ChannelStorage<Element: Sendable, Failure: Swift.Error>: Sendable {
    typealias Channel = Async.Channel<Element, Failure>

    struct Ends: ~Copyable {
        let sender: Channel.Sender
        let receiver: Channel.Receiver.Shared
    }

    struct State: ~Copyable {
        var ends: Ends?
        var failure: Failure?
    }

    // SAFETY: `finish()` and `fail(_:)` are synchronous, so an actor cannot hold the ends; the ends and the error change together, which an atomic cannot do.
    let state: Lock<State>

    init() {
        let ends = Channel.ends(capacity: .zero)
        state = Lock(State(ends: Ends(sender: ends.sender, receiver: ends.receiver.share()), failure: nil))
    }

    func send(element: Element) async {
        guard let sender = state.withLock({ $0.ends?.sender.another() }) else { return }
        if case .refused(let element, .full) = sender.offer(element) { _ = await sender.send(element) }
        sender.finish()
    }

    func finish(error: Failure? = nil) {
        let ends = state.withLock { state -> Ends? in
            guard let ends = state.ends.take() else { return nil }
            if !ends.sender.isAwaited { state.failure = error }
            return ends
        }
        guard let ends else { return }
        if let error, ends.sender.isAwaited { ends.sender.fail(error) } else { ends.sender.finish() }
    }

    func next() async throws(Failure) -> Element? {
        if let receiver = state.withLock({ $0.ends?.receiver }) {
            if let element = receiver.poll() { return element }
            do throws(Channel.Interruption) {
                if let element = try await receiver.next() { return element }
            } catch {
                guard case .failed(let failure) = error else { return nil }
                throw failure
            }
        }
        if let failure = state.withLock({ $0.failure.take() }) { throw failure }
        return nil
    }
}
