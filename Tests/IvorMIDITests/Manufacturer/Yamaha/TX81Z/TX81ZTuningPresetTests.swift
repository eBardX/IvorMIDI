// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorMIDI
import Testing
import XestiTools

struct TX81ZTuningPresetTests {
}

// MARK: -

extension TX81ZTuningPresetTests {
    @Test
    func allCases() {
        #expect(TX81ZTuningPreset.allCases.count == 11)
    }

    @Test
    func centsAboveTonic_matchesPrintedSteps() {
        for preset in TX81ZTuningPreset.allCases where !preset.centsAboveTonic.isEmpty {
            let cents = preset.centsAboveTonic + [1_200]
            let steps = tx81zPrintedSteps(preset)

            for index in 0..<12 {
                #expect(abs(cents[index + 1] - cents[index] - steps[index]) < 0.0015, "\(preset) step \(index)")
            }
        }
    }

    @Test
    func centsAboveTonic_onlyTabulatedPresets() {
        let tabulated = TX81ZTuningPreset.allCases.filter { !$0.centsAboveTonic.isEmpty }

        #expect(Set(tabulated) == Set(TX81ZTuningPreset.allCases).subtracting([.quarterShift, .quarterTone, .eighthTone]))
        #expect(tabulated.allSatisfy { $0.centsAboveTonic.count == 12 && $0.centsAboveTonic[0] == 0 })
    }

    @Test
    func codable() throws {
        let data = try JSONEncoder().encode(TX81ZTuningPreset.werckmeister)

        #expect(try JSONDecoder().decode(TX81ZTuningPreset.self, from: data) == .werckmeister)
    }

    @Test
    func hashable_everyCaseIsDistinct() {
        #expect(Set(TX81ZTuningPreset.allCases).count == TX81ZTuningPreset.allCases.count)
    }

    @Test
    func rawValues() {
        let manualOrder: [TX81ZTuningPreset] = [.equal,
                                                .pureMajor,
                                                .pureMinor,
                                                .meanTone,
                                                .pythagorean,
                                                .werckmeister,
                                                .kirnberger,
                                                .vallottiYoung,
                                                .quarterShift,
                                                .quarterTone,
                                                .eighthTone]

        #expect(manualOrder.map(\.rawValue) == Array(1...11))
    }

    @Test
    func tuning_a440WhateverTheKey() {
        for preset in TX81ZTuningPreset.allCases where !preset.centsAboveTonic.isEmpty {
            for key: MIDIData1Value in [0, 3, 9, 11] {
                #expect(tx81zSemitones(preset.tuning(key: key), 69) == 69, "\(preset) in key \(key)")
            }
        }
    }

    @Test
    func tuning_equal() throws {
        let tuning = try #require(TX81ZTuningPreset.equal.tuning(key: 0))

        #expect(tuning.frequencies == (0..<128).map { MIDITuningFrequency(semitone: MIDIData1Value(clamping: $0)) })
        #expect(tuning.name == nil)
    }

    @Test
    func tuning_ignoresKeyUnlessUsed() {
        #expect(TX81ZTuningPreset.werckmeister.tuning(key: 5) == TX81ZTuningPreset.werckmeister.tuning(key: 0))
        #expect(TX81ZTuningPreset.pureMajor.tuning(key: 5) != TX81ZTuningPreset.pureMajor.tuning(key: 0))
    }

    @Test
    func tuning_invalidKey() {
        #expect(TX81ZTuningPreset.equal.tuning(key: 12) == nil)
    }

    @Test
    func tuning_keyMovesTheTonic() throws {
        // A major: C♯ is a pure major third above A.
        let tuning = TX81ZTuningPreset.pureMajor.tuning(key: 9)
        let cSharp = try #require(tx81zSemitones(tuning, 61))

        #expect(abs(cSharp - (57 + 3.86314)) < 0.0001)
    }

    @Test
    func tuning_noKeyIsNoChange() {
        for preset in TX81ZTuningPreset.allCases {
            #expect(preset.tuning(key: 0)?.frequencies.contains(.noChange) == false, "\(preset)")
        }
    }

    @Test
    func tuning_pureMajorInC() throws {
        // A is 884.359 cents above C, so C is 15.641 cents above equal temperament.
        let tuning = TX81ZTuningPreset.pureMajor.tuning(key: 0)
        let c = try #require(tx81zSemitones(tuning, 60))
        let e = try #require(tx81zSemitones(tuning, 64))

        #expect(abs(c - 60.15641) < 0.0001)
        #expect(abs(e - c - 3.86314) < 0.0001)
        #expect(try abs(#require(tx81zSemitones(tuning, 72)) - c - 12) < 0.0001)
    }

    @Test
    func tuning_pureMinorKeyNamesRelativeMajor() throws {
        // Key 0 gives A minor: C is a pure minor third (315.641 cents) above A.
        let tuning = TX81ZTuningPreset.pureMinor.tuning(key: 0)
        let a = try #require(tx81zSemitones(tuning, 57))
        let c = try #require(tx81zSemitones(tuning, 60))

        #expect(abs(c - a - 3.15641) < 0.0001)
    }

    @Test
    func tuning_quarterAndEighthTones() {
        let quarter = TX81ZTuningPreset.quarterTone.tuning(key: 0)
        let eighth = TX81ZTuningPreset.eighthTone.tuning(key: 0)

        #expect(tx81zSemitones(quarter, 48) == 60)
        #expect(tx81zSemitones(quarter, 72) == 72)
        #expect(tx81zSemitones(quarter, 49) == 60.5)
        #expect(tx81zSemitones(eighth, 48) == 60)
        #expect(tx81zSemitones(eighth, 96) == 72)
        #expect(tx81zSemitones(eighth, 49) == 60.25)
    }

    @Test
    func tuning_quarterShift() {
        let tuning = TX81ZTuningPreset.quarterShift.tuning(key: 0)

        #expect(tx81zSemitones(tuning, 0) == 0.5)
        #expect(tx81zSemitones(tuning, 69) == 69.5)
    }

    @Test
    func usesKey() {
        let presets = TX81ZTuningPreset.allCases.filter(\.usesKey)

        #expect(Set(presets) == [.pureMajor, .pureMinor, .meanTone, .pythagorean])
    }
}
