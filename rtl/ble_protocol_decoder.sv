module ble_protocol_decoder (

    input  wire       clk,
    input  wire       rx_valid,
    input  wire [7:0] rx_byte,

    output reg        note_on_valid,
    output reg        note_off_valid,
    output reg [3:0]  note_index,
    output reg [2:0]  note_octave,

    output reg        instrument_valid,
    output reg [2:0]  instrument_id,

    output reg        octave_valid,
    output reg [2:0]  octave_value

);

    always @(posedge clk) begin

        // Event outputs are pulses.
        note_on_valid    <= 1'b0;
        note_off_valid   <= 1'b0;
        instrument_valid <= 1'b0;
        octave_valid     <= 1'b0;

        if (rx_valid) begin

            // Common note information
            note_index  <= rx_byte[3:0];
            note_octave <= rx_byte[6:4];

            // ------------------------------------------------------------
            // NOTE ON
            //
            // [1][octave][noteIndex]
            // ------------------------------------------------------------
            if (rx_byte[7] == 1'b1) begin

                note_on_valid <= 1'b1;

            end

            // ------------------------------------------------------------
            // INSTRUMENT
            //
            // [0][instrument ID][1100]
            // ------------------------------------------------------------
            else if (rx_byte[3:0] == 4'hC) begin

                instrument_valid <= 1'b1;
                instrument_id    <= rx_byte[6:4];

            end

            // ------------------------------------------------------------
            // OCTAVE
            //
            // [0][octave][1101]
            // ------------------------------------------------------------
            else if (rx_byte[3:0] == 4'hD) begin

                octave_valid <= 1'b1;
                octave_value <= rx_byte[6:4];

            end

            // ------------------------------------------------------------
            // NOTE OFF
            //
            // [0][octave][noteIndex]
            //
            // Note index is only 0..11, so C/D command values 12/13
            // do not conflict with note-off messages.
            // ------------------------------------------------------------
            else if (rx_byte[3:0] <= 4'hB) begin

                note_off_valid <= 1'b1;

            end

        end

    end

endmodule