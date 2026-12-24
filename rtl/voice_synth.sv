module voice_synth (

    input  wire       clk,
    input  wire       sample_tick,

    input  wire       note_on_valid,
    input  wire       note_off_valid,

    input  wire [3:0] note_index,
    input  wire [2:0] note_octave,

    input  wire       instrument_valid,
    input  wire [2:0] instrument_id,

    output wire signed [15:0] audio_sample

);

    // ------------------------------------------------------------------------
    // Current instrument
    // Default = Sine
    // ------------------------------------------------------------------------

    reg [2:0] current_instrument = 3'd0;

    // ------------------------------------------------------------------------
    // Three voices
    // ------------------------------------------------------------------------

    reg active0 = 1'b0;
    reg active1 = 1'b0;
    reg active2 = 1'b0;

    reg [3:0] note0 = 4'd0;
    reg [3:0] note1 = 4'd0;
    reg [3:0] note2 = 4'd0;

    reg [2:0] oct0 = 3'd4;
    reg [2:0] oct1 = 3'd4;
    reg [2:0] oct2 = 3'd4;

    reg [2:0] inst0 = 3'd0;
    reg [2:0] inst1 = 3'd0;
    reg [2:0] inst2 = 3'd0;

    // ------------------------------------------------------------------------
    // DDS phase accumulators
    // ------------------------------------------------------------------------

    reg [23:0] phase0 = 24'd0;
    reg [23:0] phase1 = 24'd0;
    reg [23:0] phase2 = 24'd0;

    reg [23:0] inc0 = 24'd0;
    reg [23:0] inc1 = 24'd0;
    reg [23:0] inc2 = 24'd0;

    // Voice age is used for voice stealing when all 3 voices are occupied.
    reg [15:0] age0 = 16'd0;
    reg [15:0] age1 = 16'd0;
    reg [15:0] age2 = 16'd0;

    // ------------------------------------------------------------------------
    // Note -> DDS phase increment
    //
    // 24-bit phase accumulator
    // 48 kHz audio sample rate
    //
    // Base values correspond approximately to octave 4:
    //
    // C4  = 262 Hz
    // C#4 = 277 Hz
    // ...
    // A4  = 440 Hz
    // ------------------------------------------------------------------------

    function [23:0] note_phase_inc;

        input [3:0] n;
        input [2:0] o;

        reg [23:0] base;

        begin

            case (n)

                4'd0:
                    base = 24'd91576;     // C4

                4'd1:
                    base = 24'd96819;     // C#4

                4'd2:
                    base = 24'd102760;    // D4

                4'd3:
                    base = 24'd108702;    // D#4

                4'd4:
                    base = 24'd115343;    // E4

                4'd5:
                    base = 24'd121984;    // F4

                4'd6:
                    base = 24'd129324;    // F#4

                4'd7:
                    base = 24'd137014;    // G4

                4'd8:
                    base = 24'd145053;    // G#4

                4'd9:
                    base = 24'd153791;    // A4

                4'd10:
                    base = 24'd162879;    // A#4

                4'd11:
                    base = 24'd172666;    // B4

                default:
                    base = 24'd153791;

            endcase

            // Each octave doubles the frequency.

            if (o >= 3'd4)
                note_phase_inc = base << (o - 3'd4);
            else
                note_phase_inc = base >> (3'd4 - o);

        end

    endfunction

    // ------------------------------------------------------------------------
    // Instrument used for a newly pressed note
    // ------------------------------------------------------------------------

    wire [2:0] selected_instrument =
        instrument_valid ? instrument_id : current_instrument;

    // ------------------------------------------------------------------------
    // Calculate phase increment for incoming note
    // ------------------------------------------------------------------------

    wire [23:0] new_inc =
        note_phase_inc(note_index, note_octave);

    // ------------------------------------------------------------------------
    // Waveform generators
    // ------------------------------------------------------------------------

    wire signed [15:0] wave0;
    wire signed [15:0] wave1;
    wire signed [15:0] wave2;

    waveform_gen gen0 (

        .phase     (phase0),
        .instrument(inst0),
        .sample    (wave0)

    );

    waveform_gen gen1 (

        .phase     (phase1),
        .instrument(inst1),
        .sample    (wave1)

    );

    waveform_gen gen2 (

        .phase     (phase2),
        .instrument(inst2),
        .sample    (wave2)

    );

    // ------------------------------------------------------------------------
    // Three-voice mixer
    // ------------------------------------------------------------------------

    reg signed [17:0] mix_sum;
    reg signed [15:0] mixed_sample;

    always @(*) begin

        mix_sum = 18'sd0;

        if (active0)
            mix_sum =
                mix_sum + {{2{wave0[15]}}, wave0};

        if (active1)
            mix_sum =
                mix_sum + {{2{wave1[15]}}, wave1};

        if (active2)
            mix_sum =
                mix_sum + {{2{wave2[15]}}, wave2};

        // Divide by 4 to keep three simultaneous voices from clipping.
        mixed_sample = mix_sum >>> 2;

    end

    assign audio_sample = mixed_sample;

    // ------------------------------------------------------------------------
    // Voice control + DDS phase update
    // ------------------------------------------------------------------------

    always @(posedge clk) begin

        // ------------------------------------------------------------
        // Advance oscillators once per audio sample
        // ------------------------------------------------------------

        if (sample_tick) begin

            if (active0) begin

                phase0 <= phase0 + inc0;

                if (age0 != 16'hFFFF)
                    age0 <= age0 + 1'b1;

            end

            if (active1) begin

                phase1 <= phase1 + inc1;

                if (age1 != 16'hFFFF)
                    age1 <= age1 + 1'b1;

            end

            if (active2) begin

                phase2 <= phase2 + inc2;

                if (age2 != 16'hFFFF)
                    age2 <= age2 + 1'b1;

            end

        end

        // ------------------------------------------------------------
        // Instrument command
        // ------------------------------------------------------------

        if (instrument_valid) begin

            current_instrument <= instrument_id;

            // Change currently playing voices too.
            if (active0)
                inst0 <= instrument_id;

            if (active1)
                inst1 <= instrument_id;

            if (active2)
                inst2 <= instrument_id;

        end

        // ------------------------------------------------------------
        // NOTE OFF
        // ------------------------------------------------------------

        if (note_off_valid) begin

            if (active0 &&
                (note0 == note_index) &&
                (oct0 == note_octave))

                active0 <= 1'b0;

            if (active1 &&
                (note1 == note_index) &&
                (oct1 == note_octave))

                active1 <= 1'b0;

            if (active2 &&
                (note2 == note_index) &&
                (oct2 == note_octave))

                active2 <= 1'b0;

        end

        // ------------------------------------------------------------
        // NOTE ON
        // ------------------------------------------------------------

        if (note_on_valid) begin

            // --------------------------------------------------------
            // Same note already playing -> retrigger it
            // --------------------------------------------------------

            if (active0 &&
                (note0 == note_index) &&
                (oct0 == note_octave)) begin

                phase0 <= 24'd0;
                inc0   <= new_inc;
                inst0  <= selected_instrument;
                age0   <= 16'd0;

            end

            else if (active1 &&
                     (note1 == note_index) &&
                     (oct1 == note_octave)) begin

                phase1 <= 24'd0;
                inc1   <= new_inc;
                inst1  <= selected_instrument;
                age1   <= 16'd0;

            end

            else if (active2 &&
                     (note2 == note_index) &&
                     (oct2 == note_octave)) begin

                phase2 <= 24'd0;
                inc2   <= new_inc;
                inst2  <= selected_instrument;
                age2   <= 16'd0;

            end

            // --------------------------------------------------------
            // First free voice
            // --------------------------------------------------------

            else if (!active0) begin

                active0 <= 1'b1;

                note0 <= note_index;
                oct0  <= note_octave;
                inst0 <= selected_instrument;

                phase0 <= 24'd0;
                inc0   <= new_inc;
                age0   <= 16'd0;

            end

            else if (!active1) begin

                active1 <= 1'b1;

                note1 <= note_index;
                oct1  <= note_octave;
                inst1 <= selected_instrument;

                phase1 <= 24'd0;
                inc1   <= new_inc;
                age1   <= 16'd0;

            end

            else if (!active2) begin

                active2 <= 1'b1;

                note2 <= note_index;
                oct2  <= note_octave;
                inst2 <= selected_instrument;

                phase2 <= 24'd0;
                inc2   <= new_inc;
                age2   <= 16'd0;

            end

            // --------------------------------------------------------
            // All voices occupied.
            //
            // Replace the oldest voice.
            // --------------------------------------------------------

            else if ((age0 >= age1) &&
                     (age0 >= age2)) begin

                active0 <= 1'b1;

                note0 <= note_index;
                oct0  <= note_octave;
                inst0 <= selected_instrument;

                phase0 <= 24'd0;
                inc0   <= new_inc;
                age0   <= 16'd0;

            end

            else if (age1 >= age2) begin

                active1 <= 1'b1;

                note1 <= note_index;
                oct1  <= note_octave;
                inst1 <= selected_instrument;

                phase1 <= 24'd0;
                inc1   <= new_inc;
                age1   <= 16'd0;

            end

            else begin

                active2 <= 1'b1;

                note2 <= note_index;
                oct2  <= note_octave;
                inst2 <= selected_instrument;

                phase2 <= 24'd0;
                inc2   <= new_inc;
                age2   <= 16'd0;

            end

        end

    end

endmodule