`timescale 1ns/1ps

// Unit-circle CZT evaluated directly at 2000 equally spaced frequencies.
// Each DMA request captures one contiguous RX1 window at 4 MS/s.
// Bin k is the normalized sum at 474010 Hz + k * 50000 Hz / 1999.
module adc_czt (
    (* X_INTERFACE_IGNORE = "true" *)
    input wire clk,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire reset,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire dma_request,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire fifo_overflow,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire sample_valid,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire [15:0] sample_i,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire [15:0] sample_q,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire bin_valid,
    (* X_INTERFACE_IGNORE = "true" *)
    output reg packed_frame_start,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_0,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_1,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_2,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_3
);
    localparam integer CENTER_FREQ_HZ = 499010;
    localparam integer BANDWIDTH_HZ = 50000;
    localparam integer SAMPLE_RATE_HZ = 4000000;
    localparam integer FRAME_SIZE = 2000;
    localparam integer LANES = 4;
    localparam integer GROUPS = FRAME_SIZE / LANES;
    localparam integer ACC_WIDTH = 43;

    // Unsigned turns modulo 2^48. Round the start and bin-spacing constants.
    localparam [79:0] TURN = 80'd1 << 48;
    localparam integer START_FREQ_HZ = CENTER_FREQ_HZ - BANDWIDTH_HZ / 2;
    localparam [63:0] BIN_DENOMINATOR = 64'd1 * SAMPLE_RATE_HZ * (FRAME_SIZE - 1);
    localparam [47:0] START_STEP =
        (TURN * START_FREQ_HZ + SAMPLE_RATE_HZ / 2) / SAMPLE_RATE_HZ;
    localparam [47:0] BIN_STEP =
        (TURN * BANDWIDTH_HZ + BIN_DENOMINATOR / 2) / BIN_DENOMINATOR;
    localparam [47:0] ROM_ROUND = 48'd1 << 35;

    localparam [2:0] CAPTURE = 0, START_BIN = 1, MAC = 2, DIVIDE = 3,
                     EMIT = 4, WAIT_PACK = 5, CHECK_WRITE = 6;

    reg [2:0] state;
    reg [10:0] capture_index, bin_index;
    reg [8:0] group_index;
    reg issue, read_valid, product_valid;
    reg read_last, product_last;
    reg [47:0] step;

    reg signed [ACC_WIDTH-1:0] acc_re, acc_im;
    wire signed [32:0] lane_re [0:LANES-1];
    wire signed [32:0] lane_im [0:LANES-1];
    wire signed [ACC_WIDTH-1:0] sum_re =
        lane_re[0] + lane_re[1] + lane_re[2] + lane_re[3];
    wire signed [ACC_WIDTH-1:0] sum_im =
        lane_im[0] + lane_im[1] + lane_im[2] + lane_im[3];
    wire signed [ACC_WIDTH-1:0] total_re = acc_re + sum_re;
    wire signed [ACC_WIDTH-1:0] total_im = acc_im + sum_im;

    reg [ACC_WIDTH-1:0] quotient_re, quotient_im;
    reg [10:0] remainder_re, remainder_im;
    wire [11:0] trial_re = {remainder_re, quotient_re[ACC_WIDTH-1]};
    wire [11:0] trial_im = {remainder_im, quotient_im[ACC_WIDTH-1]};
    wire take_re = trial_re >= FRAME_SIZE;
    wire take_im = trial_im >= FRAME_SIZE;
    reg negative_re, negative_im;
    reg [5:0] divide_left;
    wire [31:0] result_re = negative_re ? -quotient_re[31:0] : quotient_re[31:0];
    wire [31:0] result_im = negative_im ? -quotient_im[31:0] : quotient_im[31:0];

    // Packer lane 0 occupies the least significant halfword of the DMA beat.
    // Each signed component has 15 fractional bits.
    assign {fifo_wr_data_3, fifo_wr_data_2, fifo_wr_data_1, fifo_wr_data_0} =
        {result_im, result_re};
    assign bin_valid = !reset && dma_request && state == EMIT;
    // Match the one-cycle register latency of the four-channel packer.
    always @(posedge clk)
        packed_frame_start <= bin_valid && bin_index == 0;

    genvar lane;
    generate for (lane = 0; lane < LANES; lane = lane + 1) begin : mac_lane
        (* ram_style = "block" *) reg [31:0] samples [0:GROUPS-1];
        // Words contain round(32767*cos(theta)) and round(32767*sin(theta)).
        (* rom_style = "block" *) reg [31:0] twiddle [0:4095];
        initial $readmemh("adc_czt_twiddle.mem", twiddle);

        reg [47:0] phase;
        reg [31:0] iq, cs;
        wire signed [15:0] i = iq[31:16];
        wire signed [15:0] q = iq[15:0];
        wire signed [15:0] c = cs[31:16];
        wire signed [15:0] s = cs[15:0];
        reg signed [31:0] i_cos, q_sin, q_cos, i_sin;

        always @(posedge clk) begin
            if (!reset && dma_request && state == CAPTURE &&
                sample_valid && capture_index[1:0] == lane)
                samples[capture_index[10:2]] <= {sample_i, sample_q};

            if (state == START_BIN)
                phase <= ROM_ROUND + lane * step;
            else if (issue)
                phase <= phase + (step << 2);

            if (issue) begin
                iq <= samples[group_index];
                cs <= twiddle[phase[47:36]];
            end

            if (read_valid) begin
                i_cos <= i * c;
                q_sin <= q * s;
                q_cos <= q * c;
                i_sin <= i * s;
            end
        end

        // Multiply I+jQ by cos(theta)-j*sin(theta).
        assign lane_re[lane] = i_cos + q_sin;
        assign lane_im[lane] = q_cos - i_sin;
    end endgenerate

    always @(posedge clk) begin
        if (reset || !dma_request) begin
            state <= CAPTURE;
            capture_index <= 0;
            issue <= 0;
            read_valid <= 0;
            product_valid <= 0;
        end else begin
            read_valid <= issue;
            product_valid <= read_valid;
            read_last <= group_index == GROUPS - 1;
            product_last <= read_last;

            case (state)
                CAPTURE: if (sample_valid) begin
                    if (capture_index == FRAME_SIZE - 1) begin
                        capture_index <= 0;
                        bin_index <= 0;
                        step <= START_STEP;
                        state <= START_BIN;
                    end else begin
                        capture_index <= capture_index + 1'b1;
                    end
                end

                START_BIN: begin
                    group_index <= 0;
                    acc_re <= 0;
                    acc_im <= 0;
                    issue <= 1;
                    state <= MAC;
                end

                MAC: begin
                    if (issue) begin
                        if (group_index == GROUPS - 1)
                            issue <= 0;
                        else
                            group_index <= group_index + 1'b1;
                    end

                    if (product_valid) begin
                        acc_re <= total_re;
                        acc_im <= total_im;
                        if (product_last) begin
                            negative_re <= total_re[ACC_WIDTH-1];
                            negative_im <= total_im[ACC_WIDTH-1];
                            quotient_re <= total_re[ACC_WIDTH-1] ? -total_re : total_re;
                            quotient_im <= total_im[ACC_WIDTH-1] ? -total_im : total_im;
                            remainder_re <= 0;
                            remainder_im <= 0;
                            divide_left <= ACC_WIDTH;
                            state <= DIVIDE;
                        end
                    end
                end

                // Restoring division by the frame size, truncated toward zero.
                DIVIDE: begin
                    quotient_re <= {quotient_re[ACC_WIDTH-2:0], take_re};
                    quotient_im <= {quotient_im[ACC_WIDTH-2:0], take_im};
                    remainder_re <= take_re ? trial_re - FRAME_SIZE : trial_re;
                    remainder_im <= take_im ? trial_im - FRAME_SIZE : trial_im;
                    divide_left <= divide_left - 1'b1;
                    if (divide_left == 1)
                        state <= EMIT;
                end

                // The packer registers the beat, then the DMA registers overflow.
                EMIT: state <= WAIT_PACK;
                WAIT_PACK: state <= CHECK_WRITE;
                CHECK_WRITE: begin
                    if (fifo_overflow) begin
                        state <= EMIT;
                    end else if (bin_index == FRAME_SIZE - 1) begin
                        state <= CAPTURE;
                    end else begin
                        bin_index <= bin_index + 1'b1;
                        step <= step + BIN_STEP;
                        state <= START_BIN;
                    end
                end

                default: state <= CAPTURE;
            endcase
        end
    end
endmodule
