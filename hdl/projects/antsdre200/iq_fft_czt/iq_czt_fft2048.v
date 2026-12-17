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
    input wire clear_we,
    input wire [4:0] clear_row,
    input wire sample_we,
    input wire [10:0] sample_addr,
    input wire [49:0] sample_data,
    input wire host_re,
    input wire [9:0] host_read_group,
    output wire [49:0] host_q0, host_q1,
    input wire host_we,
    input wire [9:0] host_write_group,
    input wire [49:0] host_d0, host_d1
);
    reg running, dif, unscaled;
    reg [3:0] stage, pass;
    reg [4:0] batch;
    reg [5:0] select_stage;
    reg [7:0] valid, last;
    wire issue = running && !(|last);
    wire scale = !unscaled && pass < 10;

    // The low six logical bits select the bank, except logical bit 5 XORs
    // the row parity. Stages 0..5 use one row across all 64 banks. Stages
    // 6..10 pair two rows of opposite parity using opposite bank halves.
    reg [4:0] row_a, row_b;
    reg [6:0] twiddle_addr;
    wire [4:0] upper_batch = {1'b0, batch[4:1]};
    always @* begin
        row_a = batch;
        row_b = batch;
        twiddle_addr = {3'b000, stage};
        case (stage)
            6: begin
                row_a = {upper_batch[3:0], 1'b0};
                row_b = row_a | 5'b00001;
                twiddle_addr = 7'd6 + {6'b0, batch[0]};
            end
            7: begin
                row_a = {upper_batch[3:1], 1'b0, upper_batch[0]};
                row_b = row_a | 5'b00010;
                twiddle_addr = 7'd8 + {5'b0, batch[1:0]};
            end
            8: begin
                row_a = {upper_batch[3:2], 1'b0, upper_batch[1:0]};
                row_b = row_a | 5'b00100;
                twiddle_addr = 7'd12 + {4'b0, batch[2:0]};
            end
            9: begin
                row_a = {upper_batch[3], 1'b0, upper_batch[2:0]};
                row_b = row_a | 5'b01000;
                twiddle_addr = 7'd20 + {3'b0, batch[3:0]};
            end
            10: begin
                row_a = upper_batch;
                row_b = row_a | 5'b10000;
                twiddle_addr = 7'd36 + {2'b0, batch};
            end
            default: begin end
        endcase
    end

    wire high_a = (stage >= 5) && ((^row_a) ^ ((stage > 5) && batch[0]));
    wire [4:0] row_lo = high_a ? row_b : row_a;
    wire [4:0] row_hi = high_a ? row_a : row_b;
    reg [7:0] high_pipe;
    reg [4:0] row_lo_pipe [0:7], row_hi_pipe [0:7];
    reg [4:0] host_select;
    wire [5:0] sample_bank = sample_addr[5:0] ^ {^sample_addr[10:6], 5'b0};
    wire [4:0] host_rd_bank = host_read_group[4:0] ^ {^host_read_group[9:5], 4'b0};
    wire [4:0] host_wr_bank = host_write_group[4:0] ^ {^host_write_group[9:5], 4'b0};

    wire [49:0] bank_q [0:63];
    wire [49:0] y0 [0:31], y1 [0:31];
    wire [1151:0] twiddles;
    iq_czt_lane_roms fft_twiddles (clk, issue, twiddle_addr, twiddles);

    // Each lane's two banks are static for a given stage. Swap logical
    // bit 5 with the axis bit at stages 0..4 to select the pair.
    genvar lane, axis, bank;
    generate
        for (lane = 0; lane < 32; lane = lane + 1) begin : lanes
            wire [49:0] a0 [0:4], b0 [0:4];
            for (axis = 0; axis < 5; axis = axis + 1) begin : pairs
                localparam integer MASK = 1 << axis;
                localparam integer LOW = (lane & ~MASK) | ((lane & MASK) != 0 ? 32 : 0);
                assign a0[axis] = bank_q[LOW] & {50{select_stage[axis]}};
                assign b0[axis] = bank_q[LOW | MASK] & {50{select_stage[axis]}};
            end
            reg [49:0] a, b;
            reg [35:0] twiddle;
            always @(posedge clk) if (running) begin
                a <= a0[0] | a0[1] | a0[2] | a0[3] | a0[4] |
                    ((high_pipe[0] ? bank_q[lane+32] : bank_q[lane]) & {50{select_stage[5]}});
                b <= b0[0] | b0[1] | b0[2] | b0[3] | b0[4] |
                    ((high_pipe[0] ? bank_q[lane] : bank_q[lane+32]) & {50{select_stage[5]}});
                twiddle <= twiddles[36*lane +: 36];
            end
            iq_czt_butterfly butterfly (clk, running, dif, scale, a, b, twiddle, y0[lane], y1[lane]);
        end
        for (bank = 0; bank < 64; bank = bank + 1) begin : banks
            wire [49:0] permuted [0:4];
            for (axis = 0; axis < 5; axis = axis + 1) begin : writes
                localparam integer MASK = 1 << axis;
                localparam integer LANE = (bank & (31 ^ MASK)) | (bank >= 32 ? MASK : 0);
                assign permuted[axis] =
                    ((bank & MASK) != 0 ? y1[LANE] : y0[LANE]) & {50{select_stage[axis]}};
            end
            reg [49:0] fft_d;
            always @(posedge clk) if (running) begin
                fft_d <= permuted[0] | permuted[1] | permuted[2] | permuted[3] | permuted[4] |
                    (((bank >= 32) ^ high_pipe[6] ? y1[bank % 32] : y0[bank % 32]) &
                     {50{select_stage[5]}});
            end

            wire sample_hit = sample_we && sample_bank == bank;
            wire host_hit = host_we && host_wr_bank == bank/2;
            wire write_en = valid[7] || clear_we || sample_hit || host_hit;
            wire [4:0] waddr = valid[7] ? (bank >= 32 ? row_hi_pipe[7] : row_lo_pipe[7]) :
                clear_we ? clear_row : sample_hit ? sample_addr[10:6] : host_write_group[9:5];
            wire [49:0] wdata = valid[7] ? fft_d : clear_we ? 50'b0 :
                sample_hit ? sample_data : bank % 2 ? host_d1 : host_d0;
            wire [4:0] raddr = running ? (bank >= 32 ? row_hi : row_lo) : host_read_group[9:5];

            (* ram_style = "distributed" *) reg [49:0] mem [0:31];
            reg [49:0] q;
            always @(posedge clk) begin
                if (write_en) mem[waddr] <= wdata;
                if (issue || host_re) q <= mem[raddr];
            end
            assign bank_q[bank] = q;
        end
    endgenerate

    assign host_q0 = bank_q[{host_select, 1'b0}];
    assign host_q1 = bank_q[{host_select, 1'b1}];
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
            select_stage <= 6'b000001;
        end else begin
            done <= 0;
            valid <= {valid[6:0], issue};
            last <= {last[6:0], issue && batch == 31};
            if (host_re) host_select <= host_rd_bank;
            if (start) begin
                running <= 1;
                dif <= mode_dif;
                unscaled <= mode_unscaled;
                stage <= mode_dif ? 4'd10 : 4'd0;
                select_stage <= mode_dif ? 6'b100000 : 6'b000001;
                pass <= 0;
                batch <= 0;
            end else if (issue) begin
                batch <= batch + 1'b1;
            end else if (last[7]) begin
                if (pass == 10) begin
                    running <= 0;
                    done <= 1;
                end else begin
                    stage <= next_stage;
                    select_stage <= next_stage >= 5 ? 6'b100000 : (6'b000001 << next_stage);
                    pass <= pass + 1'b1;
                end
            end
        end
        high_pipe <= {high_pipe[6:0], high_a};
        row_lo_pipe[0] <= row_lo;
        row_hi_pipe[0] <= row_hi;
        for (p = 1; p < 8; p = p + 1) begin
            row_lo_pipe[p] <= row_lo_pipe[p-1];
            row_hi_pipe[p] <= row_hi_pipe[p-1];
        end
    end
endmodule
