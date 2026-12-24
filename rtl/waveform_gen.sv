module waveform_gen (

    input  wire [23:0] phase,
    input  wire [2:0]  instrument,

    output reg signed [15:0] sample

);

    // ------------------------------------------------------------------------
    // Harmonic phases
    // ------------------------------------------------------------------------

    wire [23:0] phase2 = phase << 1;
    wire [23:0] phase3 = phase + (phase << 1);
    wire [23:0] phase4 = phase << 2;

    // ------------------------------------------------------------------------
    // Sine lookup tables
    // ------------------------------------------------------------------------

    wire signed [15:0] sine1;
    wire signed [15:0] sine2;
    wire signed [15:0] sine3;
    wire signed [15:0] sine4;

    sine_lut lut1 (
        .phase    (phase),
        .sine_out (sine1)
    );

    sine_lut lut2 (
        .phase    (phase2),
        .sine_out (sine2)
    );

    sine_lut lut3 (
        .phase    (phase3),
        .sine_out (sine3)
    );

    sine_lut lut4 (
        .phase    (phase4),
        .sine_out (sine4)
    );

    // ------------------------------------------------------------------------
    // Basic waveforms
    // ------------------------------------------------------------------------

    reg signed [15:0] saw;
    reg signed [15:0] square;
    reg signed [15:0] triangle;

    reg signed [17:0] sum;

    always @(*) begin

        // Sawtooth
        saw = $signed(phase[23:8]) - 16'sd32768;

        // Square
        if (phase[23])
            square = 16'sd32767;
        else
            square = -16'sd32768;

        // Triangle
        if (!phase[23])
            triangle = $signed(phase[22:7]) - 16'sd32768;
        else
            triangle = $signed(~phase[22:7]) - 16'sd32768;

        sum = 18'sd0;

        // --------------------------------------------------------------------
        // Instrument selection
        //
        // 0 = Sine
        // 1 = Square
        // 2 = Sawtooth
        // 3 = Triangle
        // 4 = Organ
        // 5 = Musical Saw
        // 6 = Plucked String
        // 7 = Tabla
        // --------------------------------------------------------------------

        case (instrument)

            // Sine
            3'd0: begin

                sample = sine1;

            end

            // Square
            3'd1: begin

                sample = square;

            end

            // Sawtooth
            3'd2: begin

                sample = saw;

            end

            // Triangle
            3'd3: begin

                sample = triangle;

            end

            // Organ
            // Fundamental + harmonics
            3'd4: begin

                sum = (sine1 >>> 1) +
                      (sine2 >>> 2) +
                      (sine3 >>> 3) +
                      (sine4 >>> 4);

                sample = sum[15:0];

            end

            // Musical Saw
            3'd5: begin

                sum = (saw >>> 1) +
                      (sine2 >>> 2);

                sample = sum[15:0];

            end

            // Plucked String approximation
            3'd6: begin

                sum = (sine1 >>> 1) +
                      (sine2 >>> 2) +
                      (sine3 >>> 2) +
                      (sine4 >>> 3);

                sample = sum[15:0];

            end

            // Tabla approximation
            3'd7: begin

                sum = (sine2 >>> 1) +
                      (sine3 >>> 2) +
                      (saw >>> 3);

                sample = sum[15:0];

            end

            default: begin

                sample = sine1;

            end

        endcase

    end

endmodule