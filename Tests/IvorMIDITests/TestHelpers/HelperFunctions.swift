// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorMIDI
import Testing
import XestiTools

func corruptingChecksum(of message: MIDISystemMessage) -> MIDISystemMessage {
    guard case var .systemExclusive(bytes) = message
    else { return message }

    bytes[bytes.count - 2] ^= 0x01

    return .systemExclusive(bytes)
}

func tuningBytes(_ content: MIDITuningMessage.Content,
                 deviceID: MIDIData1Value = 0x7f) -> [UInt8]? {
    MIDITuningMessage(content: content, deviceID: deviceID).systemMessage?.dataBytes
}

func tx81zBytes(_ content: TX81ZTuningMessage.Content,
                _ channel: MIDIChannel) -> [UInt8]? {
    TX81ZTuningMessage(content: content, channel: channel).systemMessage?.bytesValue
}

func tx81zDumpPayload(_ data: [UInt8]) -> [UInt8] {
    YamahaSysEx.bulkDumpPayload(channel: 1, format: 0x7e, data: data)
}

// A Performance edit buffer dump on channel 1, with the provided instruments
// first and the rest without notes.
func tx81zPerformanceDump(instruments: [(notes: UInt8, receive: UInt8, microTune: UInt8)] = [],
                          selection: UInt8 = 0) throws -> MIDISystemMessage {
    var data = [UInt8](repeating: 0, count: 110)

    for (index, instrument) in instruments.enumerated() {
        data[12 * index] = instrument.notes
        data[12 * index + 3] = instrument.receive
        data[12 * index + 11] = instrument.microTune
    }

    data[96] = selection

    return try #require(TX81ZSettingsMessage(content: .dump(.performance, data: data), channel: 1).systemMessage)
}

// The second half of the table on p.49 of the owner’s manual: the step from
// each note to the next, C–C♯ to B–C. These check the transcription of the
// first half, which the presets hold.
func tx81zPrintedSteps(_ preset: TX81ZTuningPreset) -> [Double] {
    switch preset {
    case .kirnberger:
        [90.225, 102.932, 100.978, 92.179, 111.731, 92.179, 106.354, 95.602, 97.555, 106.355, 92.179, 111.731]

    case .meanTone:
        [76.0490, 117.1079, 117.1078, 76.0490, 117.1079, 76.0490, 117.1078, 76.0490, 117.1079, 117.1079, 76.0489, 117.1079]

    case .pureMajor:
        [70.673, 133.237, 111.731, 70.673, 111.731, 70.673, 133.237, 70.673, 111.731, 133.237, 70.673, 111.731]

    case .pureMinor:
        [70.673, 111.731, 133.237, 70.673, 111.731, 70.673, 133.237, 70.673, 111.731, 133.237, 70.673, 111.731]

    case .pythagorean:
        [113.685, 90.225, 90.225, 113.685, 90.225, 113.685, 90.225, 113.685, 90.225, 90.225, 113.685, 90.225]

    case .vallottiYoung:
        [94.135, 101.955, 101.955, 94.135, 109.775, 90.225, 105.865, 98.045, 98.045, 105.865, 90.225, 109.775]

    case .werckmeister:
        [90.225, 101.955, 101.955, 96.090, 107.820, 90.225, 107.820, 96.090, 96.090, 107.820, 96.090, 107.820]

    default:
        [100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100]
    }
}

func tx81zSemitones(_ tuning: MIDIDeviceTuning?,
                    _ key: Int) -> Double? {
    tuning.map { Double($0.frequencies[key].uintValue) / 16_384 }
}

// A system setup dump on channel 1, with Exclusive on.
func tx81zSystemDump(memoryProtect: UInt8) throws -> MIDISystemMessage {
    var data = [UInt8](repeating: 0, count: 27)

    data[0] = 64
    data[7] = 1
    data[8] = memoryProtect

    return try #require(TX81ZSettingsMessage(content: .dump(.system, data: data), channel: 1).systemMessage)
}
