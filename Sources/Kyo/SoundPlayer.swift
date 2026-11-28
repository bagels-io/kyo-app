import AppKit
import KyoCore

/// Plays Kyo's sounds, each made once and kept.
@MainActor
final class SoundPlayer {
    private var sounds: [SoundCue: NSSound] = [:]

    func play(_ cue: SoundCue) {
        guard let sound = sounds[cue] ?? make(cue) else { return }
        sounds[cue] = sound
        // Start again rather than overlap if it is still playing.
        sound.stop()
        sound.play()
    }

    private func make(_ cue: SoundCue) -> NSSound? {
        guard let samples = Chime.samples(for: cue) else { return NSSound(named: "Glass") }
        return NSSound(data: Chime.wav(samples))
    }
}
