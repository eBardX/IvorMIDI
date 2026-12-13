// © 2026 John Gary Pusey (see LICENSE.md)

// A request for, or a dump of, the settings of a TX81Z.
//
// The offsets come from the owner’s manual, in Specifications/, and were checked
// on a TX81Z against its front panel, by changing each setting and reading the
// dump again. A DX11 sends the same tags and sizes, and its Performance data has
// the same layout.
internal struct TX81ZSettingsMessage {

    // MARK: Internal Initializers

    internal init(content: Content,
                  channel: MIDIChannel) {
        self.channel = channel
        self.content = content
    }

    // MARK: Internal Instance Properties

    internal let channel: MIDIChannel
    internal let content: Content
}

// MARK: -

extension TX81ZSettingsMessage {

    // MARK: Private Type Properties

    private static let bulkFormat: UInt8 = 0x7e
    private static let tagLength = 10

    // MARK: Private Type Methods

    private static func _decodeDump(_ payload: [UInt8]) -> Content? {
        guard payload[1] == bulkFormat,
              let data = YamahaSysEx.bulkDumpData(payload),
              let kind = TX81ZSettingsKind(tagBytes: data.prefix(tagLength)),
              data.count == tagLength + kind.dataCount
        else { return nil }

        return .dump(kind,
                     data: Array(data.dropFirst(tagLength)))
    }

    private static func _decodeDumpRequest(_ payload: [UInt8]) -> Content? {
        guard payload.count == 2 + tagLength,
              payload[1] == bulkFormat,
              let kind = TX81ZSettingsKind(tagBytes: payload.dropFirst(2))
        else { return nil }

        return .dumpRequest(kind)
    }
}

// MARK: - Hashable

extension TX81ZSettingsMessage: Hashable {
}

// MARK: - MIDISysExRepresentable

extension TX81ZSettingsMessage: MIDISysExRepresentable {

    // MARK: Internal Initializers

    internal init?(_ envelope: MIDISysExEnvelope) {
        guard envelope.hasValidPayload,
              case let .manufacturer(.yamaha, payload) = envelope,
              payload.count >= 2
        else { return nil }

        let content: Content? = switch payload[0] & 0xf0 {
        case YamahaSysEx.bulkDumpKind:
            Self._decodeDump(payload)

        case YamahaSysEx.dumpRequestKind:
            Self._decodeDumpRequest(payload)

        default:
            nil
        }

        guard let content
        else { return nil }

        self.init(content: content,
                  channel: MIDIChannel(clamping: (payload[0] & 0x0f) + 1))
    }

    // MARK: Internal Instance Properties

    internal var envelope: MIDISysExEnvelope? {
        let payload: [UInt8]? = switch content {
        case let .dump(kind, data):
            data.count == kind.dataCount
                ? YamahaSysEx.bulkDumpPayload(channel: channel,
                                              format: Self.bulkFormat,
                                              data: kind.tagBytes + data)
                : nil

        case let .dumpRequest(kind):
            [YamahaSysEx.statusByte(YamahaSysEx.dumpRequestKind, channel), Self.bulkFormat] + kind.tagBytes
        }

        guard let payload
        else { return nil }

        return .manufacturer(.yamaha,
                             payload: payload)
    }
}

// MARK: - Sendable

extension TX81ZSettingsMessage: Sendable {
}
