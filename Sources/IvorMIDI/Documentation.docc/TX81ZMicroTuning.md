# TX81Z Micro Tuning

Install and read tunings on a Yamaha TX81Z through its tuning codec.

## Overview

A TX81Z ignores universal system exclusive messages, so it can’t use
``MIDITuningMessage`` or answer an Identity Request. ``TX81ZTuningCodec``
implements ``MIDITuningCodec`` with the instrument’s own messages, so the same
calling code works with a TX81Z and with a device that uses universal messages.

The instrument has one editable table of each kind, and neither stores a name:

Slot                                  | Table
:----                                 |:----
``MIDITuningSlot/tx81zFullKeyboard``  | 128 keys, for any scale
``MIDITuningSlot/tx81zOctave``        | 12 notes that repeat up and down the keyboard

## Installing a tuning

Use ``MIDIDeviceModel/yamahaTX81Z``, because a TX81Z can’t identify itself. Its
address is a channel, which must match the instrument’s Basic Receive channel
unless that is set to Omni.

```swift
let device = MIDIDevice(model: .yamahaTX81Z,
                        address: .channel(1))

guard let codec = device.tuningCodec
else { return }

let output = try codec.messages(for: tuning,
                                slot: codec.defaultSlot,
                                address: device.address)

// Show output.prerequisites and output.adjustments, then send output.messages.
```

The output holds the dump, then the Performance parameter message that selects
that table. Send them in order; the selection may follow the dump at once.
Pacing belongs to the caller. Full keyboard dumps can follow one another with no
gap, but leave about 20 ms after an octave dump before the next one: back to
back, a TX81Z reported “Midi Buffer Full”.

The instrument is less precise than a ``MIDIDeviceTuning``, so the output’s
adjustments report what changed:

Adjustment                                                    | Reason
:----                                                         |:----
``MIDITuningOutput/Adjustment/clamped(keys:)``                | A pitch was outside notes 13,0 to 108,63
``MIDITuningOutput/Adjustment/droppedName``                   | The instrument stores no name
``MIDITuningOutput/Adjustment/replacedNoChange(keys:)``       | The instrument can’t leave a key as it is, so the key became its equal-tempered pitch
``MIDITuningOutput/Adjustment/rounded(maximumCents:)``        | Pitches are in steps of 1/64 semitone, about 1.56 cents

The octave table uses keys 60–71. Its pitches are absolute, so equal temperament
is notes 60–71 with no fraction. A tuning that doesn’t repeat at the octave, such
as Bohlen-Pierce, throws ``MIDITuningError/nonRepeatingTuning``. Use the full
keyboard table for those.

## Hearing a tuning

Sending a tuning isn’t enough to hear it. ``MIDITuningOutput/prerequisites``
lists the steps that the messages can’t do:

- Exclusive must be on, or the instrument ignores all system exclusive messages.
- Memory Protect must be off for dumps.
- Micro Tune must be on for each instrument that should use the tuning.
- A tuning only applies in a Performance, not to a single voice. On a DX11, the
  table selection switches Play Single into Performance mode.

Only notes 13–108 sound.

## Reading a tuning

Send the messages from ``TX81ZTuningCodec/requestMessages(slot:address:)``, then
pass the reply to ``TX81ZTuningCodec/tuning(from:)``. The instrument replies on
its Transmit channel, which can differ from the channel of the request. If
Exclusive is off, it stays silent, as if nothing were connected.

A request doesn’t change the instrument’s memory, but it touches the display.

## Retuning single keys

``TX81ZTuningCodec/keyChangeMessages(_:slot:address:)`` sends one parameter
message for each key, and leaves the rest of the full keyboard table as it is.
Pitches are clamped and rounded as for a dump. A key of
``MIDITuningFrequency/noChange`` gets no message.

A sounding note keeps its pitch, and the next note on the key uses the change, so
``MIDITuningLimits/retunesSoundingNotes`` is `false`. Each change writes two
parameters and redraws the display, switching the panel to the tuning edit
screen, so send it well before the key’s next note, never just before it.

The octave table throws ``MIDITuningError/unsupportedKeyChanges(_:)``, because a
change there retunes a note in every octave.

## Checking prerequisites

Send the messages from ``TX81ZTuningCodec/settingsRequestMessages(channel:)``,
then pass the replies to ``TX81ZTuningCodec/metPrerequisites(in:channels:)``,
with the channels the tuning should sound on. It returns the prerequisites that
the settings show are already met, so only the rest need showing:

- Any reply shows that Exclusive is on.
- The system setup says whether Memory Protect is off.
- The Performance edit buffer says whether Micro Tune is on for every
  instrument with notes that receives on one of the channels.

No setting says whether the instrument is in Performance mode, so that
prerequisite always remains.

## Putting the selection back

Installing a tuning also selects its table in the Performance edit buffer, so
sending back a table’s old contents leaves that table selected, even if the
Performance used another table or a preset. To put the selection back too:

1. Before the first dump, send
   ``TX81ZTuningCodec/selectionRequestMessage(channel:)`` and keep the reply.
2. After the last dump, send the message that
   ``TX81ZTuningCodec/selectionMessage(restoring:channel:)`` makes from it.

Choosing the Performance again on the instrument has the same effect, because
only the edit buffer changes.

## Presets

``TX81ZTuningPreset/tuning(key:)`` gives a preset’s frequencies, from the owner’s
manual, so an app can show one, or find one that already matches a work’s
tuning. Presets 1–8 come from the table on p.49, and the rest from the text on
p.31. Key 69 is 440 Hz in presets 1–8, whatever the key. The values are
theoretical, with Master Tune at its center; the instrument rounds them to steps
of about 1.56 cents.

## Model-specific messages

These go beyond the shared protocol. ``TX81ZTuningCodec/masterTuneMessage(_:channel:)``
sets Master Tune in the system setup, which moves every pitch, presets and tables
alike; 64 is the center. Each of the others changes the Performance edit buffer:

- ``TX81ZTuningCodec/presetMessage(_:channel:)`` selects one of the 11 presets in
  ``TX81ZTuningPreset``.
- ``TX81ZTuningCodec/microTuneKeyMessage(_:channel:)`` sets the key of presets
  2–5, the ones where ``TX81ZTuningPreset/usesKey`` is `true`. For
  ``TX81ZTuningPreset/pureMinor``, the key names the relative major, so 0 selects
  A minor.
- ``TX81ZTuningCodec/microTuneEnableMessage(instrument:isEnabled:channel:)`` turns
  Micro Tune on or off for one of the eight instruments.

## Evidence

Every kind of message the codec builds has been sent to a TX81Z and a DX11, and
the result read back from the instrument:

- **Dumps:** both tables are stored as sent, including octave pitches below
  note 60. Twenty-six full keyboard dumps that were used on instruments are also
  rebuilt byte for byte.
- **Requests:** both tables answer in the format that
  ``TX81ZTuningCodec/tuning(from:)`` reads.
- **Performance parameters:** the table selection, Micro Tune on and off, and
  the key all take effect in the edit buffer.
- **Selection:** the edit buffer holds the selection that
  ``TX81ZTuningCodec/selectionMessage(restoring:channel:)`` reads, as read back
  after selecting each table and two presets.
- **Key changes:** each one changes only its own entry, in either table, and a
  sounding note keeps its pitch.
- **Master Tune:** 0, 64 and 127 read back from the system setup.
- **Settings:** the Performance edit buffer and the system setup answer their
  requests, and the offsets that ``TX81ZTuningCodec/metPrerequisites(in:channels:)``
  reads match the front panel.

By ear, a table sounds as written on both instruments: an octave table an octave
down plays an octave down. Exact pitches haven’t been measured with a reliable
tuner, including the size of a Master Tune step and the pitches of the presets.

``MIDIDeviceModel/yamahaDX11`` uses the same codec, and a DX11 passed every
check that a TX81Z did. It differs in the mode switch above.
