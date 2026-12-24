// © 2026 John Gary Pusey (see LICENSE.md)

// The settings of a TX81Z that decide whether a tuning can be heard, and which:
// the Performance edit buffer (PCED, manual p.73) and the system setup (SYS,
// p.78).
internal enum TX81ZSettingsKind {
    case performance
    case system

    // MARK: Internal Initializers

    internal init?(tagBytes: some Sequence<UInt8>) {
        let bytes = Array(tagBytes)

        guard let kind = Self.allCases.first(where: { $0.tagBytes == bytes })
        else { return nil }

        self = kind
    }
}

// MARK: -

extension TX81ZSettingsKind {

    // MARK: Internal Instance Properties

    // The number of data bytes after the tag, as a TX81Z and a DX11 send them.
    internal var dataCount: Int {
        switch self {
        case .performance:
            110

        case .system:
            27
        }
    }

    internal var tagBytes: [UInt8] {
        switch self {
        case .performance:
            Array("LM  8976PE".utf8)

        case .system:
            Array("LM  8976S0".utf8)
        }
    }
}

// MARK: - CaseIterable

extension TX81ZSettingsKind: CaseIterable {
}

// MARK: - Hashable

extension TX81ZSettingsKind: Hashable {
}

// MARK: - Sendable

extension TX81ZSettingsKind: Sendable {
}
