// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorMIDI
import Testing

struct TX81ZSettingsMessageContentTests {
}

// MARK: -

extension TX81ZSettingsMessageContentTests {
    @Test
    func equality() {
        #expect(TX81ZSettingsMessage.Content.dump(.system, data: [1, 2]) == .dump(.system, data: [1, 2]))
        #expect(TX81ZSettingsMessage.Content.dumpRequest(.performance) == .dumpRequest(.performance))
    }

    @Test
    func hashable_everyCaseIsDistinct() {
        let contents: [TX81ZSettingsMessage.Content] = [.dump(.performance, data: []),
                                                        .dump(.system, data: []),
                                                        .dumpRequest(.performance),
                                                        .dumpRequest(.system)]

        #expect(Set(contents).count == contents.count)
    }

    @Test
    func inequality() {
        #expect(TX81ZSettingsMessage.Content.dump(.system, data: [1]) != .dump(.system, data: [2]))
        #expect(TX81ZSettingsMessage.Content.dump(.system, data: []) != .dumpRequest(.system))
        #expect(TX81ZSettingsMessage.Content.dumpRequest(.performance) != .dumpRequest(.system))
    }
}
