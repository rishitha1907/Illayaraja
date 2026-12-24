module musical_chord_synth (
    input  wire       clk,
    input  wire       bt_rxd,

    output wire [6:0] seg,
    output wire [3:0] digit_sel,

    output wire       i2s_lck,
    output wire       i2s_din,
    output wire       i2s_bck
);

    // ------------------------------------------------------------------------
    // BLE UART + 7-segment display
    // ------------------------------------------------------------------------
    wire [7:0] rx_byte;
    wire       rx_valid;

    ble_byte_display u_ble_display (
        .clk       (clk),
        .bt_rxd    (bt_rxd),
        .seg       (seg),
        .digit_sel (digit_sel),
        .rx_byte   (rx_byte),
        .rx_valid  (rx_valid)
    );

    // ------------------------------------------------------------------------
    // BLE protocol decoder
    // ------------------------------------------------------------------------
    wire       note_on_valid;
    wire       note_off_valid;
    wire [3:0] note_index;
    wire [2:0] note_octave;

    wire       instrument_valid;
    wire [2:0] instrument_id;

    wire       octave_valid;
    wire [2:0] octave_value;

    ble_protocol_decoder u_protocol_decoder (
        .clk              (clk),
        .rx_valid         (rx_valid),
        .rx_byte          (rx_byte),

        .note_on_valid    (note_on_valid),
        .note_off_valid   (note_off_valid),
        .note_index       (note_index),
        .note_octave      (note_octave),

        .instrument_valid (instrument_valid),
        .instrument_id    (instrument_id),

        .octave_valid     (octave_valid),
        .octave_value     (octave_value)
    );

    // ------------------------------------------------------------------------
    // Three-voice polyphonic synthesizer
    // ------------------------------------------------------------------------
    wire signed [15:0] audio_sample;
    wire               sample_tick;

    voice_synth u_voice_synth (
        .clk              (clk),
        .sample_tick      (sample_tick),

        .note_on_valid    (note_on_valid),
        .note_off_valid   (note_off_valid),
        .note_index       (note_index),
        .note_octave      (note_octave),

        .instrument_valid (instrument_valid),
        .instrument_id    (instrument_id),

        .audio_sample     (audio_sample)
    );

    // ------------------------------------------------------------------------
    // I2S transmitter -> PCM5102A
    // ------------------------------------------------------------------------
    i2s_tx u_i2s_tx (
        .clk         (clk),
        .sample_in   (audio_sample),

        .i2s_bck     (i2s_bck),
        .i2s_lck     (i2s_lck),
        .i2s_din     (i2s_din),

        .sample_tick (sample_tick)
    );

endmodule