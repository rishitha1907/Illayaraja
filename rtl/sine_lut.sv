module sine_lut (

    input  wire [23:0] phase,

    output reg signed [15:0] sine_out

);

    function signed [15:0] quarter_sine;

        input [3:0] index;

        begin

            case (index)

                4'd0:
                    quarter_sine = 16'sd0;

                4'd1:
                    quarter_sine = 16'sd3212;

                4'd2:
                    quarter_sine = 16'sd6393;

                4'd3:
                    quarter_sine = 16'sd9512;

                4'd4:
                    quarter_sine = 16'sd12539;

                4'd5:
                    quarter_sine = 16'sd15446;

                4'd6:
                    quarter_sine = 16'sd18204;

                4'd7:
                    quarter_sine = 16'sd20787;

                4'd8:
                    quarter_sine = 16'sd23170;

                4'd9:
                    quarter_sine = 16'sd25329;

                4'd10:
                    quarter_sine = 16'sd27245;

                4'd11:
                    quarter_sine = 16'sd28898;

                4'd12:
                    quarter_sine = 16'sd30273;

                4'd13:
                    quarter_sine = 16'sd31356;

                4'd14:
                    quarter_sine = 16'sd32137;

                4'd15:
                    quarter_sine = 16'sd32609;

                default:
                    quarter_sine = 16'sd0;

            endcase

        end

    endfunction

    reg [1:0] quadrant;
    reg [3:0] index;
    reg signed [15:0] magnitude;

    always @(*) begin

        quadrant  = phase[23:22];
        index     = phase[21:18];
        magnitude = 16'sd0;
        sine_out  = 16'sd0;

        case (quadrant)

            2'b00: begin

                magnitude = quarter_sine(index);
                sine_out  = magnitude;

            end

            2'b01: begin

                magnitude = quarter_sine(4'd15 - index);
                sine_out  = magnitude;

            end

            2'b10: begin

                magnitude = quarter_sine(index);
                sine_out  = -magnitude;

            end

            2'b11: begin

                magnitude = quarter_sine(4'd15 - index);
                sine_out  = -magnitude;

            end

            default:
                sine_out = 16'sd0;

        endcase

    end

endmodule