`timescale 1ns/1ps

module tb_iq_fft_czt_axi;
    reg clk = 0, adc_clk = 0, rst_n = 0, adc_rst = 1;
    always #3.333 clk = ~clk;
    always #15.625 adc_clk = ~adc_clk;

    reg vi = 0, vq = 0;
    reg [15:0] i_data = 0, q_data = 0;
    reg [5:0] awaddr = 0, araddr = 0;
    reg awvalid = 0, wvalid = 0, arvalid = 0, bready = 0, rready = 0;
    reg [31:0] wdata = 0;
    reg [3:0] wstrb = 0;
    wire awready, wready, bvalid, arready, rvalid;
    wire [31:0] rdata;
    wire [1:0] bresp, rresp;
    wire czt_scope, trigger_in;
    wire spi_owner, spi_csn, spi_clk, spi_mosi;
    reg spi_miso = 0;
    reg [7:0] radio_gain = 8'h80;
    reg corrupt_readback = 0;
    reg [23:0] spi_word;
    integer spi_bits, gain_writes = 0;
    reg trigger_resetn = 0;
    czt_trigger_1khz trigger_generator (
        .clk(clk), .resetn(trigger_resetn), .trigger_out(trigger_in)
    );
    realtime first_sample_ns, last_sample_ns, scope_rise_ns, scope_fall_ns;

    iq_fft_czt_axi dut (
        .s_axi_aclk(clk), .s_axi_aresetn(rst_n), .adc_clk(adc_clk), .adc_rst(adc_rst),
        .adc_valid_i0(vi), .adc_valid_q0(vq), .adc_data_i0(i_data), .adc_data_q0(q_data),
        .czt_scope(czt_scope), .trigger_in(trigger_in),
        .czt_spi_owner(spi_owner), .czt_spi_csn(spi_csn), .czt_spi_clk(spi_clk),
        .czt_spi_mosi(spi_mosi), .czt_spi_miso(spi_miso),
        .s_axi_awaddr(awaddr), .s_axi_awprot(3'b0), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arprot(3'b0), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp), .s_axi_rvalid(rvalid), .s_axi_rready(rready)
    );

    always @(negedge spi_csn) begin
        if (!spi_owner || spi_clk) $fatal(1, "Bad SPI ownership or clock idle state");
        spi_bits = 0;
        spi_word = 0;
    end

    always @(posedge spi_clk)
        if (!spi_csn && spi_bits >= 16)
            spi_miso <= (corrupt_readback && spi_bits == 23) ?
                        !radio_gain[23-spi_bits] : radio_gain[23-spi_bits];

    always @(negedge spi_clk)
        if (!spi_csn) begin
            spi_word = {spi_word[22:0], spi_mosi};
            spi_bits = spi_bits + 1;
        end

    always @(posedge spi_csn)
        if (rst_n && spi_owner) begin
            if (spi_bits != 24) $fatal(1, "Wrong SPI transfer length: %0d", spi_bits);
            case (spi_word[23:8])
                16'h0109: ;
                16'h8109: begin
                    if (spi_word[7] !== 1 || (spi_word[6:0] != 18 && spi_word[6:0] != 53))
                        $fatal(1, "Unexpected gain write %h", spi_word);
                    radio_gain = spi_word[7:0];
                    gain_writes = gain_writes + 1;
                end
                default: $fatal(1, "Bad SPI command %h", spi_word);
            endcase
        end

    always @(posedge adc_clk) begin
        if (dut.capture_beat &&
            radio_gain[6:0] !== (dut.second_frame ? 7'd53 : 7'd18))
            $fatal(1, "Sampling at the wrong RX1 gain index");
        if (dut.capture_beat && dut.capture_index == 0) first_sample_ns = $realtime;
        if (dut.capture_beat && dut.capture_index == 1023) last_sample_ns = $realtime;
    end
    always @(posedge czt_scope) begin
        scope_rise_ns = $realtime;
        if (first_sample_ns == 0 || scope_rise_ns < first_sample_ns ||
            scope_rise_ns - first_sample_ns >= 20.0)
            $fatal(1, "Scope marker did not rise within three AXI clocks of the first sample");
    end
    always @(negedge czt_scope)
        if (rst_n) scope_fall_ns = $realtime;

    // The block RAM banks rely on collision-free scheduling.
    for (genvar bank = 0; bank < 32; bank++) begin : check_bank
        always @(posedge clk) begin
            if (rst_n && dut.transform.banks[bank].read_en &&
                (dut.transform.valid[8] || dut.transform.banks[bank].host_hit) &&
                dut.transform.banks[bank].raddr == dut.transform.banks[bank].waddr)
                $fatal(1, "FFT RAM read/write collision in bank %0d", bank);
        end
    end

    task automatic axi_write(
        input [5:0] address, input [31:0] data, input [3:0] strobe,
        input [1:0] expected, input bit data_first
    );
        fork
            begin
                repeat (data_first ? 4 : 1) @(negedge clk);
                awaddr = address;
                awvalid = 1;
                do @(posedge clk); while (!awready);
                @(negedge clk);
                awvalid = 0;
            end
            begin
                repeat (data_first ? 1 : 4) @(negedge clk);
                wdata = data;
                wstrb = strobe;
                wvalid = 1;
                do @(posedge clk); while (!wready);
                @(negedge clk);
                wvalid = 0;
            end
        join
        repeat (3) @(negedge clk);
        if (!bvalid || bresp !== expected) $fatal(1, "write %h response %b", address, bresp);
        bready = 1;
        @(negedge clk);
        bready = 0;
    endtask

    task automatic axi_read(input [5:0] address, input [1:0] expected, output [31:0] data);
        @(negedge clk);
        araddr = address;
        arvalid = 1;
        do @(posedge clk); while (!arready);
        @(negedge clk);
        arvalid = 0;
        repeat (3) @(negedge clk);
        if (!rvalid || rresp !== expected) $fatal(1, "read %h response %b", address, rresp);
        data = rdata;
        rready = 1;
        @(negedge clk);
        rready = 0;
    endtask

    task automatic frame(input real hz, input integer level, input integer mirror);
        real phase;
        integer n, v_i, v_q;
        begin
            // The first beat has only Q valid and must be ignored.
            @(negedge adc_clk);
            i_data = 16'h7fff;
            q_data = 16'h7fff;
            vq = 1;
            @(negedge adc_clk);
            vq = 0;
            for (n = 0; n < 1024; n = n + 1) begin
                @(negedge adc_clk);
                i_data = 16'h8000;
                q_data = 16'h7fff;
                vi = n % 32 == 1;
                vq = n % 32 == 3;
                @(negedge adc_clk);
                vi = 0;
                vq = 0;
                @(negedge adc_clk);
                phase = 6.283185307179586 * hz * n / 8000000.0 + 0.23;
                v_i = $rtoi((level + mirror) * $cos(phase));
                v_q = $rtoi((level - mirror) * $sin(phase));
                i_data = v_i[15:0];
                q_data = v_q[15:0];
                vi = 1;
                vq = 1;
                @(negedge adc_clk);
                vi = 0;
                vq = 0;
            end
            if (last_sample_ns - first_sample_ns != 127875.0)
                $fatal(1, "Capture did not take 1024 valid samples at 8 MSPS");
        end
    endtask

    task automatic check_peak(input [5:0] base, input real hz, input integer level,
                              input bit valid);
        reg [31:0] frequency, amplitude, bin_word, cycles;
        real freq_error, amp_error;
        begin
            axi_read(base, 0, frequency);
            axi_read(base + 4, 0, amplitude);
            axi_read(base + 8, 0, bin_word);
            axi_read(base + 12, 0, cycles);
            $display("input %.3f Hz, result %.3f Hz, magnitude %.3f counts, bins %0d/%0d, cycles %0d",
                hz, frequency / 1000.0, amplitude / 256.0, bin_word[10:0], bin_word[25:16], cycles);
            if (cycles == 0 || cycles >= 7500) $fatal(1, "processing exceeded cycle budget");
            if (level != 0) begin
                freq_error = frequency / 1000.0 - hz;
                amp_error = amplitude / 256.0 - level;
                if (!valid || freq_error > 12.0 || freq_error < -12.0 ||
                    amp_error < -10.0 || amp_error > 10.0)
                    $fatal(1, "incorrect tone result");
            end else if (valid || frequency !== 0 || amplitude !== 0) begin
                $fatal(1, "incorrect result for a zero frame");
            end
        end
    endtask

    integer completed_pairs = 0;
    task automatic run_pair(input real low_hz, input integer low_level, input integer low_mirror,
                            input real high_hz, input integer high_level, input integer high_mirror,
                            input bit hardware_start);
        reg [31:0] status, seq, previous_low, current_low;
        integer prior_writes;
        begin
            prior_writes = gain_writes;
            first_sample_ns = 0;
            scope_rise_ns = 0;
            scope_fall_ns = 0;
            axi_read(8, 0, previous_low);
            if (hardware_start) begin
                @(posedge trigger_in);
                wait (dut.capture_request);
            end else begin
                axi_write(0, 1, 4'hf, 0, 1);
            end
            axi_read(4, 0, status);
            if (status[2:0] !== 5) $fatal(1, "expected BUSY and ACQUIRING, got %h", status);
            if (czt_scope !== 0) $fatal(1, "Scope marker rose before the first sample");
            axi_write(0, 1, 4'hf, 2, 0);
            frame(low_hz, low_level, low_mirror);
            wait (!dut.capture_request);
            axi_read(4, 0, status);
            if (status[2:0] !== 1 || czt_scope !== 1)
                $fatal(1, "expected BUSY and scope high during first processing");
            wait (dut.capture_request);
            axi_read(8, 0, current_low);
            axi_read('h30, 0, seq);
            if (current_low !== previous_low || seq !== completed_pairs || dut.result_done)
                $fatal(1, "published an incomplete result pair");
            frame(high_hz, high_level, high_mirror);
            wait (!dut.capture_request);
            wait (dut.result_done);
            @(negedge clk);
            if (gain_writes != prior_writes + 2 || radio_gain[6:0] !== 7'd18)
                $fatal(1, "Expected one switch to 50 dB and one restore to 15 dB");
            if (czt_scope !== 0 || scope_fall_ns == 0)
                $fatal(1, "Scope marker did not fall when DONE was published");
            $display("pair scope pulse %.3f us", (scope_fall_ns - scope_rise_ns) / 1000.0);
            axi_read(4, 0, status);
            if (status[2:0] !== 2) $fatal(1, "incorrect status after pair completion");
            check_peak('h08, low_hz, low_level, status[3]);
            check_peak('h20, high_hz, high_level, status[4]);
            completed_pairs = completed_pairs + 1;
            axi_read('h30, 0, seq);
            if (seq !== completed_pairs) $fatal(1, "sequence did not advance once per pair");
            axi_write(0, 2, 4'h1, 0, 0);
            axi_read(4, 0, status);
            if (status[1:0] !== 0) $fatal(1, "DONE did not clear");
        end
    endtask

    integer clock_cycles = 0;
    integer last_transition;
    always @(posedge clk)
        clock_cycles = clock_cycles + 1;
    always @(negedge clk)
        if (!trigger_resetn) last_transition = clock_cycles;
    always @(trigger_in)
        if (trigger_resetn) begin
            if (clock_cycles - last_transition != 75000)
                $fatal(1, "Incorrect trigger half period");
            last_transition = clock_cycles;
        end

    reg [31:0] data;
    initial begin
        repeat (5) @(negedge adc_clk);
        rst_n = 1;
        adc_rst = 0;
        axi_read(24, 0, data);
        if (data !== 32'h435a5404) $fatal(1, "incorrect core ID");
        axi_read(28, 0, data);
        if (data !== 0 || spi_owner) $fatal(1, "PS must start with SPI ownership");
        axi_write(0, 1, 4'hf, 2, 0);
        axi_write(28, 1, 4'h1, 0, 0);
        wait (dut.gain_ready);
        if (!spi_owner || gain_writes != 1 || radio_gain[6:0] !== 7'd18)
            $fatal(1, "Expected verified 15 dB gain before accepting triggers");
        axi_read('h34, 2, data);
        axi_write(4, 0, 4'hf, 2, 0);
        axi_write(0, 1, 4'h0, 0, 0);
        axi_read(4, 0, data);
        if (data !== 0) $fatal(1, "START with disabled strobe changed the state");
        run_pair(499013.6, 12000, 0, 1267164.2, 32000, 0, 0);
        run_pair(200032.7, 8000, 0, 1799976.3, 11000, 0, 0);
        // A stronger negative-frequency image stays outside the search band.
        run_pair(1021370.1, 6000, 13000, 0.0, 0, 0, 0);
        @(negedge clk);
        #1 trigger_resetn = 1;
        run_pair(0.0, 0, 0, 499013.6, 12000, 0, 1);
        repeat (10) @(negedge clk);
        if (!trigger_in || dut.busy)
            $fatal(1, "A held-high trigger started a second frame");
        @(negedge trigger_in);
        repeat (10) @(negedge clk);
        if (dut.busy) $fatal(1, "A falling trigger started a frame");
        @(posedge trigger_in);
        repeat (2) @(negedge clk);
        if (!dut.capture_request) $fatal(1, "The next rising edge did not start a frame");

        // Reset in the middle of a capture and check that AXI waits for
        // the locally registered reset before serving a new request.
        rst_n = 0;
        trigger_resetn = 0;
        repeat (4) @(negedge clk);
        if (awready || wready || arready || dut.capture_request)
            $fatal(1, "AXI or capture active during reset");
        rst_n = 1;
        #1;
        if (awready || wready || arready)
            $fatal(1, "AXI ready before the local reset was released");
        axi_read('h18, 0, data);
        if (data !== 32'h435a5404) $fatal(1, "incorrect core ID after reset");
        axi_read('h30, 0, data);
        if (data !== 0) $fatal(1, "result sequence survived reset");

        corrupt_readback = 1;
        axi_write(28, 1, 4'h1, 0, 0);
        wait (dut.gain_error);
        axi_read(28, 0, data);
        if (data !== 5 || dut.capture_request)
            $fatal(1, "Failed gain readback must prevent capture");
        axi_write(28, 0, 4'h1, 0, 0);
        wait (!spi_owner);
        corrupt_readback = 0;
        axi_write(28, 1, 4'h1, 0, 0);
        wait (!spi_csn);
        axi_write(28, 0, 4'h1, 0, 0);
        if (!spi_owner) $fatal(1, "Releasing SPI during an FPGA transaction");
        wait (!spi_owner);
        if (!spi_csn || spi_clk) $fatal(1, "Released an active SPI bus");
        $display("PASS");
        $finish;
    end

    initial begin
        #4000000;
        $fatal(1, "simulation timeout");
    end
endmodule
