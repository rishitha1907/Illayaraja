module i2s_tx (

    input  wire       clk,
    input  wire signed [15:0] sample_in,

    output wire       i2s_bck,
    output wire       i2s_lck,
    output reg        i2s_din,

    output reg        sample_tick

);

    // ------------------------------------------------------------------------
    // 50 MHz FPGA clock
    //
    // Desired BCLK:
    //
    // 48 kHz sample rate
    // x 64 clocks/sample
    // = 3.072 MHz BCLK
    //
    // NCO generates approximately 3.072 MHz from 50 MHz.
    // ------------------------------------------------------------------------

    localparam [31:0] BCLK_INC = 32'd263882791;

    reg [31:0] bclk_accum = 32'd0;
    reg        bclk_prev  = 1'b0;

    // 0 to 63 = 64 BCLKs per stereo frame
    reg [5:0] bit_count = 6'd0;

    reg signed [15:0] left_sample  = 16'sd0;
    reg signed [15:0] right_sample = 16'sd0;

    // ------------------------------------------------------------------------
    // BCLK
    // ------------------------------------------------------------------------

    assign i2s_bck = bclk_accum[31];

    // ------------------------------------------------------------------------
    // LRCK
    //
    // 0 = left
    // 1 = right
    // ------------------------------------------------------------------------

    assign i2s_lck = bit_count[5];

    wire bclk_rise =
        (~bclk_prev) & bclk_accum[31];

    wire bclk_fall =
        bclk_prev & (~bclk_accum[31]);

    // ------------------------------------------------------------------------
    // I2S state machine
    // ------------------------------------------------------------------------

    always @(posedge clk) begin

        bclk_accum <= bclk_accum + BCLK_INC;

        bclk_prev <= bclk_accum[31];

        // Default: no new audio sample this clock.
        sample_tick <= 1'b0;

        // ------------------------------------------------------------
        // Data changes on BCLK falling edge.
        //
        // PCM5102A samples DIN on BCLK rising edge.
        // ------------------------------------------------------------

        if (bclk_fall) begin

            // --------------------------------------------------------
            // End of 64-bit stereo frame
            // --------------------------------------------------------

            if (bit_count == 6'd63) begin

                bit_count <= 6'd0;

                // Mono signal sent to both channels.
                left_sample  <= sample_in;
                right_sample <= sample_in;

                sample_tick <= 1'b1;

                // I2S one-bit delay
                i2s_din <= 1'b0;

            end

            else begin

                bit_count <= bit_count + 1'b1;

                case (bit_count + 1'b1)

                    // ------------------------------------------------
                    // Left channel
                    // ------------------------------------------------

                    6'd1:
                        i2s_din <= left_sample[15];

                    6'd2:
                        i2s_din <= left_sample[14];

                    6'd3:
                        i2s_din <= left_sample[13];

                    6'd4:
                        i2s_din <= left_sample[12];

                    6'd5:
                        i2s_din <= left_sample[11];

                    6'd6:
                        i2s_din <= left_sample[10];

                    6'd7:
                        i2s_din <= left_sample[9];

                    6'd8:
                        i2s_din <= left_sample[8];

                    6'd9:
                        i2s_din <= left_sample[7];

                    6'd10:
                        i2s_din <= left_sample[6];

                    6'd11:
                        i2s_din <= left_sample[5];

                    6'd12:
                        i2s_din <= left_sample[4];

                    6'd13:
                        i2s_din <= left_sample[3];

                    6'd14:
                        i2s_din <= left_sample[2];

                    6'd15:
                        i2s_din <= left_sample[1];

                    6'd16:
                        i2s_din <= left_sample[0];

                    // ------------------------------------------------
                    // Left-channel padding
                    // ------------------------------------------------

                    6'd17,
                    6'd18,
                    6'd19,
                    6'd20,
                    6'd21,
                    6'd22,
                    6'd23,
                    6'd24,
                    6'd25,
                    6'd26,
                    6'd27,
                    6'd28,
                    6'd29,
                    6'd30,
                    6'd31,
                    6'd32:

                        i2s_din <= 1'b0;

                    // ------------------------------------------------
                    // Right channel
                    // ------------------------------------------------

                    6'd33:
                        i2s_din <= right_sample[15];

                    6'd34:
                        i2s_din <= right_sample[14];

                    6'd35:
                        i2s_din <= right_sample[13];

                    6'd36:
                        i2s_din <= right_sample[12];

                    6'd37:
                        i2s_din <= right_sample[11];

                    6'd38:
                        i2s_din <= right_sample[10];

                    6'd39:
                        i2s_din <= right_sample[9];

                    6'd40:
                        i2s_din <= right_sample[8];

                    6'd41:
                        i2s_din <= right_sample[7];

                    6'd42:
                        i2s_din <= right_sample[6];

                    6'd43:
                        i2s_din <= right_sample[5];

                    6'd44:
                        i2s_din <= right_sample[4];

                    6'd45:
                        i2s_din <= right_sample[3];

                    6'd46:
                        i2s_din <= right_sample[2];

                    6'd47:
                        i2s_din <= right_sample[1];

                    6'd48:
                        i2s_din <= right_sample[0];

                    // ------------------------------------------------
                    // Right-channel padding
                    // ------------------------------------------------

                    default:
                        i2s_din <= 1'b0;

                endcase

            end

        end

    end

endmodule