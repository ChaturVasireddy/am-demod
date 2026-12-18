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
    (* X_INTERFACE_IGNORE = "true" *)
    output reg czt_scope,
    // Driven by the divider in the s_axi_aclk domain.
    (* X_INTERFACE_IGNORE = "true" *)
    input wire trigger_in,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire czt_spi_owner,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire czt_spi_csn,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire czt_spi_clk,
    (* X_INTERFACE_IGNORE = "true" *)
    output wire czt_spi_mosi,
    (* X_INTERFACE_IGNORE = "true" *)
    input wire czt_spi_miso,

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
    wire axi_reset = !s_axi_aresetn;
    // The peripheral reset is synchronous to clk. Register it locally
    // before driving the high-fanout datapath and state-machine resets.
    (* max_fanout = 64 *) reg reset = 1'b1;
    always @(posedge clk) reset <= axi_reset;
    reg spi_enabled = 1'b0;
    (* max_fanout = 64 *) reg run_reset = 1'b1;
    always @(posedge clk) run_reset <= reset || !spi_enabled;

    // Capture handshake. The ADC writes the dual-clock RAM only while a frame
    // is requested. The processor reads it only after the completion crosses.
    reg capture_request, capture_ack;
    wire capture_reset = adc_rst || axi_reset;
    (* ASYNC_REG = "TRUE" *) reg [1:0] adc_reset_sync;
    reg adc_capture_reset;
    (* ASYNC_REG = "TRUE" *) reg [1:0] adc_request_sync;
    (* ASYNC_REG = "TRUE" *) reg [1:0] capture_ack_sync;
    reg capture_started;
    (* ASYNC_REG = "TRUE" *) reg [1:0] capture_started_sync;
    reg [9:0] capture_index;
    reg [31:0] first_sample;
    (* ram_style = "block" *) reg [63:0] input_frame [0:511];
    wire capture_beat = !adc_capture_reset && adc_request_sync[1] &&
                        !capture_ack && adc_valid_i0 && adc_valid_q0;

    always @(posedge adc_clk or posedge capture_reset)
        if (capture_reset) adc_reset_sync <= 2'b11;
        else adc_reset_sync <= {adc_reset_sync[0], 1'b0};

    // Keep the block RAM enable driven by signals clocked in the ADC domain.
    always @(posedge adc_clk) adc_capture_reset <= adc_reset_sync[1];

    always @(posedge adc_clk) begin
        if (adc_capture_reset) begin
            adc_request_sync <= 0;
            capture_index <= 0;
            capture_ack <= 0;
        end else begin
            adc_request_sync <= {adc_request_sync[0], capture_request};
            if (!adc_request_sync[1]) begin
                capture_index <= 0;
                capture_ack <= 0;
            end else if (capture_beat) begin
                capture_index <= capture_index + 1'b1;
                if (capture_index == 1023) capture_ack <= 1;
            end
        end
    end

    // Write a complete pair of consecutive IQ samples on each odd beat.
    always @(posedge adc_clk) begin
        if (capture_beat && !capture_index[0])
            first_sample <= {adc_data_i0, adc_data_q0};
        if (capture_beat && capture_index[0])
            input_frame[capture_index[9:1]] <= {first_sample, adc_data_i0, adc_data_q0};
    end

    // Hold the first-sample indication long enough to cross into s_axi_aclk.
    always @(posedge adc_clk)
        if (adc_capture_reset || !adc_request_sync[1] || capture_ack)
            capture_started <= 0;
        else if (capture_beat)
            capture_started <= 1;

    always @(posedge clk) begin
        if (reset) begin
            capture_ack_sync <= 0;
            capture_started_sync <= 0;
        end else begin
            capture_ack_sync <= {capture_ack_sync[0], capture_ack};
            capture_started_sync <= {capture_started_sync[0], capture_started};
        end
    end

    localparam [4:0] IDLE = 0, ACQUIRE = 1, LOAD_COARSE = 2,
        START_COARSE = 3, FFT_COARSE = 4, SCAN_COARSE = 5, PICK_COARSE = 6,
        LOAD_FINE = 7, START_FINE = 8, FFT_FINE = 9,
        APPLY_KERNEL = 10, START_INVERSE = 11, IFFT = 12, SCAN_FINE = 13,
        PREP_RESULT = 14, SQRT_RESULT = 15, PUBLISH = 16;
    reg [4:0] state;
    wire busy = state != IDLE || capture_ack_sync[1];
    reg second_frame;
    reg initial_gain_requested;
    wire gain_busy, gain_error, spi_release;
    wire gain_ready = spi_enabled && !run_reset && initial_gain_requested &&
                      !gain_busy && !gain_error;
    wire capture_finished = state == ACQUIRE && capture_ack_sync[1];
    wire gain_start = spi_enabled && !run_reset && !spi_release &&
                      (!initial_gain_requested || capture_finished);
    // Keep ownership until the last SPI operation has finished, even if
    // software requests the bus back while the FPGA is using it.
    assign czt_spi_owner = spi_enabled || gain_busy;
    czt_ad9361_gain_spi gain_spi (
        .clk(clk), .reset(reset), .enabled(spi_enabled),
        .start(gain_start), .high_gain(capture_finished && !second_frame),
        .busy(gain_busy), .error(gain_error),
        .csn(czt_spi_csn), .sclk(czt_spi_clk), .mosi(czt_spi_mosi), .miso(czt_spi_miso)
    );
    reg result_done;
    reg [31:0] result_sequence, elapsed;
    // Save the first result until the complete pair can be published.
    reg [127:0] first_frame_result, result1, result2;
    reg first_frame_valid, valid1, valid2;
    reg [10:0] coarse_peak;

    localparam [5:0] CONTROL = 6'h00, STATUS = 6'h04, FREQUENCY = 6'h08,
        AMPLITUDE = 6'h0c, BINS = 6'h10, CYCLES = 6'h14, CORE_ID = 6'h18,
        SPI_CONTROL = 6'h1c,
        FREQUENCY2 = 6'h20, AMPLITUDE2 = 6'h24,
        BINS2 = 6'h28, CYCLES2 = 6'h2c, RESULT_SEQUENCE = 6'h30;
    reg aw_pending, w_pending, command_strobed;
    reg [5:0] write_address;
    reg [1:0] command;
    wire commit = aw_pending && w_pending && !s_axi_bvalid;
    assign spi_release = commit && write_address == SPI_CONTROL &&
                         command_strobed && !command[0];
    reg trigger_previous;
    always @(posedge clk)
        if (reset) trigger_previous <= 0;
        else trigger_previous <= trigger_in;

    wire software_start = commit && write_address == CONTROL && command_strobed && command[0];
    wire trigger_rising = trigger_in && !trigger_previous;
    wire start = !busy && gain_ready && !spi_release && (software_start || trigger_rising);
    wire clear_done = commit && write_address == CONTROL && command_strobed && command[1];

    wire axi_active = !axi_reset && !reset;
    assign s_axi_awready = axi_active && !aw_pending && !s_axi_bvalid;
    assign s_axi_wready = axi_active && !w_pending && !s_axi_bvalid;
    assign s_axi_arready = axi_active && !s_axi_rvalid;

    always @(posedge clk) begin
        if (!axi_active) begin
            aw_pending <= 0;
            w_pending <= 0;
            s_axi_bvalid <= 0;
            s_axi_bresp <= 0;
            s_axi_rvalid <= 0;
            s_axi_rdata <= 0;
            s_axi_rresp <= 0;
            spi_enabled <= 0;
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
                s_axi_bresp <= (write_address != CONTROL && write_address != SPI_CONTROL) ||
                    (software_start && !start) ? 2'b10 : 2'b00;
                if (write_address == SPI_CONTROL && command_strobed)
                    spi_enabled <= command[0];
            end

            if (s_axi_rvalid && s_axi_rready) s_axi_rvalid <= 0;
            if (s_axi_arvalid && s_axi_arready) begin
                s_axi_rvalid <= 1;
                s_axi_rresp <= 0;
                case (s_axi_araddr)
                    CONTROL: s_axi_rdata <= 0;
                    STATUS: s_axi_rdata <= {27'b0, valid2, valid1,
                                            state == ACQUIRE, result_done, busy};
                    FREQUENCY: s_axi_rdata <= result1[31:0];
                    AMPLITUDE: s_axi_rdata <= result1[63:32];
                    BINS: s_axi_rdata <= result1[95:64];
                    CYCLES: s_axi_rdata <= result1[127:96];
                    CORE_ID: s_axi_rdata <= 32'h435a5404;
                    SPI_CONTROL: s_axi_rdata <= {29'b0, gain_error, gain_ready, czt_spi_owner};
                    FREQUENCY2: s_axi_rdata <= result2[31:0];
                    AMPLITUDE2: s_axi_rdata <= result2[63:32];
                    BINS2: s_axi_rdata <= result2[95:64];
                    CYCLES2: s_axi_rdata <= result2[127:96];
                    RESULT_SEQUENCE: s_axi_rdata <= result_sequence;
                    default: begin
                        s_axi_rdata <= 0;
                        s_axi_rresp <= 2'b10;
                    end
                endcase
            end
        end
    end

    // Load two original samples per clock. The engine handles the coarse
    // bit reversal and supplies the pad zeros during the first forward stage.
    reg [9:0] load_count;
    reg [10:0] phase_even, phase_odd, zoom_start;
    reg [63:0] raw_pair;
    reg [1:0] phase_sign;
    reg [7:0] load_valid;
    reg [8:0] load_tag [0:7];
    wire loading_coarse = state == LOAD_COARSE;
    wire loading_fine = state == LOAD_FINE;
    wire load_issue = (loading_coarse || loading_fine) && !load_count[9];
    wire pre_issue = load_issue && loading_fine;
    wire [71:0] chirps;
    wire [49:0] raw_iq [0:1];
    wire [49:0] pre_product [0:1];
    wire [10:0] phase_step = {zoom_start[9:0], 1'b0};

    iq_czt_chirp_rom chirp_lut (clk, pre_issue, load_count[8:0], chirps);

    genvar sample_lane;
    generate
        for (sample_lane = 0; sample_lane < 2; sample_lane = sample_lane + 1) begin : pre_chirp
            localparam integer SAMPLE_MSB = 63 - 32 * sample_lane;
            wire [9:0] phase_addr = sample_lane == 0 ? phase_even[9:0] : phase_odd[9:0];
            wire [35:0] carrier;
            reg [35:0] chirp_pipe [0:3];
            wire [24:0] raw_i = {raw_pair[SAMPLE_MSB], raw_pair[SAMPLE_MSB -: 16], 8'b0};
            wire [24:0] raw_q = {raw_pair[SAMPLE_MSB-16], raw_pair[SAMPLE_MSB-16 -: 16], 8'b0};
            reg [24:0] carrier_i, carrier_q;
            reg [35:0] carrier_coeff;
            wire [49:0] carrier_product;

            assign raw_iq[sample_lane] = {raw_i, raw_q};
            iq_czt_carrier_rom carrier_lut (clk, pre_issue, phase_addr, carrier);
            iq_czt_cmul shift_to_zoom (clk, loading_fine, {carrier_i, carrier_q}, carrier_coeff,
                                      carrier_product);
            iq_czt_cmul apply_input_chirp (clk, loading_fine, carrier_product, chirp_pipe[3],
                                          pre_product[sample_lane]);

            always @(posedge clk) if (loading_fine) begin
                // Separate the block RAM read and sign correction from the DSP multiply.
                carrier_i <= phase_sign[sample_lane] ? -raw_i : raw_i;
                carrier_q <= phase_sign[sample_lane] ? -raw_q : raw_q;
                carrier_coeff <= carrier;
                chirp_pipe[0] <= chirps[71 - 36 * sample_lane -: 36];
                chirp_pipe[1] <= chirp_pipe[0];
                chirp_pipe[2] <= chirp_pipe[1];
                chirp_pipe[3] <= chirp_pipe[2];
            end
        end
    endgenerate

    wire coarse_write = loading_coarse && load_valid[0];
    wire fine_write = loading_fine && load_valid[7];

    // DIF output and inverse DIT input use the same bit-reversed layout.
    // The constant kernel ROM follows that layout, so multiplication can
    // overwrite the bins in place. Conjugation permits an ordinary DIT FFT
    // to implement the inverse; its conjugated output has the same magnitude.
    reg [10:0] host_count;
    reg [6:0] host_valid;
    reg [9:0] host_tag [0:6];
    wire scanning = state == SCAN_COARSE || state == SCAN_FINE;
    wire kernel_pass = state == APPLY_KERNEL;
    wire [9:0] host_stop = state == SCAN_COARSE ? 10'd230 :
                           state == SCAN_FINE ? 10'd511 : 10'd1023;
    wire host_issue = (scanning || kernel_pass) && host_count <= {1'b0, host_stop};
    wire [49:0] fft_q0, fft_q1;
    wire [71:0] kernel_rom_data;
    reg [71:0] kernel_d1, kernel_d2, kernel_coeff;
    wire [49:0] kernel_product0, kernel_product1;
    wire [24:0] inverse_im0 = -kernel_product0[24:0];
    wire [24:0] inverse_im1 = -kernel_product1[24:0];
    wire fft_done;
    wire fft_start = state == START_COARSE || state == START_FINE || state == START_INVERSE;

    iq_czt_kernel_rom kernel_lut (clk, kernel_pass && host_issue, host_count[9:0], kernel_rom_data);
    always @(posedge clk) if (kernel_pass) begin
        kernel_d1 <= kernel_rom_data;
        kernel_d2 <= kernel_d1;
        kernel_coeff <= kernel_d2;
    end
    iq_czt_cmul apply_kernel0 (clk, kernel_pass, fft_q0, kernel_coeff[71:36], kernel_product0);
    iq_czt_cmul apply_kernel1 (clk, kernel_pass, fft_q1, kernel_coeff[35:0], kernel_product1);
    iq_czt_fft2048 transform (
        .clk(clk), .reset(run_reset), .start(fft_start), .mode_dif(state == START_FINE),
        .mode_unscaled(state == START_INVERSE), .done(fft_done),
        .host_re(host_issue), .host_read_group(host_count[9:0]), .host_q0(fft_q0), .host_q1(fft_q1),
        .host_we(coarse_write || fine_write || (kernel_pass && host_valid[6])),
        .host_write_reversed(loading_coarse),
        .host_write_group(loading_coarse ? {1'b0, load_tag[0]} :
                          loading_fine ? {1'b0, load_tag[7]} : host_tag[6]),
        .host_d0(loading_coarse ? raw_iq[0] :
                 loading_fine ? pre_product[0] : {kernel_product0[49:25], inverse_im0}),
        .host_d1(loading_coarse ? raw_iq[1] :
                 loading_fine ? pre_product[1] : {kernel_product1[49:25], inverse_im1})
    );

    wire [49:0] power0, power1;
    iq_czt_power power_lane0 (clk, scanning, fft_q0, power0);
    iq_czt_power power_lane1 (clk, scanning, fft_q1, power1);
    wire [10:0] index0 = {host_tag[5], 1'b0};
    wire [10:0] index1 = {host_tag[5], 1'b1};
    // At either band edge the CZT grid crosses the requested passband.
    // Restrict the peak comparison to points inside 200 kHz..1.8 MHz.
    wire [10:0] scan_min = state == SCAN_COARSE ? 11'd52 :
                          coarse_peak == 52 ? 11'd103 : 11'd0;
    wire [10:0] scan_max = state == SCAN_COARSE ? 11'd460 :
                          coarse_peak == 460 ? 11'd920 : 11'd1023;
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
    reg [38:0] fine_millihz_q16;
    wire [38:0] fine_millihz_round = fine_millihz_q16 + 39'd32768;
    wire [31:0] frame_frequency = peak_power != 0 ?
        coarse_millihz + {9'b0, fine_millihz_round[38:16]} : 32'b0;
    wire [31:0] frame_bins = {6'b0, peak_bin[9:0], 5'b0, coarse_peak};
    wire [31:0] frame_cycles = elapsed + 1'b1;
    wire [127:0] frame_result = {frame_cycles, frame_bins, 7'b0, sqrt_root, frame_frequency};

    integer p;
    always @(posedge clk) begin
        if (run_reset) begin
            load_valid <= 0;
            host_valid <= 0;
            pair_valid <= 0;
        end else begin
            load_valid <= {load_valid[6:0], load_issue};
            host_valid <= {host_valid[5:0], host_issue};
            if (load_issue) begin
                raw_pair <= input_frame[load_count[8:0]];
                phase_sign <= {phase_odd[10], phase_even[10]};
            end
            load_tag[0] <= load_count[8:0];
            for (p = 1; p < 8; p = p + 1) load_tag[p] <= load_tag[p-1];
            host_tag[0] <= host_count[9:0];
            for (p = 1; p < 7; p = p + 1) host_tag[p] <= host_tag[p-1];

            pair_valid <= scanning && host_valid[5] && (accept0 || accept1);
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
        if (run_reset) begin
            state <= IDLE;
            capture_request <= 0;
            czt_scope <= 0;
            second_frame <= 0;
            initial_gain_requested <= 0;
            result_done <= 0;
            result_sequence <= 0;
            valid1 <= 0;
            valid2 <= 0;
            result1 <= 0;
            result2 <= 0;
        end else begin
            if (gain_start) initial_gain_requested <= 1;
            if (clear_done) result_done <= 0;
            if (state >= LOAD_COARSE && state <= SQRT_RESULT)
                elapsed <= elapsed + 1'b1;
            if (load_issue) load_count <= load_count + 1'b1;
            if (pre_issue) begin
                phase_even <= phase_even + phase_step;
                phase_odd <= phase_odd + phase_step;
            end
            if (host_issue) host_count <= host_count + 1'b1;
            if (scanning && pair_valid && (peak_bin == 2047 || pair_power > peak_power)) begin
                peak_power <= pair_power;
                peak_bin <= pair_bin;
            end
            case (state)
                IDLE: if (start) begin
                    capture_request <= 1;
                    second_frame <= 0;
                    result_done <= 0;
                    state <= ACQUIRE;
                end
                ACQUIRE: begin
                    if (capture_started_sync[1]) czt_scope <= 1;
                    if (capture_finished) begin
                        capture_request <= 0;
                        elapsed <= 0;
                        load_count <= 0;
                        state <= LOAD_COARSE;
                    end
                end
                LOAD_COARSE: if (coarse_write && load_tag[0] == 511) state <= START_COARSE;
                START_COARSE: state <= FFT_COARSE;
                FFT_COARSE: if (fft_done) begin
                    host_count <= 11'd26;
                    peak_bin <= 2047;
                    peak_power <= 0;
                    state <= SCAN_COARSE;
                end
                SCAN_COARSE: if (host_valid[6] && host_tag[6] == host_stop) state <= PICK_COARSE;
                PICK_COARSE: begin
                    coarse_peak <= peak_bin;
                    zoom_start <= peak_bin - 1'b1;
                    load_count <= 0;
                    phase_even <= 0;
                    phase_odd <= peak_bin - 1'b1;
                    state <= LOAD_FINE;
                end
                LOAD_FINE: if (fine_write && load_tag[7] == 511) state <= START_FINE;
                START_FINE: state <= FFT_FINE;
                FFT_FINE: if (fft_done) begin
                    host_count <= 0;
                    state <= APPLY_KERNEL;
                end
                APPLY_KERNEL: if (host_valid[6] && host_tag[6] == host_stop) state <= START_INVERSE;
                START_INVERSE: state <= IFFT;
                IFFT: if (fft_done) begin
                    host_count <= 0;
                    peak_bin <= 2047;
                    peak_power <= 0;
                    state <= SCAN_FINE;
                end
                SCAN_FINE: if (host_valid[6] && host_tag[6] == host_stop) state <= PREP_RESULT;
                PREP_RESULT: begin
                    sqrt_input <= peak_power;
                    sqrt_step <= 0;
                    sqrt_root <= 0;
                    sqrt_remainder <= 0;
                    // At 8 MSPS, the coarse spacing is 3906250 mHz
                    // and the fine spacing is 7812500 / 1023 mHz (Q16).
                    coarse_millihz <= zoom_start * 22'd3906250;
                    fine_millihz_q16 <= peak_bin[9:0] * 29'd500488759;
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
                    if (!second_frame) begin
                        if (gain_ready && !capture_ack_sync[1]) begin
                            first_frame_result <= frame_result;
                            first_frame_valid <= |peak_power;
                            capture_request <= 1;
                            second_frame <= 1;
                            state <= ACQUIRE;
                        end
                    end else if (gain_ready) begin
                        result1 <= first_frame_result;
                        result2 <= frame_result;
                        valid1 <= first_frame_valid;
                        valid2 <= |peak_power;
                        result_sequence <= result_sequence + 1'b1;
                        result_done <= 1;
                        czt_scope <= 0;
                        state <= IDLE;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule

// AD9361 4-wire SPI, mode 1. Read RX1's manual gain register, preserve its
// unrelated high bit, write the full-table gain index, and verify readback.
module czt_ad9361_gain_spi (
    input wire clk, reset, enabled, start, high_gain,
    output wire busy,
    output reg error, csn, sclk, mosi,
    input wire miso
);
    localparam [2:0] IDLE = 0, SHIFT = 1, HOLD_CS = 2, CS_GAP = 3, SETTLE = 4;
    localparam [15:0] READ_GAIN = 16'h0109, WRITE_GAIN = 16'h8109;
    // At the application's 999 MHz LO, the 0–1.3 GHz full gain table
    // maps 15 and 50 dB to indices 18 and 53 respectively.
    localparam [6:0] GAIN_15_DB = 7'd18, GAIN_50_DB = 7'd53;
    reg [2:0] state = IDLE;
    reg [1:0] operation;
    reg [6:0] gain_index;
    reg [7:0] write_value, rx_shift;
    reg [23:0] tx_shift;
    reg [4:0] bits_left;
    reg [2:0] divider;
    reg [10:0] settle_count;
    (* ASYNC_REG = "TRUE" *) reg [1:0] miso_sync;
    assign busy = state != IDLE;

    // MISO changes after the external rising SCLK edge. Sample it through
    // two fabric clocks before consuming it on the falling edge.
    always @(posedge clk) miso_sync <= {miso_sync[0], miso};

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            csn <= 1;
            sclk <= 0;
            mosi <= 0;
            error <= 0;
        end else begin
            if (!enabled) error <= 0;
            if (state != IDLE) divider <= divider - 1'b1;
            case (state)
                IDLE: if (start && !error) begin
                    gain_index <= high_gain ? GAIN_50_DB : GAIN_15_DB;
                    operation <= 0;
                    tx_shift <= {READ_GAIN, 8'b0};
                    bits_left <= 24;
                    divider <= 7;
                    csn <= 0;
                    state <= SHIFT;
                end
                SHIFT: if (divider == 0) begin
                    // Eight 150 MHz clocks per half period give 9.375 MHz.
                    sclk <= !sclk;
                    if (!sclk) begin
                        mosi <= tx_shift[23];
                        tx_shift <= {tx_shift[22:0], 1'b0};
                    end else begin
                        rx_shift <= {rx_shift[6:0], miso_sync[1]};
                        bits_left <= bits_left - 1'b1;
                        if (bits_left == 1) state <= HOLD_CS;
                    end
                end
                HOLD_CS: if (divider == 0) begin
                    csn <= 1;
                    if (operation == 2) begin
                        if (rx_shift == write_value) begin
                            settle_count <= 1499; // 10 us at 150 MHz
                            state <= SETTLE;
                        end else begin
                            error <= 1;
                            state <= IDLE;
                        end
                    end else begin
                        if (operation == 0) write_value <= {rx_shift[7], gain_index};
                        operation <= operation + 1'b1;
                        state <= CS_GAP;
                    end
                end
                CS_GAP: if (divider == 0) begin
                    tx_shift <= operation == 1 ? {WRITE_GAIN, write_value} : {READ_GAIN, 8'b0};
                    bits_left <= 24;
                    csn <= 0;
                    state <= SHIFT;
                end
                SETTLE: begin
                    settle_count <= settle_count - 1'b1;
                    if (settle_count == 0) state <= IDLE;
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
