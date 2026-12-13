// © 2026 John Gary Pusey (see LICENSE.md)

/// A preset tuning of a TX81Z.
///
/// The raw values are the numbers on p.31 of the owner’s manual.
public enum TX81ZTuningPreset: UInt8 {

    /// The 1/8 Tone preset (11).
    case eighthTone = 11

    /// The Equal preset (1).
    case equal = 1

    /// The Kirnberger preset (7).
    case kirnberger = 7

    /// The Mean tone preset (4).
    case meanTone = 4

    /// The Pure (major) preset (2).
    case pureMajor = 2

    /// The Pure (minor) preset (3).
    case pureMinor = 3

    /// The Pythagorean preset (5).
    case pythagorean = 5

    /// The 1/4 Shift eql preset (9).
    case quarterShift = 9

    /// The 1/4 Tone preset (10).
    case quarterTone = 10

    /// The Vallotti & Young preset (8).
    case vallottiYoung = 8

    /// The Werckmeister preset (6).
    case werckmeister = 6
}

// MARK: -

extension TX81ZTuningPreset {

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether this preset uses the Micro Tune Key
    /// parameter, which applies to presets 2–5 only.
    public var usesKey: Bool {
        (2...5).contains(rawValue)
    }

    // MARK: Public Instance Methods

    /// Returns the frequencies of this preset, as the owner’s manual gives
    /// them, or `nil` if the key is above 11.
    ///
    /// Presets 1–8 come from the table on p.49, whose values are theoretical:
    /// the instrument stores pitches in steps of about 1.56 cents. Each starts
    /// on its key, and key 69 is 440 Hz whatever the key, as p.31 says. The
    /// other presets come from the text on p.31: ``quarterShift`` is equal
    /// temperament 50 cents up, and in ``quarterTone`` and ``eighthTone`` each
    /// key is 50 or 25 cents above the one below, with key 48 at the pitch of
    /// key 60 in equal temperament.
    ///
    /// These pitches assume Master Tune at its center. They haven’t been
    /// measured on an instrument.
    ///
    /// - Parameter key:    The key, from C (0) to B (11). It applies only if
    ///                     ``usesKey`` is `true`; for ``pureMinor``, it names
    ///                     the relative major, so 0 gives A minor.
    ///
    /// - Returns:  The tuning, with no name, or `nil`.
    public func tuning(key: MIDIData1Value) -> MIDIDeviceTuning? {
        guard key.uintValue <= 11
        else { return nil }

        let tonic = usesKey ? Int(key.uintValue) : 0

        return MIDIDeviceTuning(frequencies: (0..<128).map { key in
            let value = (_semitones(key, tonic: tonic) * 16_384).rounded()

            return MIDITuningFrequency(uintValue: UInt(min(max(value, 0), 2_097_150))) ?? .noChange
        })
    }

    // MARK: Internal Instance Properties

    // The cents above the tonic of each note of the octave, from the tonic up,
    // for presets 1–8, as printed on p.49 for a tonic of C. Empty for the
    // others.
    internal var centsAboveTonic: [Double] {
        switch self {
        case .eighthTone,
             .quarterShift,
             .quarterTone:
            []

        case .equal:
            [0, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1_000, 1_100]

        case .kirnberger:
            [0, 90.225, 193.157, 294.135, 386.314, 498.045, 590.224, 696.578, 792.180, 889.735, 996.090, 1_088.269]

        case .meanTone:
            [0,
             76.0490,
             193.1569,
             310.2647,
             386.3137,
             503.4216,
             579.4706,
             696.5784,
             772.6274,
             889.7353,
             1_006.8432,
             1_082.8921]

        case .pureMajor:
            [0, 70.673, 203.910, 315.641, 386.314, 498.045, 568.718, 701.955, 772.628, 884.359, 1_017.596, 1_088.269]

        case .pureMinor:
            [0, 70.673, 182.404, 315.641, 386.314, 498.045, 568.718, 701.955, 772.628, 884.359, 1_017.596, 1_088.269]

        case .pythagorean:
            [0, 113.685, 203.910, 294.135, 407.820, 498.045, 611.730, 701.955, 815.640, 905.865, 996.090, 1_109.775]

        case .vallottiYoung:
            [0, 94.135, 196.090, 298.045, 392.180, 501.955, 592.180, 698.045, 796.090, 894.135, 1_000.000, 1_090.225]

        case .werckmeister:
            [0, 90.225, 192.180, 294.135, 390.225, 498.045, 588.270, 696.090, 792.180, 888.270, 996.090, 1_092.180]
        }
    }

    // MARK: Private Type Methods

    // The cents above C of a note of the octave, in a scale that starts on the
    // tonic.
    private static func _centsAboveC(_ note: Int,
                                     _ centsAboveTonic: [Double],
                                     _ tonic: Int) -> Double {
        let degree = (note - tonic + 12) % 12

        return Double(100 * tonic) + centsAboveTonic[degree] - (note < tonic ? 1_200 : 0)
    }

    // MARK: Private Instance Methods

    // The pitch of a key, in semitones above key 0 in equal temperament.
    private func _semitones(_ key: Int,
                            tonic: Int) -> Double {
        switch self {
        case .eighthTone:
            return 60 + Double(key - 48) / 4

        case .quarterShift:
            return Double(key) + 0.5

        case .quarterTone:
            return 60 + Double(key - 48) / 2

        default:
            let cents = centsAboveTonic
            let shift = 9 - Self._centsAboveC(9, cents, tonic) / 100

            return Double(key - key % 12) + Self._centsAboveC(key % 12, cents, tonic) / 100 + shift
        }
    }
}

// MARK: - CaseIterable

extension TX81ZTuningPreset: CaseIterable {
}

// MARK: - Codable

extension TX81ZTuningPreset: Codable {
}

// MARK: - Hashable

extension TX81ZTuningPreset: Hashable {
}

// MARK: - Sendable

extension TX81ZTuningPreset: Sendable {
}
