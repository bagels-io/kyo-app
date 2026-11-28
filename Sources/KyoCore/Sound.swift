import Foundation

/// The moments Kyo can make a sound.
public enum SoundCue: CaseIterable, Sendable {
    /// The panel drops and stays, a few minutes before.
    case drop
    /// The meeting has started.
    case start
    /// A minute late and not joined.
    case late
    /// The snooze button was clicked.
    case snooze
    /// A call is being opened.
    case open

    /// The sound for a reminder reaching `phase`, if it has one.
    public static func cue(entering phase: ReminderPhase) -> SoundCue? {
        switch phase {
        case .upcoming: .drop
        case .started: .start
        case .overdue: .late
        case .headsUp, .approaching, .countdown: nil
        }
    }
}

/// How much Kyo is allowed to make a sound. The raw values are what is stored.
public enum SoundLevel: String, CaseIterable, Sendable {
    case all
    case lateOnly = "late"
    case off

    public func allows(_ cue: SoundCue) -> Bool {
        switch self {
        case .all: true
        case .lateOnly: cue == .late
        case .off: false
        }
    }
}

/// Kyo's own sounds, made from sine tones rather than shipped as recordings.
public enum Chime {
    public static let sampleRate = 44_100

    /// Mono samples between -1 and 1, or nil where the system's own sound is
    /// used instead (being late keeps the sound it always had).
    public static func samples(for cue: SoundCue) -> [Float]? {
        switch cue {
        case .drop:
            // Two notes, rising: something to look at.
            render(seconds: 0.8) { add in
                add(Note(frequency: 659.25, at: 0, amplitude: 0.2, decay: 0.16))
                add(Note(frequency: 880, at: 0.3, amplitude: 0.2, decay: 0.2))
            }
        case .snooze:
            // The same two notes, falling: put away for now.
            render(seconds: 0.8) { add in
                add(Note(frequency: 880, at: 0, amplitude: 0.2, decay: 0.16))
                add(Note(frequency: 659.25, at: 0.3, amplitude: 0.2, decay: 0.2))
            }
        case .start:
            // One low, warm stroke, like a small gong.
            render(seconds: 1.4) { add in
                add(Note(frequency: 196, at: 0, amplitude: 0.3, decay: 0.45, overtones: [
                    (2, 0.3), (2.76, 0.12), (5.4, 0.04),
                ]))
            }
        case .open:
            // A short pop whose pitch drops.
            render(seconds: 0.09) { add in
                add(Note(frequency: 900, at: 0, amplitude: 0.25, decay: 0.025, attack: 0.003, glideTo: 420))
            }
        case .late:
            nil
        }
    }

    /// 16-bit mono PCM in a WAV container, which `NSSound(data:)` can play.
    public static func wav(_ samples: [Float]) -> Data {
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let bytes = UInt32(samples.count * 2)
        data.append(contentsOf: Array("RIFF".utf8))
        append(36 + bytes)
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16))  // size of this chunk
        append(UInt16(1))  // PCM
        append(UInt16(1))  // mono
        append(UInt32(sampleRate))
        append(UInt32(sampleRate * 2))  // bytes per second
        append(UInt16(2))  // bytes per frame
        append(UInt16(16))  // bits per sample
        data.append(contentsOf: Array("data".utf8))
        append(bytes)
        for sample in samples {
            append(Int16(max(-1, min(1, sample)) * Float(Int16.max)))
        }
        return data
    }

    // MARK: Synthesis

    private struct Note {
        var frequency: Double
        /// Seconds from the start of the sound.
        var at: Double
        var amplitude: Double
        /// Seconds for the note to fall to about a third.
        var decay: Double
        var attack = 0.006
        /// Multiples of the frequency and their loudness. Higher ones fade sooner.
        var overtones: [(Double, Double)] = [(2, 0.25)]
        /// Where the pitch slides to by the end of the note's decay.
        var glideTo: Double?
    }

    private static func render(seconds: Double, _ build: (_ add: (Note) -> Void) -> Void) -> [Float] {
        let count = Int(seconds * Double(sampleRate))
        var buffer = [Double](repeating: 0, count: count)
        build { note in
            let first = Int(note.at * Double(sampleRate))
            var phase = 0.0
            for index in first..<count {
                let t = Double(index - first) / Double(sampleRate)
                let envelope = min(1, t / note.attack) * exp(-t / note.decay)
                var frequency = note.frequency
                if let target = note.glideTo {
                    frequency += (target - note.frequency) * min(1, t / (note.decay * 2))
                }
                phase += 2 * .pi * frequency / Double(sampleRate)
                var value = sin(phase)
                for (multiple, loudness) in note.overtones {
                    value += loudness * exp(-t * (multiple - 1) / note.decay) * sin(phase * multiple)
                }
                buffer[index] += note.amplitude * envelope * value
            }
        }
        // Fade the last few milliseconds, so the sound ends on silence.
        let fade = min(count, Int(0.01 * Double(sampleRate)))
        for offset in 0..<fade {
            buffer[count - 1 - offset] *= Double(offset) / Double(fade)
        }
        return buffer.map { Float($0) }
    }
}
