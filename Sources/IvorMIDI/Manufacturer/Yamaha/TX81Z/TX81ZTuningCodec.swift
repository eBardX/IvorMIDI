// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

/// A tuning codec for the Yamaha TX81Z, which ignores universal system exclusive
/// messages.
///
/// The instrument has one editable table of each kind, ``MIDITuningSlot/tx81zFullKeyboard``
/// and ``MIDITuningSlot/tx81zOctave``, and stores no name. Its octave pitches are
/// absolute, with equal temperament at notes 60–71.
///
/// To hear a tuning, Exclusive must be on, Memory Protect must be off for dumps,
/// Micro Tune must be on for each instrument, and the tuning only applies in a
/// Performance.
///
/// Every kind of message this codec builds has been checked on a TX81Z and a DX11
/// by reading the result back, and real dumps verify the full keyboard dump.
/// Exact pitches haven’t been measured. See <doc:TX81ZMicroTuning>.
public struct TX81ZTuningCodec {

    // MARK: Public Initializers

    /// Creates a `TX81ZTuningCodec` instance.
    public init() {
    }
}

// MARK: -

extension TX81ZTuningCodec {

    // MARK: Public Instance Methods

    /// Returns the system setup message that sets Master Tune.
    ///
    /// Master Tune moves every pitch the instrument plays, presets and tables
    /// alike, so it can nudge a tuning’s reference without a dump. This changes
    /// the system setup, not the Performance edit buffer. The message was
    /// checked on a TX81Z and a DX11 by reading 0, 64 and 127 back, but the
    /// size of a step hasn’t been measured; it is presumably 1/64 semitone.
    ///
    /// - Parameter value:      The value, from 0 to 127, where 64 is the center.
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The parameter message.
    public func masterTuneMessage(_ value: MIDIData1Value,
                                  channel: MIDIChannel) -> MIDISystemMessage {
        guard let message = TX81ZTuningMessage(content: .masterTune(value),
                                               channel: channel).systemMessage
        else { preconditionFailure("A master tune message always encodes") }

        return message
    }

    /// Returns the prerequisites that the provided settings show are already
    /// met.
    ///
    /// Pass the replies to ``settingsRequestMessages(channel:)``; other
    /// messages are ignored. The result never includes
    /// ``MIDITuningPrerequisite/performanceMode``, because no setting that a
    /// TX81Z sends says which mode it is in.
    ///
    /// - ``MIDITuningPrerequisite/exclusiveEnabled`` is met by any reply,
    ///   because with Exclusive off, the instrument doesn’t answer at all.
    /// - ``MIDITuningPrerequisite/memoryProtectOff`` is met if the system
    ///   setup has Memory Protect off.
    /// - ``MIDITuningPrerequisite/microTuningEnabled`` is met if the Performance
    ///   edit buffer has at least one instrument with notes that receives on
    ///   one of the channels, or on Omni, and each such instrument has Micro
    ///   Tune on.
    ///
    /// - Parameter replies:    The messages the instrument sent.
    /// - Parameter channels:   The channels that the tuning should sound on.
    ///
    /// - Returns:  The prerequisites that are met, in declaration order.
    public func metPrerequisites(in replies: [MIDISystemMessage],
                                 channels: [MIDIChannel]) -> [MIDITuningPrerequisite] {
        var performance: [UInt8]?
        var system: [UInt8]?

        for reply in replies {
            guard case let .dump(kind, data) = TX81ZSettingsMessage(reply)?.content
            else { continue }

            switch kind {
            case .performance:
                performance = data

            case .system:
                system = data
            }
        }

        var met: [MIDITuningPrerequisite] = []

        if performance != nil || system != nil {
            met.append(.exclusiveEnabled)
        }

        if let system, system[Self.memoryProtectOffset] == 0 {
            met.append(.memoryProtectOff)
        }

        if let performance, Self._isMicroTuneEnabled(performance, channels: channels) {
            met.append(.microTuningEnabled)
        }

        return met
    }

    /// Returns the Performance parameter message that turns Micro Tune on or off
    /// for an instrument, or `nil` if the instrument is not 1–8.
    ///
    /// This changes the Performance edit buffer. Checked on a TX81Z and a DX11.
    ///
    /// - Parameter instrument: The instrument (1–8).
    /// - Parameter isEnabled:  Whether to turn Micro Tune on.
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The parameter message, or `nil`.
    public func microTuneEnableMessage(instrument: MIDIData1Value,
                                       isEnabled: Bool,
                                       channel: MIDIChannel) -> MIDISystemMessage? {
        TX81ZTuningMessage(content: .microTuneEnable(instrument: instrument,
                                                     isEnabled: isEnabled),
                           channel: channel).systemMessage
    }

    /// Returns the Performance parameter message that sets the key of a preset,
    /// or `nil` if the key is above 11.
    ///
    /// The key applies to presets 2–5 only, the ones where
    /// ``TX81ZTuningPreset/usesKey`` is `true`. For
    /// ``TX81ZTuningPreset/pureMinor``, the key names the relative major, so 0
    /// selects A minor. This changes the Performance edit buffer. Checked on a
    /// TX81Z and a DX11.
    ///
    /// - Parameter key:        The key, from C (0) to B (11).
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The parameter message, or `nil`.
    public func microTuneKeyMessage(_ key: MIDIData1Value,
                                    channel: MIDIChannel) -> MIDISystemMessage? {
        TX81ZTuningMessage(content: .microTuneKey(key),
                           channel: channel).systemMessage
    }

    /// Returns the Performance parameter message that selects a preset tuning.
    ///
    /// This changes the Performance edit buffer, and switches a DX11 in Play
    /// Single into Performance mode. Checked on a TX81Z and a DX11.
    ///
    /// - Parameter preset:     The preset.
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The parameter message.
    public func presetMessage(_ preset: TX81ZTuningPreset,
                              channel: MIDIChannel) -> MIDISystemMessage {
        guard let message = TX81ZTuningMessage(content: .microTuneTable(.preset(preset)),
                                               channel: channel).systemMessage
        else { preconditionFailure("A table selection always encodes") }

        return message
    }

    /// Returns the Performance parameter message that selects the table or preset
    /// that a Performance edit buffer had selected, or `nil` if the message
    /// isn’t a Performance edit buffer, or holds no selection that this codec
    /// knows.
    ///
    /// Installing a tuning selects its table, so this puts back the selection
    /// that was there before. Pass the reply to
    /// ``selectionRequestMessage(channel:)``, asked for before the first dump,
    /// and send the result after the last one.
    ///
    /// This changes the Performance edit buffer, and switches a DX11 in Play
    /// Single into Performance mode. Both tables and presets 1 and 2 are checked
    /// on a TX81Z and a DX11.
    ///
    /// - Parameter reply:      The message the instrument sent.
    /// - Parameter channel:    The channel to send to, which must match the
    ///                         instrument’s Basic Receive channel unless that is
    ///                         set to Omni. The reply’s own channel is ignored,
    ///                         because it is the instrument’s Transmit channel.
    ///
    /// - Returns:  The parameter message, or `nil`.
    public func selectionMessage(restoring reply: MIDISystemMessage,
                                 channel: MIDIChannel) -> MIDISystemMessage? {
        guard case let .dump(.performance, data) = TX81ZSettingsMessage(reply)?.content,
              let selection = TX81ZTuningSelection(dataByte: data[Self.microTuneTableOffset])
        else { return nil }

        return TX81ZTuningMessage(content: .microTuneTable(selection),
                                  channel: channel).systemMessage
    }

    /// Returns the message that asks an instrument for the Performance edit
    /// buffer, which says which table or preset is selected.
    ///
    /// Pass the reply to ``selectionMessage(restoring:channel:)``. Checked on a
    /// TX81Z and a DX11. A request doesn’t change the instrument’s memory.
    ///
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The dump request to send.
    public func selectionRequestMessage(channel: MIDIChannel) -> MIDISystemMessage {
        guard let message = TX81ZSettingsMessage(content: .dumpRequest(.performance),
                                                 channel: channel).systemMessage
        else { preconditionFailure("A dump request always encodes") }

        return message
    }

    /// Returns the messages that ask an instrument for the settings that
    /// ``metPrerequisites(in:channels:)`` reads: the Performance edit buffer,
    /// then the system setup.
    ///
    /// Checked on a TX81Z and a DX11. A request doesn’t change the
    /// instrument’s memory. The replies go out on the instrument’s Transmit
    /// channel, which can differ from the request’s channel.
    ///
    /// - Parameter channel:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The dump requests to send.
    public func settingsRequestMessages(channel: MIDIChannel) -> [MIDISystemMessage] {
        [TX81ZSettingsMessage(content: .dumpRequest(.performance),
                              channel: channel),
         TX81ZSettingsMessage(content: .dumpRequest(.system),
                              channel: channel)].compactMap(\.systemMessage)
    }

    // MARK: Private Type Properties

    // Offsets into the data after the tag. An instrument’s fields start at
    // 12 × (instrument − 1) in the Performance data.
    private static let instrumentMaxNotesOffset = 0
    private static let instrumentMicroTuneOffset = 11
    private static let instrumentReceiveChannelOffset = 3
    private static let instrumentStride = 12
    private static let memoryProtectOffset = 8
    private static let microTuneTableOffset = 96
    private static let omniReceiveChannel: UInt8 = 16
    private static let prerequisites: [MIDITuningPrerequisite] = [.exclusiveEnabled,
                                                                  .memoryProtectOff,
                                                                  .microTuningEnabled,
                                                                  .performanceMode]

    // MARK: Private Type Methods

    private static func _channel(_ address: MIDIDeviceAddress) throws -> MIDIChannel {
        guard case let .channel(channel) = address
        else { throw MIDITuningError.unsupportedAddress(address) }

        return channel
    }

    // Converts the frequencies of some keys, reporting how the result differs. A
    // key is reported as clamped only if it moved by more than rounding.
    private static func _convert(_ entries: [(key: Int, frequency: MIDITuningFrequency)]) -> ([TX81ZPitch], [MIDITuningOutput.Adjustment]) {
        var clampedKeys: [Int] = []
        var pitches: [TX81ZPitch] = []
        var replacedKeys: [Int] = []
        var maximumError = 0

        for (key, frequency) in entries {
            guard let pitch = TX81ZPitch(clamping: frequency)
            else {
                replacedKeys.append(key)
                pitches.append(_equalTemperedPitch(key))
                continue
            }

            pitches.append(pitch)

            if TX81ZPitch(frequency: frequency) == nil {
                clampedKeys.append(key)
            } else {
                maximumError = max(maximumError, abs(Int(frequency.uintValue) - Int(pitch.frequency.uintValue)))
            }
        }

        var adjustments: [MIDITuningOutput.Adjustment] = []

        if !replacedKeys.isEmpty {
            adjustments.append(.replacedNoChange(keys: replacedKeys))
        }

        if !clampedKeys.isEmpty {
            adjustments.append(.clamped(keys: clampedKeys))
        }

        if maximumError > 0 {
            adjustments.append(.rounded(maximumCents: Double(maximumError) * 100 / 16_384))
        }

        return (pitches, adjustments)
    }

    private static func _equalTemperedPitch(_ key: Int) -> TX81ZPitch {
        TX81ZPitch(clampingSemitones: Double(key)) ?? .lowest
    }

    // Key k takes entry k % 12, moved by (k / 12 − 5) octaves. The result stops
    // one below MIDITuningFrequency.noChange, which is not a frequency.
    private static func _expand(_ entries: [TX81ZPitch]) -> [MIDITuningFrequency] {
        (0..<128).compactMap { key in
            MIDITuningFrequency(uintValue: UInt(_octaveValue(key, entries).clamped(to: 0...2_097_150)))
        }
    }

    private static func _isMicroTuneEnabled(_ performance: [UInt8],
                                            channels: [MIDIChannel]) -> Bool {
        let receiving = (0..<8).map { $0 * instrumentStride }.filter { base in
            let receiveChannel = performance[base + instrumentReceiveChannelOffset]

            return performance[base + instrumentMaxNotesOffset] > 0
                && (receiveChannel == omniReceiveChannel
                    || channels.contains { $0.uintValue == UInt(receiveChannel) + 1 })
        }

        return !receiving.isEmpty
            && receiving.allSatisfy { performance[$0 + instrumentMicroTuneOffset] == 1 }
    }

    private static func _octaveValue(_ key: Int,
                                     _ entries: [TX81ZPitch]) -> Int {
        Int(entries[key % 12].frequency.uintValue) + (key / 12 - 5) * 12 * 16_384
    }

    // Checks each sounding key, except those with no change, against its entry
    // shifted by whole octaves, allowing 1/64 semitone.
    private static func _repeats(_ frequencies: [MIDITuningFrequency],
                                 _ entries: [TX81ZPitch],
                                 keys: ClosedRange<Int>) -> Bool {
        keys.allSatisfy { key in
            frequencies[key] == .noChange || abs(Int(frequencies[key].uintValue) - _octaveValue(key, entries)) <= 256
        }
    }

    private static func _table(_ slot: MIDITuningSlot) throws -> TX81ZTuningTable {
        guard let table = TX81ZTuningTable(slot: slot)
        else { throw MIDITuningError.unsupportedSlot(slot) }

        return table
    }
}

// MARK: - Hashable

extension TX81ZTuningCodec: Hashable {
}

// MARK: - MIDITuningCodec

extension TX81ZTuningCodec: MIDITuningCodec {

    // MARK: Public Instance Properties

    /// The full keyboard table.
    public var defaultSlot: MIDITuningSlot {
        .tx81zFullKeyboard
    }

    /// The limits of a TX81Z: no name, a resolution of 1.5625 cents, key changes
    /// that don’t reach sounding notes, keys 13–108, and no equivalent of
    /// ``MIDITuningFrequency/noChange``.
    public var limits: MIDITuningLimits {
        MIDITuningLimits(maximumNameLength: 0,
                         resolutionInCents: 1.5625,
                         retunesSoundingNotes: false,
                         soundingKeys: 13...108,
                         supportsNoChange: false)
    }

    /// All 16 channels, because a request must match the instrument’s Basic
    /// Receive channel unless that is set to Omni.
    public var probeAddresses: [MIDIDeviceAddress] {
        (1...16).map { .channel(MIDIChannel(clamping: $0)) }
    }

    // MARK: Public Instance Methods

    /// Returns the output that retunes some keys of the full keyboard table: one
    /// parameter message for each key.
    ///
    /// A key of ``MIDITuningFrequency/noChange`` gets no message. Pitches are
    /// clamped and rounded as in ``messages(for:slot:address:)``, and reported
    /// in the output’s adjustments. The changes don’t select the table, so
    /// install a tuning there first.
    ///
    /// Checked on a TX81Z and a DX11: each message changes only its own key. A
    /// sounding note keeps its pitch, and the next note on the key uses the
    /// change. Each message is two parameter writes and a redraw of the
    /// display, which switches the panel to the tuning edit screen, so send a
    /// change well before the key’s next note, never just before it.
    ///
    /// An octave table change would retune a note in every octave, so the
    /// octave table throws ``MIDITuningError/unsupportedKeyChanges(_:)``.
    ///
    /// - Parameter changes:    The keys to retune, with their new frequencies.
    /// - Parameter slot:       The table that holds the tuning.
    /// - Parameter address:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The messages to send, and what the caller needs to know
    ///             about them.
    ///
    /// - Throws:   A ``MIDITuningError`` if the slot or the address is
    ///             unsupported, or if the slot is the octave table.
    public func keyChangeMessages(_ changes: [MIDITuningChange],
                                  slot: MIDITuningSlot,
                                  address: MIDIDeviceAddress) throws -> MIDITuningOutput {
        let channel = try Self._channel(address)
        let table = try Self._table(slot)

        guard table == .fullKeyboard
        else { throw MIDITuningError.unsupportedKeyChanges(slot) }

        let changes = changes.filter { $0.frequency != .noChange }
        let (pitches, adjustments) = Self._convert(changes.map { (Int($0.key.uintValue), $0.frequency) })
        let messages = zip(changes, pitches).compactMap { change, pitch in
            TX81ZTuningMessage(content: .keyChange(.fullKeyboard,
                                                   entry: change.key,
                                                   pitch: pitch),
                               channel: channel).systemMessage
        }

        return MIDITuningOutput(messages: messages,
                                adjustments: adjustments,
                                prerequisites: Self.prerequisites)
    }

    /// Returns the output that installs a tuning in a table: the dump, then the
    /// Performance parameter message that selects that table.
    ///
    /// Each key of ``MIDITuningFrequency/noChange`` becomes its equal-tempered
    /// pitch, and pitches are clamped and rounded to what the instrument can
    /// store, as reported in the output’s adjustments. The instrument stores no
    /// name, so a name is dropped.
    ///
    /// The octave table uses keys 60–71, and the tuning must repeat at the
    /// octave across keys 13–108. Keys of ``MIDITuningFrequency/noChange`` aren’t
    /// checked.
    ///
    /// Both dumps and the table selection are checked on a TX81Z and a DX11.
    /// The selection may follow the dump at once, but leave about 20 ms after
    /// an octave dump before the next one: a TX81Z overflowed its receive
    /// buffer with none. The selection switches a DX11 in Play Single into
    /// Performance mode.
    ///
    /// - Parameter tuning:     The tuning to install.
    /// - Parameter slot:       The table to install it in.
    /// - Parameter address:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The messages to send, and what the caller needs to know
    ///             about them.
    ///
    /// - Throws:   A ``MIDITuningError`` if the slot or the address is
    ///             unsupported, or if the tuning doesn’t repeat at the octave.
    public func messages(for tuning: MIDIDeviceTuning,
                         slot: MIDITuningSlot,
                         address: MIDIDeviceAddress) throws -> MIDITuningOutput {
        let channel = try Self._channel(address)
        let table = try Self._table(slot)
        let keys = table == .octave ? 60...71 : 0...127
        var (pitches, adjustments) = Self._convert(keys.map { ($0, tuning.frequencies[$0]) })

        if table == .octave {
            guard Self._repeats(tuning.frequencies, pitches, keys: limits.soundingKeys)
            else { throw MIDITuningError.nonRepeatingTuning }
        }

        if tuning.name?.isEmpty == false {
            adjustments.append(.droppedName)
        }

        let messages: [TX81ZTuningMessage] = [TX81ZTuningMessage(content: .dump(table, pitches: pitches),
                                                                 channel: channel),
                                              TX81ZTuningMessage(content: .microTuneTable(.table(table)),
                                                                 channel: channel)]

        return MIDITuningOutput(messages: messages.compactMap(\.systemMessage),
                                adjustments: adjustments,
                                prerequisites: Self.prerequisites)
    }

    /// Returns the message that asks an instrument for a table: one dump
    /// request.
    ///
    /// Checked on a TX81Z and a DX11. A request doesn’t change the
    /// instrument’s memory, but it touches the display. The reply goes out on
    /// the instrument’s Transmit channel, which can differ from the request’s
    /// channel: a DX11 receiving on channel 1 replied on channel 12.
    ///
    /// - Parameter slot:       The table to ask for.
    /// - Parameter address:    The channel, which must match the instrument’s
    ///                         Basic Receive channel unless that is set to Omni.
    ///
    /// - Returns:  The dump request to send.
    ///
    /// - Throws:   A ``MIDITuningError`` if the slot or the address is
    ///             unsupported.
    public func requestMessages(slot: MIDITuningSlot,
                                address: MIDIDeviceAddress) throws -> [MIDISystemMessage] {
        let channel = try Self._channel(address)
        let table = try Self._table(slot)

        return [TX81ZTuningMessage(content: .dumpRequest(table),
                                   channel: channel)].compactMap(\.systemMessage)
    }

    /// Returns no messages, because ``messages(for:slot:address:)`` already
    /// selects the table.
    ///
    /// - Parameter slot:       The table that holds the tuning.
    /// - Parameter channels:   The channels in use, which this codec ignores.
    ///
    /// - Returns:  An empty array.
    ///
    /// - Throws:   A ``MIDITuningError`` if the slot is unsupported.
    public func selectionMessages(slot: MIDITuningSlot,
                                  channels: [MIDIChannel]) throws -> [MIDIChannelMessage] {
        _ = try Self._table(slot)

        return []
    }

    /// Returns the tuning held in a full keyboard or octave dump, with no name.
    ///
    /// An octave dump expands to 128 keys.
    ///
    /// - Parameter message:    The message to decode.
    ///
    /// - Returns:  The tuning, or `nil` if the message is anything else.
    public func tuning(from message: MIDISystemMessage) -> MIDIDeviceTuning? {
        guard case let .dump(table, pitches) = TX81ZTuningMessage(message)?.content
        else { return nil }

        return switch table {
        case .fullKeyboard:
            MIDIDeviceTuning(frequencies: pitches.map(\.frequency))

        case .octave:
            MIDIDeviceTuning(frequencies: Self._expand(pitches))
        }
    }
}

// MARK: - Sendable

extension TX81ZTuningCodec: Sendable {
}
