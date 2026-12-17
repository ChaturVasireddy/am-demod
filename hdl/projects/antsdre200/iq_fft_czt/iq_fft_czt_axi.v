`timescale 1ns/1ps

module iq_fft_czt_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 adc_clk CLK" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME adc_clk, ASSOCIATED_RESET adc_rst" *)
    input wire adc_clk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 adc_rst RST" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME adc_rst, POLARITY ACTIVE_HIGH" *)
    input wire adc_rst,
    // Expose RX0 as raw pins and vectors in IP Integrator.
    (* X_INTERFACE_IGNORE = "true" *)
    input wire adc_valid_i0,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire adc_valid_q0,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire [15:0] adc_data_i0,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire [15:0] adc_data_q0,

    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 s_axi_aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi_aclk, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET s_axi_aresetn, FREQ_HZ 150000000" *)
    input wire s_axi_aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 s_axi_aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi_aresetn, POLARITY ACTIVE_LOW" *)
    input wire s_axi_aresetn,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWADDR" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME S_AXI, PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 6, FREQ_HZ 150000000, READ_WRITE_MODE READ_WRITE" *)
    input wire [5:0] s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWPROT" *)
    input wire [2:0] s_axi_awprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWVALID" *)
    input wire s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWREADY" *)
    output wire s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WDATA" *)
    input wire [31:0] s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WSTRB" *)
    input wire [3:0] s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WVALID" *)
    input wire s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WREADY" *)
    output wire s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BRESP" *)
    output reg [1:0] s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BVALID" *)
    output reg s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BREADY" *)
    input wire s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARADDR" *)
    input wire [5:0] s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARPROT" *)
    input wire [2:0] s_axi_arprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARVALID" *)
    input wire s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARREADY" *)
    output wire s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RDATA" *)
    output reg [31:0] s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RRESP" *)
    output reg [1:0] s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RVALID" *)
    output reg s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RREADY" *)
    input wire s_axi_rready
);
    wire clk = s_axi_aclk;
    wire reset = !s_axi_aresetn;

    // Capture handshake. The ADC writes the dual-clock RAM only while a frame
    // is requested. The processor reads it only after the completion crosses.
    reg capture_request, capture_ack;
    wire capture_reset = adc_rst || !s_axi_aresetn;
    (* ASYNC_REG = "TRUE" *) reg [1:0] adc_reset_sync;
    (* ASYNC_REG = "TRUE" *) reg [1:0] adc_request_sync;
    (* ASYNC_REG = "TRUE" *) reg [1:0] capture_ack_sync;
    reg [9:0] capture_index;
    (* ram_style = "block" *) reg [31:0] input_frame [0:1023];

    always @(posedge adc_clk or posedge capture_reset)
        if (capture_reset) adc_reset_sync <= 2'b11;
        else adc_reset_sync <= {adc_reset_sync[0], 1'b0};

    always @(posedge adc_clk) begin
        if (adc_reset_sync[1]) begin
            adc_request_sync <= 0;
            capture_index <= 0;
            capture_ack <= 0;
        end else begin
            adc_request_sync <= {adc_request_sync[0], capture_request};
            if (!adc_request_sync[1]) begin
                capture_index <= 0;
                capture_ack <= 0;
            end else if (!capture_ack && adc_valid_i0 && adc_valid_q0) begin
                capture_index <= capture_index + 1'b1;
                if (capture_index == 1023) capture_ack <= 1;
            end
        end
    end

    always @(posedge adc_clk)
        if (!adc_reset_sync[1] && adc_request_sync[1] && !capture_ack &&
            adc_valid_i0 && adc_valid_q0)
            input_frame[capture_index] <= {adc_data_i0, adc_data_q0};

    always @(posedge clk)
        if (reset) capture_ack_sync <= 0;
        else capture_ack_sync <= {capture_ack_sync[0], capture_ack};

    localparam [4:0] IDLE = 0, ACQUIRE = 1, CLEAR_COARSE = 2, LOAD_COARSE = 3,
        START_COARSE = 4, FFT_COARSE = 5, SCAN_COARSE = 6, PICK_COARSE = 7,
        CLEAR_FINE = 8, LOAD_FINE = 9, START_FINE = 10, FFT_FINE = 11,
        APPLY_KERNEL = 12, START_INVERSE = 13, IFFT = 14, SCAN_FINE = 15,
        PREP_RESULT = 16, SQRT_RESULT = 17, PUBLISH = 18;
    reg [4:0] state;
    wire busy = state != IDLE || capture_ack_sync[1];
    reg result_done, result_valid;
    reg [31:0] frequency_millihz;
    reg [24:0] amplitude_q8;
    reg [10:0] coarse_bin;
    reg [9:0] fine_bin;
    reg [31:0] elapsed, processing_cycles;
    reg [10:0] coarse_peak;

    localparam [5:0] CONTROL = 6'h00, STATUS = 6'h04, FREQUENCY = 6'h08,
        AMPLITUDE = 6'h0c, BINS = 6'h10, CYCLES = 6'h14, CORE_ID = 6'h18;
    reg aw_pending, w_pending, command_strobed;
    reg [5:0] write_address;
    reg [1:0] command;
    wire commit = aw_pending && w_pending && !s_axi_bvalid;
    wire start = commit && write_address == CONTROL && command_strobed && command[0] && !busy;
    wire clear_done = commit && write_address == CONTROL && command_strobed && command[1];

    assign s_axi_awready = !reset && !aw_pending && !s_axi_bvalid;
    assign s_axi_wready = !reset && !w_pending && !s_axi_bvalid;
    assign s_axi_arready = !reset && !s_axi_rvalid;

    always @(posedge clk) begin
        if (reset) begin
            aw_pending <= 0;
            w_pending <= 0;
            s_axi_bvalid <= 0;
            s_axi_bresp <= 0;
            s_axi_rvalid <= 0;
            s_axi_rdata <= 0;
            s_axi_rresp <= 0;
        end else begin
            if (s_axi_awvalid && s_axi_awready) begin
                aw_pending <= 1;
                write_address <= s_axi_awaddr;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                w_pending <= 1;
                command <= s_axi_wdata[1:0];
                command_strobed <= s_axi_wstrb[0];
            end
            if (s_axi_bvalid && s_axi_bready) s_axi_bvalid <= 0;
            if (commit) begin
                aw_pending <= 0;
                w_pending <= 0;
                s_axi_bvalid <= 1;
                s_axi_bresp <= write_address != CONTROL ||
                    (command_strobed && command[0] && busy) ? 2'b10 : 2'b00;
            end

            if (s_axi_rvalid && s_axi_rready) s_axi_rvalid <= 0;
            if (s_axi_arvalid && s_axi_arready) begin
                s_axi_rvalid <= 1;
                s_axi_rresp <= 0;
                case (s_axi_araddr)
                    CONTROL: s_axi_rdata <= 0;
                    STATUS: s_axi_rdata <= {28'b0, result_valid, state == ACQUIRE, result_done, busy};
                    FREQUENCY: s_axi_rdata <= frequency_millihz;
                    AMPLITUDE: s_axi_rdata <= {7'b0, amplitude_q8};
                    BINS: s_axi_rdata <= {6'b0, fine_bin, 5'b0, coarse_bin};
                    CYCLES: s_axi_rdata <= processing_cycles;
                    CORE_ID: s_axi_rdata <= 32'h435a5401;
                    default: begin
                        s_axi_rdata <= 0;
                        s_axi_rresp <= 2'b10;
                    end
                endcase
            end
        end
    end

    function [10:0] reverse11;
        input [10:0] x;
        integer k;
        begin
            for (k = 0; k < 11; k = k + 1) reverse11[k] = x[10-k];
        end
    endfunction

    // Coarse DIT uses bit-reversed input, while fine DIF uses natural input.
    // Both transforms receive an explicit zero-filled upper half.
    reg [4:0] clear_index;
    reg [10:0] load_count;
    reg [10:0] phase, zoom_start;
    reg [31:0] raw_sample;
    reg phase_sign;
    reg [6:0] load_valid;
    reg [9:0] load_tag [0:6];
    wire load_issue = (state == LOAD_COARSE || state == LOAD_FINE) && !load_count[10];
    wire pre_issue = load_issue && state == LOAD_FINE;
    wire [35:0] carrier, chirp;
    reg [35:0] chirp_pipe [0:2];
    wire [24:0] raw_i = {raw_sample[31], raw_sample[31:16], 8'b0};
    wire [24:0] raw_q = {raw_sample[15], raw_sample[15:0], 8'b0};
    wire [24:0] carrier_i = phase_sign ? -raw_i : raw_i;
    wire [24:0] carrier_q = phase_sign ? -raw_q : raw_q;
    wire [49:0] carrier_product, pre_product;

    iq_czt_carrier_rom carrier_lut (clk, pre_issue, phase[9:0], carrier);
    iq_czt_chirp_rom chirp_lut (clk, pre_issue, load_count[9:0], chirp);
    iq_czt_cmul shift_to_zoom (clk, state == LOAD_FINE, {carrier_i, carrier_q}, carrier, carrier_product);
    iq_czt_cmul apply_input_chirp (clk, state == LOAD_FINE, carrier_product, chirp_pipe[2], pre_product);

    wire loading_fine = state == LOAD_FINE;
    wire sample_we = loading_fine ? load_valid[6] : state == LOAD_COARSE && load_valid[0];
    wire [10:0] sample_addr = loading_fine ? {1'b0, load_tag[6]} : reverse11({1'b0, load_tag[0]});
    wire [49:0] sample_data = loading_fine ? pre_product : {raw_i, raw_q};

    // DIF output and inverse DIT input use the same bit-reversed layout.
    // The constant kernel ROM follows that layout, so multiplication can
    // overwrite the bins in place. Conjugation permits an ordinary DIT FFT
    // to implement the inverse; its conjugated output has the same magnitude.
    reg [10:0] host_count;
    reg [3:0] host_valid;
    reg [9:0] host_tag [0:3];
    wire scanning = state == SCAN_COARSE || state == SCAN_FINE;
    wire kernel_pass = state == APPLY_KERNEL;
    wire [9:0] host_stop = state == SCAN_COARSE ? 10'd460 :
                           state == SCAN_FINE ? 10'd511 : 10'd1023;
    wire host_issue = (scanning || kernel_pass) && host_count <= {1'b0, host_stop};
    wire [49:0] fft_q0, fft_q1;
    wire [71:0] kernel_coeff;
    wire [49:0] kernel_product0, kernel_product1;
    wire [24:0] inverse_im0 = -kernel_product0[24:0];
    wire [24:0] inverse_im1 = -kernel_product1[24:0];
    wire fft_done;
    wire fft_start = state == START_COARSE || state == START_FINE || state == START_INVERSE;

    iq_czt_kernel_rom kernel_lut (clk, kernel_pass && host_issue, host_count[9:0], kernel_coeff);
    iq_czt_cmul apply_kernel0 (clk, kernel_pass, fft_q0, kernel_coeff[71:36], kernel_product0);
    iq_czt_cmul apply_kernel1 (clk, kernel_pass, fft_q1, kernel_coeff[35:0], kernel_product1);
    iq_czt_fft2048 transform (
        .clk(clk), .reset(reset), .start(fft_start), .mode_dif(state == START_FINE),
        .mode_unscaled(state == START_INVERSE), .done(fft_done),
        .clear_we(state == CLEAR_COARSE || state == CLEAR_FINE), .clear_row(clear_index),
        .sample_we(sample_we), .sample_addr(sample_addr), .sample_data(sample_data),
        .host_re(host_issue), .host_read_group(host_count[9:0]), .host_q0(fft_q0), .host_q1(fft_q1),
        .host_we(kernel_pass && host_valid[3]), .host_write_group(host_tag[3]),
        .host_d0({kernel_product0[49:25], inverse_im0}),
        .host_d1({kernel_product1[49:25], inverse_im1})
    );

    wire [49:0] power0, power1;
    iq_czt_power power_lane0 (clk, scanning, fft_q0, power0);
    iq_czt_power power_lane1 (clk, scanning, fft_q1, power1);
    wire [10:0] index0 = {host_tag[2], 1'b0};
    wire [10:0] index1 = {host_tag[2], 1'b1};
    // At either band edge the CZT grid crosses the requested passband.
    // Restrict the peak comparison to points inside 200 kHz..1.8 MHz.
    wire [10:0] scan_min = state == SCAN_COARSE ? 11'd103 :
                          coarse_peak == 103 ? 11'd205 : 11'd0;
    wire [10:0] scan_max = state == SCAN_COARSE ? 11'd921 :
                          coarse_peak == 921 ? 11'd818 : 11'd1023;
    wire accept0 = index0 >= scan_min && index0 <= scan_max;
    wire accept1 = index1 >= scan_min && index1 <= scan_max;
    reg [49:0] pair_power, peak_power;
    reg [10:0] pair_bin, peak_bin;
    reg pair_valid;

    // Digit-by-digit integer square root. Post-chirp has unit magnitude,
    // so it is omitted. |X| / 4 is already amplitude in ADC counts x 256.
    reg [49:0] sqrt_input;
    reg [26:0] sqrt_remainder;
    reg [24:0] sqrt_root;
    reg [4:0] sqrt_step;
    wire [26:0] sqrt_shifted = {sqrt_remainder[24:0], sqrt_input[49:48]};
    wire [26:0] sqrt_trial = {sqrt_root, 2'b01};
    wire sqrt_bit = sqrt_shifted >= sqrt_trial;
    reg [31:0] coarse_millihz;
    reg [37:0] fine_millihz_q16;
    wire [37:0] fine_millihz_round = fine_millihz_q16 + 38'd32768;

    integer p;
    always @(posedge clk) begin
        if (reset) begin
            load_valid <= 0;
            host_valid <= 0;
            pair_valid <= 0;
        end else begin
            load_valid <= {load_valid[5:0], load_issue};
            host_valid <= {host_valid[2:0], host_issue};
            if (load_issue) begin
                raw_sample <= input_frame[load_count[9:0]];
                phase_sign <= phase[10];
            end
            load_tag[0] <= load_count[9:0];
            for (p = 1; p < 7; p = p + 1) load_tag[p] <= load_tag[p-1];
            chirp_pipe[0] <= chirp;
            chirp_pipe[1] <= chirp_pipe[0];
            chirp_pipe[2] <= chirp_pipe[1];
            host_tag[0] <= host_count[9:0];
            for (p = 1; p < 4; p = p + 1) host_tag[p] <= host_tag[p-1];

            pair_valid <= scanning && host_valid[2] && (accept0 || accept1);
            if (accept1 && (!accept0 || power1 > power0)) begin
                pair_power <= power1;
                pair_bin <= index1;
            end else begin
                pair_power <= power0;
                pair_bin <= index0;
            end
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            capture_request <= 0;
            result_done <= 0;
            result_valid <= 0;
            frequency_millihz <= 0;
            amplitude_q8 <= 0;
            coarse_bin <= 0;
            fine_bin <= 0;
            processing_cycles <= 0;
        end else begin
            if (clear_done) result_done <= 0;
            if (state != IDLE && state != ACQUIRE) elapsed <= elapsed + 1'b1;
            if (load_issue) load_count <= load_count + 1'b1;
            if (pre_issue) phase <= phase + zoom_start;
            if (host_issue) host_count <= host_count + 1'b1;
            if (scanning && pair_valid && (peak_bin == 2047 || pair_power > peak_power)) begin
                peak_power <= pair_power;
                peak_bin <= pair_bin;
            end
            case (state)
                IDLE: if (start) begin
                    capture_request <= 1;
                    result_done <= 0;
                    result_valid <= 0;
                    state <= ACQUIRE;
                end
                ACQUIRE: if (capture_ack_sync[1]) begin
                    capture_request <= 0;
                    elapsed <= 0;
                    clear_index <= 0;
                    state <= CLEAR_COARSE;
                end
                CLEAR_COARSE, CLEAR_FINE: begin
                    clear_index <= clear_index + 1'b1;
                    if (clear_index == 31) begin
                        load_count <= 0;
                        phase <= 0;
                        state <= state == CLEAR_COARSE ? LOAD_COARSE : LOAD_FINE;
                    end
                end
                LOAD_COARSE: if (sample_we && load_tag[0] == 1023) state <= START_COARSE;
                START_COARSE: state <= FFT_COARSE;
                FFT_COARSE: if (fft_done) begin
                    host_count <= 11'd51;
                    peak_bin <= 2047;
                    peak_power <= 0;
                    state <= SCAN_COARSE;
                end
                SCAN_COARSE: if (host_valid[3] && host_tag[3] == host_stop) state <= PICK_COARSE;
                PICK_COARSE: begin
                    coarse_peak <= peak_bin;
                    zoom_start <= peak_bin - 1'b1;
                    clear_index <= 0;
                    state <= CLEAR_FINE;
                end
                LOAD_FINE: if (sample_we && load_tag[6] == 1023) state <= START_FINE;
                START_FINE: state <= FFT_FINE;
                FFT_FINE: if (fft_done) begin
                    host_count <= 0;
                    state <= APPLY_KERNEL;
                end
                APPLY_KERNEL: if (host_valid[3] && host_tag[3] == host_stop) state <= START_INVERSE;
                START_INVERSE: state <= IFFT;
                IFFT: if (fft_done) begin
                    host_count <= 0;
                    peak_bin <= 2047;
                    peak_power <= 0;
                    state <= SCAN_FINE;
                end
                SCAN_FINE: if (host_valid[3] && host_tag[3] == host_stop) state <= PREP_RESULT;
                PREP_RESULT: begin
                    sqrt_input <= peak_power;
                    sqrt_step <= 0;
                    sqrt_root <= 0;
                    sqrt_remainder <= 0;
                    coarse_millihz <= zoom_start * 21'd1953125;
                    fine_millihz_q16 <= peak_bin[9:0] * 28'd250244379;
                    state <= SQRT_RESULT;
                end
                SQRT_RESULT: begin
                    sqrt_input <= {sqrt_input[47:0], 2'b0};
                    sqrt_remainder <= sqrt_bit ? sqrt_shifted - sqrt_trial : sqrt_shifted;
                    sqrt_root <= {sqrt_root[23:0], sqrt_bit};
                    sqrt_step <= sqrt_step + 1'b1;
                    if (sqrt_step == 24) state <= PUBLISH;
                end
                PUBLISH: begin
                    result_valid <= |peak_power;
                    frequency_millihz <= peak_power != 0 ?
                        coarse_millihz + {10'b0, fine_millihz_round[37:16]} : 32'b0;
                    amplitude_q8 <= sqrt_root;
                    coarse_bin <= coarse_peak;
                    fine_bin <= peak_bin[9:0];
                    processing_cycles <= elapsed + 1'b1;
                    result_done <= 1;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule

module iq_czt_power (
    input wire clk, enable,
    input wire [49:0] sample,
    output reg [49:0] power
);
    wire signed [24:0] re = sample[49:25];
    wire signed [24:0] im = sample[24:0];
    (* use_dsp = "yes" *) reg signed [49:0] re2, im2;
    always @(posedge clk) if (enable) begin
        re2 <= re * re;
        im2 <= im * im;
        power <= $unsigned(re2) + $unsigned(im2);
    end
endmodule
