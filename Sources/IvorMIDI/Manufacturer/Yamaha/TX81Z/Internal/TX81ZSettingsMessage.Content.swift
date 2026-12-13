// © 2026 John Gary Pusey (see LICENSE.md)

extension TX81ZSettingsMessage {

    // The content of a TX81Z settings message. A dump’s data excludes the tag.
    internal enum Content {
        case dump(TX81ZSettingsKind, data: [UInt8])
        case dumpRequest(TX81ZSettingsKind)
    }
}

// MARK: - Hashable

extension TX81ZSettingsMessage.Content: Hashable {
}

// MARK: - Sendable

extension TX81ZSettingsMessage.Content: Sendable {
}
