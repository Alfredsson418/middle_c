/// Fans several input streams into one, in arrival order.
///
/// A small task group instead of swift-async-algorithms' `merge`, to avoid a dependency for one function.
/// The merged stream finishes once every input has finished. Cancelling its consumer cancels the inputs.
public func mergeInputStreams(_ streams: [AsyncStream<InputEvent>]) -> AsyncStream<InputEvent> {
    let (merged, continuation) = AsyncStream.makeStream(of: InputEvent.self)
    let task = Task {
        await withTaskGroup(of: Void.self) { group in
            for stream in streams {
                group.addTask {
                    for await event in stream { continuation.yield(event) }
                }
            }
        }
        continuation.finish()
    }
    continuation.onTermination = { _ in task.cancel() }
    return merged
}
