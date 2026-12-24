module ble_byte_display (
    input  wire       clk,
    input  wire       bt_rxd,

    output wire [6:0] seg,
    output wire [3:0] digit_sel,

    output wire [7:0] rx_byte,
    output wire       rx_valid
);

    // ------------------------------------------------------------------------
    // Bluetooth UART receiver
    // ------------------------------------------------------------------------
    uart_rx #(
        .CLK_FREQ  (50_000_000),
        .BAUD_RATE (9600)
    ) u_uart_rx (
        .clk        (clk),
        .rst        (1'b0),
        .rx         (bt_rxd),
        .data_out   (rx_byte),
        .data_valid (rx_valid)
    );

    // ------------------------------------------------------------------------
    // Latch most recently received BLE byte
    // ------------------------------------------------------------------------
    reg [7:0] latched_byte = 8'h00;

    always @(posedge clk) begin
        if (rx_valid)
            latched_byte <= rx_byte;
    end

    // ------------------------------------------------------------------------
    // 7-segment refresh
    // ------------------------------------------------------------------------
    reg [15:0] refresh_counter = 16'd0;

    always @(posedge clk)
        refresh_counter <= refresh_counter + 1'b1;

    wire [1:0] digit_scan = refresh_counter[15:14];

    reg [3:0] nibble_to_show;
    reg       blank_this_digit;
    reg [3:0] digit_sel_r;

    always @(*) begin

        case (digit_scan)

            2'd0: begin
                digit_sel_r      = 4'b1110;
                nibble_to_show   = latched_byte[3:0];
                blank_this_digit = 1'b0;
            end

            2'd1: begin
                digit_sel_r      = 4'b1101;
                nibble_to_show   = latched_byte[7:4];
                blank_this_digit = 1'b0;
            end

            2'd2: begin
                digit_sel_r      = 4'b1011;
                nibble_to_show   = 4'h0;
                blank_this_digit = 1'b1;
            end

            default: begin
                digit_sel_r      = 4'b0111;
                nibble_to_show   = 4'h0;
                blank_this_digit = 1'b1;
            end

        endcase

    end

    assign digit_sel = digit_sel_r;

    // ------------------------------------------------------------------------
    // 7-segment decoder
    // Active LOW
    // ------------------------------------------------------------------------
    reg [6:0] seg_r;

    always @(*) begin

        if (blank_this_digit) begin

            seg_r = 7'b1111111;

        end
        else begin

            case (nibble_to_show)

                4'h0: seg_r = 7'b1000000;
                4'h1: seg_r = 7'b1111001;
                4'h2: seg_r = 7'b0100100;
                4'h3: seg_r = 7'b0110000;
                4'h4: seg_r = 7'b0011001;
                4'h5: seg_r = 7'b0010010;
                4'h6: seg_r = 7'b0000010;
                4'h7: seg_r = 7'b1111000;
                4'h8: seg_r = 7'b0000000;
                4'h9: seg_r = 7'b0010000;
                4'hA: seg_r = 7'b0001000;
                4'hB: seg_r = 7'b0000011;
                4'hC: seg_r = 7'b1000110;
                4'hD: seg_r = 7'b0100001;
                4'hE: seg_r = 7'b0000110;
                4'hF: seg_r = 7'b0001110;

                default:
                    seg_r = 7'b1111111;

            endcase

        end

    end

    assign seg = seg_r;

endmodule


// ============================================================================
// UART RECEIVER
// 50 MHz FPGA clock
// 9600 baud
// 8 data bits
// ============================================================================

module uart_rx #(
    parameter integer CLK_FREQ  = 50_000_000,
    parameter integer BAUD_RATE = 9600
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       rx,

    output reg  [7:0] data_out,
    output reg        data_valid
);

    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;

    localparam [1:0] IDLE  = 2'd0;
    localparam [1:0] START = 2'd1;
    localparam [1:0] DATA  = 2'd2;
    localparam [1:0] STOP  = 2'd3;

    reg [1:0] state = IDLE;

    reg [15:0] clk_count = 16'd0;
    reg [2:0]  bit_index = 3'd0;

    reg [7:0] shift_reg = 8'd0;

    reg rx_sync0 = 1'b1;
    reg rx_sync1 = 1'b1;

    // Synchronize Bluetooth RX input
    always @(posedge clk) begin

        rx_sync0 <= rx;
        rx_sync1 <= rx_sync0;

    end

    // UART state machine
    always @(posedge clk or posedge rst) begin

        if (rst) begin

            state      <= IDLE;
            clk_count  <= 16'd0;
            bit_index  <= 3'd0;
            shift_reg  <= 8'd0;
            data_out   <= 8'd0;
            data_valid <= 1'b0;

        end
        else begin

            data_valid <= 1'b0;

            case (state)

                // ------------------------------------------------------------
                // Wait for start bit
                // ------------------------------------------------------------
                IDLE: begin

                    clk_count <= 16'd0;
                    bit_index <= 3'd0;

                    if (rx_sync1 == 1'b0)
                        state <= START;

                end

                // ------------------------------------------------------------
                // Verify start bit at its center
                // ------------------------------------------------------------
                START: begin

                    if (clk_count == (CLKS_PER_BIT / 2)) begin

                        if (rx_sync1 == 1'b0) begin

                            clk_count <= 16'd0;
                            state     <= DATA;

                        end
                        else begin

                            state <= IDLE;

                        end

                    end
                    else begin

                        clk_count <= clk_count + 1'b1;

                    end

                end

                // ------------------------------------------------------------
                // Receive 8 data bits
                // ------------------------------------------------------------
                DATA: begin

                    if (clk_count < CLKS_PER_BIT - 1) begin

                        clk_count <= clk_count + 1'b1;

                    end
                    else begin

                        clk_count <= 16'd0;

                        shift_reg[bit_index] <= rx_sync1;

                        if (bit_index < 3'd7) begin

                            bit_index <= bit_index + 1'b1;

                        end
                        else begin

                            bit_index <= 3'd0;
                            state     <= STOP;

                        end

                    end

                end

                // ------------------------------------------------------------
                // Stop bit
                // ------------------------------------------------------------
                STOP: begin

                    if (clk_count < CLKS_PER_BIT - 1) begin

                        clk_count <= clk_count + 1'b1;

                    end
                    else begin

                        clk_count  <= 16'd0;
                        data_out   <= shift_reg;
                        data_valid <= 1'b1;
                        state      <= IDLE;

                    end

                end

                default:
                    state <= IDLE;

            endcase

        end

    end

endmodule