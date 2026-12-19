# AD9361 IQ peak estimator for Zynq-7020

`iq_fft_czt_axi` captures one frame per accepted hardware trigger or software START and publishes one peak through AXI4-Lite. Add the three Verilog source files in this folder to Vivado. The ROMs are part of the Verilog sources, so the build needs no coefficient files on a separate search path.

## Algorithm and timing

1. Capture 1,024 signed 16-bit I/Q pairs on `adc_clk` at a valid sample rate of **4 MS/s**. Each pair becomes one complex sample, **I + jQ**. An acquisition takes about **256 µs** once valid samples arrive.
2. Zero-pad to 2,048 points and run a coarse FFT. Compare squared magnitudes at positive-frequency bins selected by the PS. The defaults are bins 103 through 921 inside **200 kHz–1.8 MHz**. The coarse spacing is **1,953.125 Hz**.
3. Use the original, unpadded frame for a 1,024-point Bluestein CZT. If the coarse winner is bin *b*, the CZT starts at bin *b − 1* and ends at bin *b + 1*, inclusive. The exact spacing is `3906.25 / 1023 Hz` (approximately **3.818426 Hz**). The peak scan considers only grid points inside the programmed passband.
4. Publish the winning frequency and magnitude together. Magnitude is `abs(sum of IQ demodulated at the winning frequency) / 1024` in ADC counts. This is a rectangular-window peak estimate. The CZT grid spacing is distinct from the accuracy on noisy or interfering signals and from the ability to resolve nearby tones. Frequency is positive complex baseband relative to the receiver LO.

One 16-lane, radix-2 FFT engine performs the coarse DIT FFT, the CZT DIF FFT and the inverse DIT FFT. Each stage processes 64 batches of 16 butterflies through a 32-bank in-place store inferred as block RAM. This halves the butterfly datapaths and the bank-routing width compared with the previous 32-lane design. The ADC capture RAM packs consecutive IQ samples in pairs. The coarse load writes two bit-reversed samples per clock and the fine load writes two chirped samples per clock. Both forward transforms supply zero padding directly in their first butterfly stage, so they can begin as soon as loading finishes.

The bit-reversed DIF output matches the inverse DIT input. The kernel ROM uses that layout and is computed once offline. Conjugation reuses forward twiddles for the inverse. The unit-magnitude output chirp does not affect the peak search.

The forward transforms load samples multiplied by 256 and divide by two in ten stages, giving a net transform scale of 1/4. The kernel ROM includes 1/2048 scaling and the inverse engine is unnormalized. Thus the fine convolution magnitude is the tone magnitude in counts multiplied by 256. Internal data are signed 25-bit complex components with signed 18-bit coefficient components. The FFT lanes implement 64 real 25×18 multiplies and the carrier, chirp and kernel implement another 24. Magnitude and frequency arithmetic add further DSP use.

RTL simulation measured **5,443 processing cycles**, or **36.29 µs at 150 MHz**, from the synchronized capture-complete indication to DONE. The FFT bank outputs are registered before the lane muxes, and the host read mux is split across two registered stages before the magnitude and kernel DSPs. The regression checks ADC valid gating, frequency and amplitude, repeat captures, and simultaneous accesses to each FFT RAM bank. The cycle count excludes acquisition and AXI transaction overhead. Rebuild and route the updated design to verify setup and hold timing.

## Rebuild the existing AntSDR project

1. Open `antsdre200.xpr` and its **system** block design. If Vivado was open before the project update, close and reopen the project so it loads the new implementation constraints. The project references the three RTL files and `capture_cdc.xdc`, and has `iq_fft_czt_axi_0` connected to RX0, the 150 MHz Clocking Wizard output and the PS AXI fabric. The existing register base address is `0x43C00000` in **Address Editor**.
2. Run the wiring command below to refresh the CZT module, add the separate trigger generator, connect the external ports, and regenerate the HDL wrapper. [Vivado 2021.1 module-reference guide](https://docs.amd.com/r/2021.1-English/ug994-vivado-ip-subsystems/Editing-the-RTL-Module-After-Instantiation)
3. In **Design Runs**, reset the old `system_iq_fft_czt_axi_0_0_synth_1` run and the top-level synthesis and implementation runs. Select **Generate Bitstream** to rebuild with the new netlist.
4. Check **Report Utilization** for the FFT banks in block RAM. In the routed **Timing Summary**, verify nonnegative setup and hold slack at the 150 MHz clock. Review **Report Exceptions** to confirm that `capture_cdc.xdc` matches the request, acknowledge, and capture-start synchronizers' first-stage D pins and the ADC reset synchronizer's two PRE pins. The synchronizers' Q-to-D paths remain timed.

## Measure capture and processing on J30

Run this in the Vivado Tcl Console with `antsdre200.xpr` open before rebuilding the bitstream.

```tcl
source [file join [get_property DIRECTORY [current_project]] iq_fft_czt connect_scope.tcl]
```

Probe **J30 pin 4 (FPGA U7)** for the 1 kHz square wave. The `czt_trigger_1khz_0` block toggles every 75,000 cycles of the shared 150 MHz clock, yielding 500 µs high and 500 µs low. Each rising edge requests a 1,024-sample frame while the CZT is idle. The ADC handshake starts capture on the next valid I/Q pair after the request reaches the ADC clock domain. Edges that arrive while the CZT is busy are skipped. Acquisition and processing take about 292 µs at 4 MS/s.

Probe J30 pin 3 (FPGA V5) with respect to board ground and trigger on the rising edge. The signal rises within about three 150 MHz clocks of the first accepted IQ sample and falls on the clock that publishes DONE. The high pulse covers acquisition and processing, roughly **292 µs** at 4 MS/s with the 150 MHz processing clock. Read the processing cycle register at offset `0x14` for the processing-only interval.

## Add the RTL in Vivado

1. Open the Zynq-7020 project and choose **Add Sources → Add or Create Design Sources**. Add `iq_fft_czt_axi.v`, `iq_czt_fft2048.v` and `iq_fft_czt_roms.v`. Keep the board's existing system wrapper as the design top.
2. Open the **system** block design. Right-click the canvas, select **Add Module**, and choose `iq_fft_czt_axi`. Vivado should show an AXI4-Lite interface named `S_AXI`, with the RX0 data exposed as two 16-bit buses. [AMD's Module Reference interface guide](https://docs.amd.com/r/2021.1-English/ug994-vivado-ip-subsystems/Inferring-Control-Signals-in-a-RTL-Module)
3. Connect the RX0 ports below to the AD9361 block. The clock pin is spelled `l_clk` (lowercase L). It can fan out to the new block alongside its existing connection to the AD9361 core's `clk` input. Capture accepts a pair only on cycles when both valid signals are high. [Analog Devices AXI AD9361 port reference](https://developer.analog.com/docs/hdl/library/axi_ad9361/index.html)

   | New block pin | AD9361 pin |
   |---|---|
   | `adc_clk` | `l_clk` |
   | `adc_rst` | `rst` (active high) |
   | `adc_valid_i0` | `adc_valid_i0` |
   | `adc_valid_q0` | `adc_valid_q0` |
   | `adc_data_i0[15:0]` | `adc_data_i0[15:0]` |
   | `adc_data_q0[15:0]` | `adc_data_q0[15:0]` |

4. Configure the AD9361 RX stream for **4 MS/s**. This is the rate of valid IQ pairs, which can differ from the frequency of `l_clk`. The frequency grid assumes this exact sample rate. START waits in ACQUIRING for a complete valid frame. If the valid signals stop, capture waits until they resume or the peripheral is reset.
5. Connect `s_axi_aclk` to a **150 MHz** fabric clock and `s_axi_aresetn` to an active-low peripheral reset synchronized to it. One option is a Clocking Wizard driven by the existing fabric clock, with a Processor System Reset block driven by the 150 MHz output and qualified by the wizard's `locked` signal. Connect `S_AXI` to the PS GP0 AXI fabric. If the GP0 fabric remains at 100 MHz, put an AXI Clock Converter between the 100 MHz interconnect output and the new 150 MHz slave, with each side's own clock/reset.
6. In **Address Editor**, assign an unused base address to the new slave and record it for Vitis. Validate the design and generate output products. Adapt the synchronizer exceptions in `capture_cdc.xdc` to the instance's synthesized hierarchy and add the file as an implementation-only constraint. After synthesis and routing, check 150 MHz setup and hold slack, resource use and **Report CDC** at system level.

## AXI4-Lite register map

Offsets are byte offsets from the base address assigned in Vivado. Use aligned 32-bit accesses.

| Offset | Name | Fields |
|---:|---|---|
| `0x00` | CONTROL | Write bit 0 = START, bit 1 = clear sticky DONE. Commands require byte strobe 0. START while BUSY returns a slave error. Reads return zero. |
| `0x04` | STATUS | Bit 0 BUSY, bit 1 DONE, bit 2 ACQUIRING, bit 3 RESULT_VALID. An accepted START clears DONE and RESULT_VALID. A zero-power frame completes with RESULT_VALID clear. |
| `0x08` | FREQUENCY_MILLIHZ | Unsigned millihertz. Divide by 1,000 for Hz. |
| `0x0C` | AMPLITUDE_Q8 | Unsigned amplitude in ADC counts × 256. Divide by 256 for ADC counts. |
| `0x10` | BINS | Coarse bin in bits [10:0]. Fine bin in bits [25:16]. |
| `0x14` | PROCESSING_CYCLES | Clock cycles at `s_axi_aclk` for the completed frame after capture. |
| `0x18` | CORE_ID | `0x435A5402` for this register map. |
| `0x1C` | SEARCH_LOW | Stage the first coarse bin [9:0] and minimum fine index [19:10]. |
| `0x20` | SEARCH_HIGH | Write the last coarse bin [9:0] and maximum fine index [19:10] to commit both edges. |

In Vitis, call `czt_set_search_band(100000U, 1900000U)` to program inclusive limits in Hz. The main loop also checks `search_freq_low` and `search_freq_high` for changes. Use the setter to change both together. It returns -1 and leaves the hardware unchanged for unordered limits, frequencies outside 0–2 MHz, or a range containing no usable coarse bin (1–1023) or fine point.

Use full-word writes in LOW then HIGH order. Reads return the committed pair. Each frame samples the last committed pair at start, so a simultaneous commit applies to the following frame. Fine limits apply only when the corresponding coarse edge wins. A completed result may still belong to the prior band.

With periodic triggering, the PS can poll DONE and read STATUS and the result registers before the next accepted trigger clears DONE. For software-triggered operation with the trigger input held low, wait for BUSY to clear, write 1 to CONTROL, and poll DONE. The result registers update together on completion.

## Reproduce the checks

Run the RTL test from the `iq_fft_czt` directory with Icarus Verilog.

```sh
iverilog -g2012 -Wall -s tb_iq_fft_czt_axi -o /tmp/tb_iq_fft_czt \
  iq_fft_czt_axi.v iq_czt_fft2048.v iq_fft_czt_roms.v czt_trigger_1khz.v sim/tb_iq_fft_czt_axi.sv
vvp /tmp/tb_iq_fft_czt
```

Run the standalone synthesis and implementation from a Vivado command prompt. The arguments are the report directory and the ADC clock period in ns. The 62.5 ns example is a 16 MHz ADC interface clock; substitute the actual `l_clk` period. This isolates the block's internal timing. Use the full project's routed reports to verify clocking, interfaces, resources and timing when integrated. [AMD's timing summary guide](https://docs.amd.com/r/2021.2-English/ug835-vivado-tcl-commands/report_timing_summary)

```sh
vivado -mode batch -source iq_fft_czt/verify_ooc.tcl -tclargs iq_czt_ooc 62.5
```

The source includes precomputed coefficients. Run `python3 iq_fft_czt/generate_roms.py` from the project directory to reproduce the ROM Verilog.
