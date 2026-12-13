// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorMIDI
import Testing

struct TX81ZSettingsKindTests {
}

// MARK: -

extension TX81ZSettingsKindTests {
    @Test
    func dataCount() {
        #expect(TX81ZSettingsKind.performance.dataCount == 110)
        #expect(TX81ZSettingsKind.system.dataCount == 27)
    }

    @Test
    func init_tagBytes() {
        #expect(TX81ZSettingsKind(tagBytes: Array("LM  8976PE".utf8)) == .performance)
        #expect(TX81ZSettingsKind(tagBytes: Array("LM  8976S0".utf8)) == .system)
        #expect(TX81ZSettingsKind(tagBytes: Array("LM  8976S1".utf8)) == nil)
        #expect(TX81ZSettingsKind(tagBytes: Array("LM  8976P".utf8)) == nil)
    }
}
