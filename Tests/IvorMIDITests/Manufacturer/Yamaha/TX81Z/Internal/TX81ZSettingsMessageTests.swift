// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorMIDI
import Testing
import XestiTools

struct TX81ZSettingsMessageTests {
    private let performance = [UInt8](repeating: 0, count: 110)
    private let system = [UInt8](repeating: 1, count: 27)
}

// MARK: -

extension TX81ZSettingsMessageTests {
    @Test
    func decode_badChecksum() throws {
        let message = try #require(TX81ZSettingsMessage(content: .dump(.system, data: system), channel: 1).systemMessage)

        #expect(TX81ZSettingsMessage(message) != nil)
        #expect(TX81ZSettingsMessage(corruptingChecksum(of: message)) == nil)
    }

    @Test
    func decode_otherTag() {
        let data = Array("LM  MCRTE1".utf8) + performance

        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: tx81zDumpPayload(data))) == nil)
        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: [0x20, 0x7e] + Array("LM  MCRTE1".utf8))) == nil)
    }

    @Test
    func decode_parameterChange() {
        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: [0x10, 0x10, 96, 0])) == nil)
    }

    @Test
    func decode_tooShort() {
        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: [])) == nil)
        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: [0x00])) == nil)
    }

    @Test
    func decode_wrongSize() {
        let data = TX81ZSettingsKind.performance.tagBytes + performance.dropLast()

        #expect(TX81ZSettingsMessage(.manufacturer(.yamaha, payload: tx81zDumpPayload(data))) == nil)
    }

    @Test
    func encode_dumpSizes() throws {
        let performanceBytes = try #require(TX81ZSettingsMessage(content: .dump(.performance, data: performance),
                                                                 channel: 1).systemMessage?.dataBytes)
        let systemBytes = try #require(TX81ZSettingsMessage(content: .dump(.system, data: system),
                                                            channel: 1).systemMessage?.dataBytes)

        // The sizes of the dumps that a TX81Z sent: 00 78 and 00 25.
        #expect(Array(performanceBytes[3...4]) == [0x00, 0x78])
        #expect(Array(systemBytes[3...4]) == [0x00, 0x25])
    }

    @Test
    func encode_requests() {
        let performanceRequest = TX81ZSettingsMessage(content: .dumpRequest(.performance), channel: 1)
        let systemRequest = TX81ZSettingsMessage(content: .dumpRequest(.system), channel: 16)

        #expect(performanceRequest.systemMessage?.bytesValue == [0xf0, 0x43, 0x20, 0x7e] + Array("LM  8976PE".utf8) + [0xf7])
        #expect(systemRequest.systemMessage?.bytesValue == [0xf0, 0x43, 0x2f, 0x7e] + Array("LM  8976S0".utf8) + [0xf7])
    }

    @Test
    func encode_wrongSize() {
        #expect(TX81ZSettingsMessage(content: .dump(.system, data: performance), channel: 1).envelope == nil)
    }

    @Test
    func hashable() {
        let message = TX81ZSettingsMessage(content: .dumpRequest(.system), channel: 1)
        let other = TX81ZSettingsMessage(content: .dumpRequest(.performance), channel: 1)

        #expect(Set([message, message, other]).count == 2)
    }

    @Test
    func roundTrip() throws {
        let contents: [TX81ZSettingsMessage.Content] = [.dump(.performance, data: performance),
                                                        .dump(.system, data: system),
                                                        .dumpRequest(.performance),
                                                        .dumpRequest(.system)]

        for content in contents {
            let original = TX81ZSettingsMessage(content: content, channel: 12)
            let message = try #require(original.systemMessage)

            #expect(TX81ZSettingsMessage(message) == original)
        }
    }
}
