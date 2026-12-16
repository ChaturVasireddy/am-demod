`timescale 1ns/1ps

// Block pipeline for a 1024-input, 1024-output unit-circle Bluestein CZT.
// Input samples are accepted during CAPTURE only. Samples arriving during
// processing or output stalls are skipped. RX2 is unused. Output components
// are normalized by 1024 and packed as signed Q15 real then imaginary.
// The stream carries no bin index or frame marker.
module adc_czt (
    (* X_INTERFACE_IGNORE = "true" *)
    input wire clk,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire reset,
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
    output wire pack_enable,
    (* X_INTERFACE_IGNORE = "true" *)
    output reg acquisition_busy,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_0,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_1,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_2,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire [15:0] fifo_wr_data_3
);
    // Regenerate the .mem files with generate_czt_coefficients.py after edits.
    localparam integer CENTER_FREQ_HZ = 499010;
    localparam integer BANDWIDTH_HZ = 50000;
    localparam integer SAMPLE_RATE_HZ = 4000000;
    localparam integer FRAME_SIZE = 1024;
    localparam integer FFT_SIZE = 2048;
    localparam integer WIDTH = 48;

    // Data and coefficients use 20 fractional bits internally.
    // FFT and IFFT each divide by 2048. The final factor 2 gives CZT / 1024.
    localparam CAPTURE = 0, PAD = 1, PROCESS = 2;
    reg [1:0] state;
    reg [10:0] input_index;
    wire input_accept;
    wire pre_valid;
    wire signed [WIDTH-1:0] pre_re, pre_im;
    reg signed [WIDTH-1:0] input_re, input_im;
    reg [63:0] pre_coefficient;
    reg input_valid;

    (* rom_style = "block" *) reg [63:0] pre_rom [0:FRAME_SIZE-1];
    (* rom_style = "block" *) reg [63:0] kernel_rom [0:FFT_SIZE-1];
    (* rom_style = "block" *) reg [63:0] post_rom [0:FRAME_SIZE-1];
    initial begin
        $readmemh("adc_czt_pre.mem", pre_rom);
        $readmemh("adc_czt_kernel.mem", kernel_rom);
        $readmemh("adc_czt_post.mem", post_rom);
    end

    assign input_accept = !reset &&
        ((state == CAPTURE && sample_valid) || state == PAD);
    adc_czt_multiply pre_chirp (
        .clk(clk), .reset(reset), .valid_in(input_valid),
        .a_re(input_re), .a_im(input_im),
        .b_re(pre_coefficient[63:32]), .b_im(pre_coefficient[31:0]),
        .valid_out(pre_valid), .result_re(pre_re), .result_im(pre_im)
    );

    wire fft_valid, fft_ready;
    wire signed [WIDTH-1:0] fft_re, fft_im;
    adc_czt_fft forward_fft (
        .clk(clk), .reset(reset),
        .input_valid(pre_valid), .input_ready(),
        .input_re(pre_re), .input_im(pre_im),
        .output_valid(fft_valid), .output_ready(fft_ready),
        .output_re(fft_re), .output_im(fft_im)
    );

    reg [10:0] kernel_index;
    reg kernel_valid;
    reg [63:0] kernel_coefficient;
    reg signed [WIDTH-1:0] kernel_input_re, kernel_input_im;
    wire convolution_valid, inverse_ready;
    wire signed [WIDTH-1:0] convolution_re, convolution_im;
    // The inverse FFT accepts the entire block before computation starts.
    assign fft_ready = inverse_ready;
    adc_czt_multiply kernel_multiply (
        .clk(clk), .reset(reset), .valid_in(kernel_valid),
        .a_re(kernel_input_re), .a_im(kernel_input_im),
        .b_re(kernel_coefficient[63:32]), .b_im(kernel_coefficient[31:0]),
        .valid_out(convolution_valid),
        .result_re(convolution_re), .result_im(convolution_im)
    );

    wire inverse_valid, inverse_output_ready;
    wire signed [WIDTH-1:0] inverse_re, inverse_im;
    adc_czt_fft #(.INVERSE(1)) inverse_fft (
        .clk(clk), .reset(reset),
        .input_valid(convolution_valid), .input_ready(inverse_ready),
        .input_re(convolution_re), .input_im(convolution_im),
        .output_valid(inverse_valid), .output_ready(inverse_output_ready),
        .output_re(inverse_re), .output_im(inverse_im)
    );

    reg [10:0] output_index;
    reg post_valid;
    reg [9:0] result_index, send_index;
    (* ram_style = "block" *) reg [63:0] result_memory [0:FRAME_SIZE-1];
    reg [63:0] post_coefficient;
    reg signed [WIDTH-1:0] post_input_re, post_input_im;
    wire post_result_valid;
    wire signed [WIDTH-1:0] post_re, post_im;
    adc_czt_multiply post_chirp (
        .clk(clk), .reset(reset), .valid_in(post_valid),
        .a_re(post_input_re), .a_im(post_input_im),
        .b_re(post_coefficient[63:32]), .b_im(post_coefficient[31:0]),
        .valid_out(post_result_valid), .result_re(post_re), .result_im(post_im)
    );

    // Drain the buffered spectrum one beat at a time. Wait for overflow, then retry
    // or advance. Each beat keeps all four halfwords together.
    localparam OUTPUT_IDLE = 0, EMIT = 1, WAIT_PACK = 2, CHECK_WRITE = 3, FETCH = 4;
    reg [2:0] output_state;
    reg [31:0] result_re, result_im;
    assign pack_enable = 1'b1;
    assign bin_valid = !reset && output_state == EMIT;
    assign {fifo_wr_data_3, fifo_wr_data_2, fifo_wr_data_1, fifo_wr_data_0} =
        {result_im, result_re};
    assign inverse_output_ready = 1'b1;

    // Multiply by 2 and convert Q20 to Q15, with signed nearest rounding.
    function [31:0] output_word;
        input signed [WIDTH-1:0] value;
        reg signed [WIDTH:0] rounded;
        begin
            rounded = value + 49'sd8;
            if (value < 0)
                rounded = value + 49'sd7;
            output_word = rounded >>> 4;
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            state <= CAPTURE;
            acquisition_busy <= 0;
            result_index <= 0;
            send_index <= 0;
            input_index <= 0;
            input_valid <= 0;
            kernel_index <= 0;
            kernel_valid <= 0;
            output_index <= 0;
            post_valid <= 0;

            output_state <= OUTPUT_IDLE;
            result_re <= 0;
            result_im <= 0;
        end else begin
            input_valid <= input_accept;
            if (input_accept) begin
                if (state == CAPTURE && input_index == FRAME_SIZE - 1)
                    acquisition_busy <= 1;
                input_re <= state == PAD ? 48'sd0 :
                    ($signed({{32{sample_i[15]}}, sample_i}) <<< 20);
                input_im <= state == PAD ? 48'sd0 :
                    ($signed({{32{sample_q[15]}}, sample_q}) <<< 20);
                pre_coefficient <= pre_rom[input_index[9:0]];
                input_index <= input_index + 1'b1;
                if (input_index == FRAME_SIZE - 1)
                    state <= PAD;
                if (input_index == FFT_SIZE - 1)
                    state <= PROCESS;
            end

            kernel_valid <= fft_valid && fft_ready;
            if (fft_valid && fft_ready) begin
                kernel_input_re <= fft_re;
                kernel_input_im <= fft_im;
                kernel_coefficient <= kernel_rom[kernel_index];
                kernel_index <= kernel_index + 1'b1;
            end

            post_valid <= 0;
            if (inverse_valid && inverse_output_ready) begin
                output_index <= output_index + 1'b1;
                if (output_index < FRAME_SIZE) begin
                    post_input_re <= inverse_re;
                    post_input_im <= inverse_im;
                    post_coefficient <= post_rom[output_index[9:0]];
                    post_valid <= 1;
                end
            end
            // Store a full spectrum before allowing DMA backpressure to act.
            if (post_result_valid) begin
                result_memory[result_index] <=
                    {output_word(post_im), output_word(post_re)};
                result_index <= result_index + 1'b1;
                if (result_index == FRAME_SIZE - 1) begin
                    acquisition_busy <= 0;
                    send_index <= 0;
                    output_state <= FETCH;
                end
            end
            case (output_state)
                FETCH: begin
                    {result_im, result_re} <= result_memory[send_index];
                    output_state <= EMIT;
                end
                EMIT: output_state <= WAIT_PACK;
                WAIT_PACK: output_state <= CHECK_WRITE;
                CHECK_WRITE: begin
                    if (fifo_overflow)
                        output_state <= EMIT;
                    else begin
                        if (send_index == FRAME_SIZE - 1) begin
                            output_state <= OUTPUT_IDLE;
                            state <= CAPTURE;
                            input_index <= 0;
                        end else begin
                            send_index <= send_index + 1'b1;
                            output_state <= FETCH;
                        end
                    end
                end
            endcase
        end
    end
endmodule

// Three arithmetic stages, accepting one complex multiply each clock.
// Signed rounding to Q20 after four full precision real products.
module adc_czt_multiply (
    input wire clk, reset, valid_in,
    input wire signed [47:0] a_re, a_im,
    input wire signed [31:0] b_re, b_im,
    output reg valid_out,
    output reg signed [47:0] result_re, result_im
);
    reg [1:0] valid_pipe;
    reg signed [79:0] rr, ii, ri, ir;
    reg signed [80:0] sum_re, sum_im;
    always @(posedge clk) begin
        if (reset) begin
            valid_pipe <= 0;
            valid_out <= 0;
        end else begin
            valid_pipe <= {valid_pipe[0], valid_in};
            valid_out <= valid_pipe[1];
        end
        if (valid_in) begin
            rr <= a_re * b_re;
            ii <= a_im * b_im;
            ri <= a_re * b_im;
            ir <= a_im * b_re;
        end
        if (valid_pipe[0]) begin
            sum_re <= {rr[79], rr} - {ii[79], ii};
            sum_im <= {ri[79], ri} + {ir[79], ir};
        end
        if (valid_pipe[1]) begin
            result_re <= (sum_re + (sum_re < 0 ? 81'sd524287 : 81'sd524288)) >>> 20;
            result_im <= (sum_im + (sum_im < 0 ? 81'sd524287 : 81'sd524288)) >>> 20;
        end
    end
endmodule

// 2048-point radix-2 DIT FFT with bit-reversed loading and natural-order output.
// Separate ping-pong RAM banks allow one butterfly to enter the pipeline per
// clock. A stage drains before the banks exchange roles. Every stage scales
// by 1/2. INVERSE selects conjugated twiddles and scales by 1/2048 overall.
module adc_czt_fft #(
    parameter INVERSE = 0
) (
    input wire clk, reset,
    input wire input_valid,
    output wire input_ready,
    input wire signed [47:0] input_re, input_im,
    output wire output_valid,
    input wire output_ready,
    output wire signed [47:0] output_re, output_im
);
    localparam LOAD = 0, RUN = 1, DRAIN = 2, READ_OUTPUT = 3, SEND_OUTPUT = 4;
    reg [2:0] state;
    reg [10:0] load_index, read_index;
    reg [3:0] stage;
    reg bank;
    reg [10:0] issued;
    wire issue = state == RUN && issued < 1024;
    wire [10:0] mask = (11'd1 << stage) - 1'b1;
    wire [10:0] address_a =
        ((issued >> stage) << (stage + 1'b1)) | (issued & mask);
    wire [10:0] address_b = address_a | (11'd1 << stage);
    wire [9:0] twiddle_address = (issued & mask) << (10 - stage);
    wire [10:0] reversed;
    genvar bit_index;
    generate for (bit_index = 0; bit_index < 11; bit_index = bit_index + 1) begin : reverse_bits
        assign reversed[bit_index] = load_index[10-bit_index];
    end endgenerate

    (* rom_style = "block" *) reg [63:0] twiddle_rom [0:1023];
    // Preconjugated inverse coefficients remove the ROM-to-DSP negation path.
    initial begin
        if (INVERSE)
            $readmemh("adc_czt_inverse_twiddle.mem", twiddle_rom);
        else
            $readmemh("adc_czt_twiddle.mem", twiddle_rom);
    end
    reg [63:0] twiddle;
    reg read_valid;
    wire multiply_valid;
    wire signed [47:0] rotated_re, rotated_im;
    wire signed [47:0] ram_a_re [0:1], ram_a_im [0:1];
    wire signed [47:0] ram_b_re [0:1], ram_b_im [0:1];
    wire signed [31:0] twiddle_re = twiddle[63:32];
    wire signed [31:0] twiddle_im = twiddle[31:0];
    adc_czt_multiply butterfly_multiply (
        .clk(clk), .reset(reset), .valid_in(read_valid),
        .a_re(ram_b_re[bank]), .a_im(ram_b_im[bank]),
        .b_re(twiddle_re), .b_im(twiddle_im),
        .valid_out(multiply_valid), .result_re(rotated_re), .result_im(rotated_im)
    );

    reg [10:0] address_a_pipe [0:3], address_b_pipe [0:3];
    reg signed [47:0] a_re_pipe [0:2], a_im_pipe [0:2];
    wire signed [47:0] aligned_re = a_re_pipe[2];
    wire signed [47:0] aligned_im = a_im_pipe[2];
    reg [3:0] last_pipe;
    wire signed [48:0] plus_re = {aligned_re[47], aligned_re} + {rotated_re[47], rotated_re};
    wire signed [48:0] plus_im = {aligned_im[47], aligned_im} + {rotated_im[47], rotated_im};
    wire signed [48:0] minus_re = {aligned_re[47], aligned_re} - {rotated_re[47], rotated_re};
    wire signed [48:0] minus_im = {aligned_im[47], aligned_im} - {rotated_im[47], rotated_im};
    wire [95:0] write_a = {plus_re[48:1], plus_im[48:1]};
    wire [95:0] write_b = {minus_re[48:1], minus_im[48:1]};

    genvar ram_bank;
    generate for (ram_bank = 0; ram_bank < 2; ram_bank = ram_bank + 1) begin : fft_bank
        (* ram_style = "block" *) reg [95:0] memory [0:2047];
        reg [95:0] data_a, data_b;
        // Select one address per physical port before accessing the RAM.
        // This matches Vivado's synchronous true dual-port BRAM template.
        wire load_write = state == LOAD && input_valid && ram_bank == 0;
        wire butterfly_write = multiply_valid && bank != ram_bank;
        wire read_a = (issue || state == READ_OUTPUT) && bank == ram_bank;
        wire read_b = issue && bank == ram_bank;
        wire [10:0] port_a_address = load_write ? reversed :
            butterfly_write ? address_a_pipe[3] :
            state == READ_OUTPUT ? read_index : address_a;
        wire [10:0] port_b_address =
            butterfly_write ? address_b_pipe[3] : address_b;
        wire [95:0] port_a_data = load_write ? {input_re, input_im} : write_a;

        always @(posedge clk) begin
            if (load_write || butterfly_write || read_a) begin
                if (load_write || butterfly_write)
                    memory[port_a_address] <= port_a_data;
                data_a <= memory[port_a_address];
            end
        end
        always @(posedge clk) begin
            if (butterfly_write || read_b) begin
                if (butterfly_write)
                    memory[port_b_address] <= write_b;
                data_b <= memory[port_b_address];
            end
        end
        assign ram_a_re[ram_bank] = data_a[95:48];
        assign ram_a_im[ram_bank] = data_a[47:0];
        assign ram_b_re[ram_bank] = data_b[95:48];
        assign ram_b_im[ram_bank] = data_b[47:0];
    end endgenerate

    assign input_ready = !reset && state == LOAD;
    assign output_valid = !reset && state == SEND_OUTPUT;
    assign output_re = ram_a_re[bank];
    assign output_im = ram_a_im[bank];

    integer pipe_index;
    always @(posedge clk) begin
        if (reset) begin
            state <= LOAD;
            load_index <= 0;
            read_index <= 0;
            stage <= 0;
            bank <= 0;
            issued <= 0;
            read_valid <= 0;
            last_pipe <= 0;
        end else begin
            read_valid <= issue;
            last_pipe <= {last_pipe[2:0], issue && issued == 1023};
            address_a_pipe[0] <= address_a;
            address_b_pipe[0] <= address_b;
            for (pipe_index = 1; pipe_index < 4; pipe_index = pipe_index + 1) begin
                address_a_pipe[pipe_index] <= address_a_pipe[pipe_index-1];
                address_b_pipe[pipe_index] <= address_b_pipe[pipe_index-1];
            end
            a_re_pipe[0] <= ram_a_re[bank];
            a_im_pipe[0] <= ram_a_im[bank];
            for (pipe_index = 1; pipe_index < 3; pipe_index = pipe_index + 1) begin
                a_re_pipe[pipe_index] <= a_re_pipe[pipe_index-1];
                a_im_pipe[pipe_index] <= a_im_pipe[pipe_index-1];
            end
            if (issue) begin
                twiddle <= twiddle_rom[twiddle_address];
                issued <= issued + 1'b1;
                if (issued == 1023)
                    state <= DRAIN;
            end
            case (state)
                LOAD: if (input_valid) begin
                    load_index <= load_index + 1'b1;
                    if (load_index == 2047) begin
                        state <= RUN;
                        stage <= 0;
                        bank <= 0;
                        issued <= 0;
                    end
                end
                DRAIN: if (multiply_valid && last_pipe[3]) begin
                    bank <= !bank;
                    issued <= 0;
                    if (stage == 10) begin
                        read_index <= 0;
                        state <= READ_OUTPUT;
                    end else begin
                        stage <= stage + 1'b1;
                        state <= RUN;
                    end
                end
                READ_OUTPUT: state <= SEND_OUTPUT;
                SEND_OUTPUT: if (output_ready) begin
                    read_index <= read_index + 1'b1;
                    if (read_index == 2047)
                        state <= LOAD;
                    else
                        state <= READ_OUTPUT;
                end
            endcase
        end
    end
endmodule
