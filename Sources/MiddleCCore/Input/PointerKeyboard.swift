/// Playing the on-screen piano with the mouse or trackpad, as a pure state machine.
///
/// Press plays a key; dragging onto another key releases the old one and plays the new one (a glissando);
/// dragging off the keyboard or letting go releases. Velocity comes from where on the key you click,
/// lower is louder, as on Logic's on-screen keyboard.
public struct PointerKeyboard: Sendable, Equatable {
    public enum Output: Sendable, Equatable {
        case noteOn(UInt8, velocity: UInt8)
        case noteOff(UInt8)
    }

    public private(set) var current: UInt8?

    public init() {}

    /// The pointer is down over `note` (nil: over no key).
    public mutating func drag(to note: UInt8?, velocity: UInt8) -> [Output] {
        guard note != current else { return [] }
        var outputs: [Output] = []
        if let current { outputs.append(.noteOff(current)) }
        if let note { outputs.append(.noteOn(note, velocity: velocity)) }
        current = note
        return outputs
    }

    public mutating func release() -> [Output] {
        drag(to: nil, velocity: 0)
    }

    /// 0 = top of the key, 1 = bottom edge. Maps to 30…127: never silent, loudest at the front of the key.
    public static func velocity(forYFraction fraction: Double) -> UInt8 {
        let clamped = min(1, max(0, fraction))
        return UInt8((30 + clamped * 97).rounded())
    }
}
