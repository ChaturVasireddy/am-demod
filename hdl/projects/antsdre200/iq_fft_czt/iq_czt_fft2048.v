`timescale 1ns/1ps

// Pipelined 25-bit complex data by 18-bit Q17 coefficient. Four DSP48E1
// multipliers per instance. Two's-complement rounding ties go toward +inf.
module iq_czt_cmul (
    input wire clk, enable,
    input wire [49:0] sample,
    input wire [35:0] coefficient,
    output reg [49:0] result
);
    wire signed [24:0] a = sample[49:25];
    wire signed [24:0] b = sample[24:0];
    wire signed [17:0] c = coefficient[35:18];
    wire signed [17:0] d = coefficient[17:0];
    (* use_dsp = "yes" *) reg signed [42:0] ac, bd, ad, bc;
    (* use_dsp = "no" *) reg signed [43:0] re, im;

    always @(posedge clk) if (enable) begin
        ac <= a * c;
        bd <= b * d;
        ad <= a * d;
        bc <= b * c;
        re <= ac - bd;
        im <= ad + bc;
        result[49:25] <= re[41:17] + {24'b0, re[16]};
        result[24:0] <= im[41:17] + {24'b0, im[16]};
    end
endmodule

module iq_czt_butterfly (
    input wire clk, enable, dif, scale,
    input wire [49:0] a, b,
    input wire [35:0] twiddle,
    output reg [49:0] y0, y1
);
    function [49:0] combine;
        input [49:0] x, y;
        input subtract, half;
        reg signed [25:0] ar, ai, br, bi, re, im;
        begin
            ar = $signed(x[49:25]);
            ai = $signed(x[24:0]);
            br = $signed(y[49:25]);
            bi = $signed(y[24:0]);
            re = subtract ? ar - br : ar + br;
            im = subtract ? ai - bi : ai + bi;
            // When dividing by two, round half-way values to even.
            combine[49:25] = half ? re[25:1] + {24'b0, &re[1:0]} : re[24:0];
            combine[24:0] = half ? im[25:1] + {24'b0, &im[1:0]} : im[24:0];
        end
    endfunction

    reg [49:0] bypass [0:3];
    reg [49:0] mul_sample;
    reg [35:0] mul_coefficient;
    wire [49:0] rotated;

    iq_czt_cmul rotate (clk, enable, mul_sample, mul_coefficient, rotated);

    always @(posedge clk) if (enable) begin
        bypass[0] <= dif ? combine(a, b, 1'b0, scale) : a;
        mul_sample <= dif ? combine(a, b, 1'b1, scale) : b;
        mul_coefficient <= twiddle;
        bypass[1] <= bypass[0];
        bypass[2] <= bypass[1];
        bypass[3] <= bypass[2];
        y0 <= dif ? bypass[3] : combine(bypass[3], rotated, 1'b0, scale);
        y1 <= dif ? rotated : combine(bypass[3], rotated, 1'b1, scale);
    end
endmodule

// A single in-place 2048-point engine. DIT consumes bit-reversed data, DIF
// emits bit-reversed data. Inverse via conj(FFT(conj(X))), with no scaling.
// Host addresses are logical FFT-memory addresses, before banking.
module iq_czt_fft2048 (
    input wire clk, reset,
    input wire start, mode_dif, mode_unscaled,
    output reg done,
    input wire host_re,
    input wire [9:0] host_read_group,
    (* keep = "true" *) output reg [49:0] host_q0, host_q1,
    input wire host_we, host_write_reversed,
    input wire [9:0] host_write_group,
    input wire [49:0] host_d0, host_d1
);
    reg running, dif, unscaled;
    reg [3:0] stage, pass;
    reg [5:0] batch;
    reg [4:0] select_stage;
    reg [8:0] valid, last;
    wire issue = running && !(|last);
    wire scale = !unscaled && pass < 10;
    // The first forward stage always pairs a loaded value with a pad zero.
    // Coarse DIT reads even/odd addresses. Fine DIF pairs the two frame halves.
    wire pad_b = !unscaled && pass == 0;

    // 32 banks, 64 rows. XOR the row parity into logical bank bit 4.
    // Stages 0..4 take both operands from one row. At later stages the
    // two rows have opposite parity, so each operand uses a different
    // physical bank half even though the logical bank bits are equal.
    reg [5:0] row_a, row_b;
    reg [7:0] twiddle_addr;
    wire [4:0] upper_batch = batch[5:1];
    always @* begin
        row_a = batch;
        row_b = batch;
        twiddle_addr = {4'b0, stage};
        case (stage)
            5: begin
                row_a = {upper_batch, 1'b0};
                row_b = row_a | 6'b000001;
                twiddle_addr = 8'd5 + {7'b0, batch[0]};
            end
            6: begin
                row_a = {upper_batch[4:1], 1'b0, upper_batch[0]};
                row_b = row_a | 6'b000010;
                twiddle_addr = 8'd7 + {6'b0, batch[1:0]};
            end
            7: begin
                row_a = {upper_batch[4:2], 1'b0, upper_batch[1:0]};
                row_b = row_a | 6'b000100;
                twiddle_addr = 8'd11 + {5'b0, batch[2:0]};
            end
            8: begin
                row_a = {upper_batch[4:3], 1'b0, upper_batch[2:0]};
                row_b = row_a | 6'b001000;
                twiddle_addr = 8'd19 + {4'b0, batch[3:0]};
            end
            9: begin
                row_a = {upper_batch[4], 1'b0, upper_batch[3:0]};
                row_b = row_a | 6'b010000;
                twiddle_addr = 8'd35 + {3'b0, batch[4:0]};
            end
            10: begin
                row_a = {1'b0, upper_batch};
                row_b = row_a | 6'b100000;
                twiddle_addr = 8'd67 + {2'b0, batch};
            end
            default: begin end
        endcase
    end

    wire high_a = (stage >= 4) && ((^row_a) ^ ((stage > 4) && batch[0]));
    wire [5:0] row_lo = high_a ? row_b : row_a;
    wire [5:0] row_hi = high_a ? row_a : row_b;
    reg [6:0] high_write_pipe;
    reg [5:0] row_lo_pipe [0:8], row_hi_pipe [0:8];
    reg [3:0] host_select, host_select_d1;
    reg [1:0] host_select_high;
    reg [2:0] host_read_pending;
    wire [3:0] host_rd_bank = host_read_group[3:0] ^ {^host_read_group[9:4], 3'b0};
    wire [3:0] host_wr_bank = host_write_group[3:0] ^ {^host_write_group[9:4], 3'b0};

    // A coarse load writes a pair at bitreverse(2*n) and bitreverse(2*n+1).
    // Their logical addresses differ in bit 10, which changes both the
    // row MSB and the physical bank half. The other host writes are adjacent.
    wire [9:0] reversed_addr;
    genvar bit_index;
    generate
        for (bit_index = 1; bit_index < 10; bit_index = bit_index + 1) begin : reverse_group
            assign reversed_addr[bit_index] = host_write_group[9-bit_index];
        end
    endgenerate
    assign reversed_addr[0] = 1'b0;
    wire reversed_high_a = reversed_addr[4] ^ (^reversed_addr[9:5]);
    wire [5:0] host_row_lo = host_write_reversed ?
        {reversed_high_a, reversed_addr[9:5]} : host_write_group[9:4];
    wire [5:0] host_row_hi = host_write_reversed ?
        {!reversed_high_a, reversed_addr[9:5]} : host_write_group[9:4];
    wire [49:0] reversed_lo_data = reversed_high_a ? host_d1 : host_d0;
    wire [49:0] reversed_hi_data = reversed_high_a ? host_d0 : host_d1;

    wire [49:0] bank_q [0:31];
    wire [49:0] y0 [0:15], y1 [0:15];
    reg [49:0] host_low0 [0:3], host_low1 [0:3];
    wire [575:0] twiddles;
    iq_czt_lane_roms fft_twiddles (clk, issue, twiddle_addr, twiddles);

    // Use static pairs for each stage, with bit 4 exchanged with the
    // butterfly axis at stages 0..3. Later stages pair the bank halves.
    wire [4:0] select_b = select_stage & {5{!pad_b}};
    genvar lane, axis, bank;
    generate
        for (lane = 0; lane < 16; lane = lane + 1) begin : lanes
            // Keep control copies near each lane instead of driving the
            // input muxes and butterfly mode from the controller directly.
            (* keep = "true", max_fanout = 32 *) reg [4:0] read_select, read_select_b;
            (* keep = "true", max_fanout = 32 *) reg lane_dif, lane_scale;
            (* keep = "true", max_fanout = 32 *) reg read_high;
            always @(posedge clk) begin
                read_select <= select_stage;
                read_select_b <= select_b;
                lane_dif <= dif;
                lane_scale <= scale;
                read_high <= high_write_pipe[0];
            end

            wire [49:0] a0 [0:3], b0 [0:3];
            for (axis = 0; axis < 4; axis = axis + 1) begin : pairs
                localparam integer MASK = 1 << axis;
                localparam integer LOW = (lane & ~MASK) | ((lane & MASK) != 0 ? 16 : 0);
                assign a0[axis] = bank_q[LOW] & {50{read_select[axis]}};
                assign b0[axis] = bank_q[LOW | MASK] & {50{read_select_b[axis]}};
            end
            reg [49:0] a, b;
            reg [35:0] twiddle_d1, twiddle;
            always @(posedge clk) if (running) begin
                a <= a0[0] | a0[1] | a0[2] | a0[3] |
                    ((read_high ? bank_q[lane+16] : bank_q[lane]) & {50{read_select[4]}});
                b <= b0[0] | b0[1] | b0[2] | b0[3] |
                    ((read_high ? bank_q[lane] : bank_q[lane+16]) & {50{read_select_b[4]}});
                twiddle_d1 <= twiddles[36*lane +: 36];
                twiddle <= twiddle_d1;
            end
            iq_czt_butterfly butterfly (clk, running, lane_dif, lane_scale, a, b, twiddle,
                                        y0[lane], y1[lane]);
        end
        for (bank = 0; bank < 32; bank = bank + 1) begin : banks
            // Decode the bank-half swap one clock before writing fft_d.
            // Each registered select only drives this bank's data mux.
            wire use_y1 = (bank >= 16) ^ high_write_pipe[6];
            (* keep = "true", max_fanout = 32 *) reg [5:0] write_select;
            always @(posedge clk)
                write_select <= {select_stage[4] && use_y1, select_stage[4] && !use_y1,
                                 select_stage[3:0]};

            wire [49:0] permuted [0:3];
            for (axis = 0; axis < 4; axis = axis + 1) begin : writes
                localparam integer MASK = 1 << axis;
                localparam integer LANE = (bank & (15 ^ MASK)) | (bank >= 16 ? MASK : 0);
                assign permuted[axis] =
                    ((bank & MASK) != 0 ? y1[LANE] : y0[LANE]) & {50{write_select[axis]}};
            end
            reg [49:0] fft_d;
            always @(posedge clk) if (running) begin
                fft_d <= permuted[0] | permuted[1] | permuted[2] | permuted[3] |
                    (y0[bank % 16] & {50{write_select[4]}}) |
                    (y1[bank % 16] & {50{write_select[5]}});
            end

            wire host_hit = host_we && (host_write_reversed ?
                reversed_addr[3:0] == bank % 16 : host_wr_bank == bank/2);
            wire [5:0] waddr = valid[8] ? (bank >= 16 ? row_hi_pipe[8] : row_lo_pipe[8]) :
                (bank >= 16 ? host_row_hi : host_row_lo);
            wire [49:0] host_data = host_write_reversed ?
                (bank >= 16 ? reversed_hi_data : reversed_lo_data) : (bank % 2 ? host_d1 : host_d0);
            wire [49:0] wdata = valid[8] ? fft_d : host_data;
            wire [5:0] raddr = running ? (bank >= 16 ? row_hi : row_lo) : host_read_group[9:4];
            wire read_en = issue || (host_re && host_rd_bank == bank/2);

            // Each stage visits each bank row once and drains before advancing.
            // The host kernel pass also reads each address before writing it.
            (* ram_style = "block", rw_addr_collision = "no" *) reg [49:0] mem [0:63];
            reg [49:0] q, q_pipe;
            always @(posedge clk) begin
                if (valid[8] || host_hit) mem[waddr] <= wdata;
                if (read_en) q <= mem[raddr];
                // Register the RAM output before the wide read muxes.
                q_pipe <= q;
            end
            assign bank_q[bank] = q_pipe;
        end

        // Split each 16:1 host mux into two registered 4:1 stages.
        for (bank = 0; bank < 4; bank = bank + 1) begin : host_mux
            localparam [1:0] GROUP = bank;
            always @(posedge clk) if (host_read_pending[1]) begin
                host_low0[bank] <= bank_q[{GROUP, host_select_d1[1:0], 1'b0}];
                host_low1[bank] <= bank_q[{GROUP, host_select_d1[1:0], 1'b1}];
            end
        end
    endgenerate

    // Register the bank selection before the magnitude and kernel DSP paths.
    always @(posedge clk) begin
        host_read_pending <= reset ? 3'b0 : {host_read_pending[1:0], host_re};
        if (host_re) host_select <= host_rd_bank;
        if (host_read_pending[0]) host_select_d1 <= host_select;
        if (host_read_pending[1]) host_select_high <= host_select_d1[3:2];
        if (host_read_pending[2]) begin
            host_q0 <= host_low0[host_select_high];
            host_q1 <= host_low1[host_select_high];
        end
    end
    wire [3:0] next_stage = dif ? stage - 1'b1 : stage + 1'b1;

    integer p;
    always @(posedge clk) begin
        if (reset) begin
            running <= 0;
            done <= 0;
            valid <= 0;
            last <= 0;
            dif <= 0;
            unscaled <= 0;
            stage <= 0;
            pass <= 0;
            batch <= 0;
            select_stage <= 5'b00001;
        end else begin
            done <= 0;
            valid <= {valid[7:0], issue};
            last <= {last[7:0], issue && batch == 6'd63};
            if (start) begin
                running <= 1;
                dif <= mode_dif;
                unscaled <= mode_unscaled;
                stage <= mode_dif ? 4'd10 : 4'd0;
                select_stage <= mode_dif ? 5'b10000 : 5'b00001;
                pass <= 0;
                batch <= 0;
            end else if (issue) begin
                batch <= batch + 1'b1;
            end else if (last[8]) begin
                if (pass == 10) begin
                    running <= 0;
                    done <= 1;
                end else begin
                    stage <= next_stage;
                    select_stage <= next_stage >= 4 ? 5'b10000 : (5'b00001 << next_stage);
                    pass <= pass + 1'b1;
                end
            end
        end
        high_write_pipe <= {high_write_pipe[5:0], high_a};
        row_lo_pipe[0] <= row_lo;
        row_hi_pipe[0] <= row_hi;
        for (p = 1; p < 9; p = p + 1) begin
            row_lo_pipe[p] <= row_lo_pipe[p-1];
            row_hi_pipe[p] <= row_hi_pipe[p-1];
        end
    end
endmodule
