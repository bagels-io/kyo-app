import Foundation
import Testing
@testable import KyoCore

@Suite struct SoundTests {
    @Test func phasesThatSound() {
        #expect(SoundCue.cue(entering: .upcoming) == .drop)
        #expect(SoundCue.cue(entering: .started) == .start)
        #expect(SoundCue.cue(entering: .overdue) == .late)
        #expect(SoundCue.cue(entering: .headsUp) == nil)
        #expect(SoundCue.cue(entering: .approaching) == nil)
        #expect(SoundCue.cue(entering: .countdown) == nil)
    }

    @Test func levels() {
        for cue in SoundCue.allCases {
            #expect(!SoundLevel.off.allows(cue))
            #expect(SoundLevel.all.allows(cue))
            #expect(SoundLevel.lateOnly.allows(cue) == (cue == .late))
        }
    }

    @Test func levelsKeepTheirStoredNames() {
        #expect(SoundLevel(rawValue: "off") == .off)
        #expect(SoundLevel(rawValue: "late") == .lateOnly)
        #expect(SoundLevel(rawValue: "all") == .all)
    }

    @Test func lateUsesTheSystemSound() {
        #expect(Chime.samples(for: .late) == nil)
    }

    @Test(arguments: [SoundCue.drop, .start, .snooze, .open])
    func tonesAreShortSoftAndClickFree(_ cue: SoundCue) throws {
        let samples = try #require(Chime.samples(for: cue))
        let seconds = Double(samples.count) / Double(Chime.sampleRate)
        #expect(seconds > 0.05 && seconds < 1.6)
        let peak = samples.map(abs).max() ?? 0
        #expect(peak > 0.05 && peak <= 0.5)
        // Starting or stopping away from zero is heard as a click.
        #expect(abs(samples.first!) < 0.01)
        #expect(abs(samples.last!) < 0.01)
    }

    @Test func dropRisesAndSnoozeFalls() throws {
        let drop = try #require(Chime.samples(for: .drop))
        let snooze = try #require(Chime.samples(for: .snooze))
        #expect(pitch(ofSecondHalf: drop) > pitch(ofFirstHalf: drop))
        #expect(pitch(ofSecondHalf: snooze) < pitch(ofFirstHalf: snooze))
    }

    @Test func startIsLowerThanTheChimes() throws {
        let start = try #require(Chime.samples(for: .start))
        let drop = try #require(Chime.samples(for: .drop))
        #expect(pitch(ofFirstHalf: start) < pitch(ofFirstHalf: drop))
    }

    @Test func wavHeader() {
        let data = Chime.wav([0, 0.5, -0.5, 1, -1])
        #expect(data.count == 44 + 5 * 2)
        #expect(String(decoding: data[0..<4], as: UTF8.self) == "RIFF")
        #expect(String(decoding: data[8..<12], as: UTF8.self) == "WAVE")
        #expect(String(decoding: data[36..<40], as: UTF8.self) == "data")
        #expect(uint32(data, at: 24) == UInt32(Chime.sampleRate))
        #expect(uint16(data, at: 22) == 1)  // mono
        #expect(uint16(data, at: 34) == 16)  // bits per sample
        #expect(uint32(data, at: 40) == 10)
        // Full scale, clamped rather than wrapped.
        #expect(int16(data, at: 44 + 3 * 2) == Int16.max)
        #expect(int16(data, at: 44 + 4 * 2) == -Int16.max)
    }

    // MARK: Helpers

    /// Zero crossings per second, a rough stand-in for pitch.
    private func pitch(of samples: ArraySlice<Float>) -> Double {
        let crossings = zip(samples, samples.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count
        return Double(crossings) / (Double(samples.count) / Double(Chime.sampleRate))
    }

    private func pitch(ofFirstHalf samples: [Float]) -> Double {
        pitch(of: samples[..<(samples.count / 2)])
    }

    private func pitch(ofSecondHalf samples: [Float]) -> Double {
        pitch(of: samples[(samples.count / 2)...])
    }

    private func uint16(_ data: Data, at offset: Int) -> UInt16 {
        UInt16(data[offset]) | UInt16(data[offset + 1]) << 8
    }

    private func int16(_ data: Data, at offset: Int) -> Int16 {
        Int16(bitPattern: uint16(data, at: offset))
    }

    private func uint32(_ data: Data, at offset: Int) -> UInt32 {
        (0..<4).reduce(0) { $0 | UInt32(data[offset + $1]) << (8 * UInt32($1)) }
    }
}
