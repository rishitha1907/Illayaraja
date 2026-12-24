# FPGA Musical Chord Synthesizer

A three-voice chord synthesizer for the EDGE Artix-7 board (XC7A35T-1FTG256C). Notes arrive over Bluetooth, the FPGA generates the sound, and a PCM5102A DAC plays it.

## How it works

```
Phone -> BLE module -> UART receiver -> protocol decoder -> 3 DDS voices -> mixer -> I2S -> PCM5102A DAC
                            |
                            +-> 7-segment display (last byte received, in hex)
```

- **Three voices.** Each has a 24-bit phase accumulator. If all three are busy, a new note replaces the oldest one.
- **Eight sounds:** sine, square, sawtooth, triangle, organ, musical saw, plucked string and tabla. The last four are fixed mixes of harmonics.
- **Sine table.** 16 stored values cover a quarter wave; symmetry gives the other three quarters.
- **Audio.** 16-bit samples at 48 kHz, with the same signal on left and right.

## Source files

| File | Purpose |
|---|---|
| `rtl/musical_chord_synth.sv` | Top module |
| `rtl/ble_7seg_display.sv` | UART receiver (9600 baud) and 7-segment display |
| `rtl/ble_protocol_decoder.sv` | Turns received bytes into note and instrument commands |
| `rtl/voice_synth.sv` | Voice allocation, phase accumulators and mixer |
| `rtl/waveform_gen.sv` | The eight sounds |
| `rtl/sine_lut.sv` | Quarter-wave sine table |
| `rtl/i2s_tx.sv` | I2S transmitter and sample-rate generation |
| `constr/pins.xdc` | Pins and the 50 MHz clock constraint |

## Command bytes

| Byte (binary) | Meaning |
|---|---|
| `1ooonnnn` | Note on: octave `ooo`, note `nnnn` (0 = C ... 11 = B) |
| `0ooonnnn` | Note off |
| `0iii1100` | Select instrument `iii` |
| `0ooo1101` | Set octave (decoded but not used yet) |

## Results (Vivado 2024.2)

| Item | Value |
|---|---|
| LUTs | 1,211 (5.82%) |
| Registers | 353 (0.85%) |
| Block RAM / DSP | 0 / 0 |
| Clock | 50 MHz, timing met with 4.79 ns setup slack |

Full reports are in `reports/`.

## Build

1. In Vivado, create an RTL project for part `xc7a35tftg256-1`.
2. Add everything in `rtl/` as design sources and `constr/pins.xdc` as a constraint.
3. Set `musical_chord_synth` as the top module.
4. Generate the bitstream and program the board.

## Limits and next steps

- Notes start and stop abruptly. An attack/decay envelope would make the plucked string and tabla more realistic.
- A self-checking testbench has not been added yet.
