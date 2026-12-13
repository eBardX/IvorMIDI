// © 2026 John Gary Pusey (see LICENSE.md)

extension MIDIDeviceModel {

    // MARK: Public Type Properties

    /// The Yamaha DX11.
    ///
    /// A DX11 uses the same tuning format as a TX81Z, checked on hardware: it
    /// answers the same requests, stores the same dumps and takes the same
    /// parameter changes. It also ignores an Identity Request, so this model
    /// has no family or member code.
    public static let yamahaDX11 = Self(manufacturer: .yamaha,
                                        name: "DX11",
                                        tuningCodec: TX81ZTuningCodec())

    /// The Yamaha TX81Z.
    ///
    /// A TX81Z ignores universal system exclusive messages, so it can’t answer an
    /// Identity Request (checked on hardware), and this model has no family or
    /// member code.
    public static let yamahaTX81Z = Self(manufacturer: .yamaha,
                                         name: "TX81Z",
                                         tuningCodec: TX81ZTuningCodec())
}
