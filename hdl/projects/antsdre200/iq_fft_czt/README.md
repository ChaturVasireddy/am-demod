# AD9361 IQ peak estimator for Zynq-7020

`iq_fft_czt_axi` captures two RX1 frames per accepted hardware trigger or software START and publishes both peaks through AXI4-Lite. Add the three Verilog source files in this folder to Vivado. The ROMs are part of the Verilog sources, so the build needs no coefficient files on a separate search path.

## Algorithm and timing

1. Vitis initializes AD9361 in manual gain mode and hands the SPI pins to the FPGA. The FPGA sets RX1 to **15 dB** and verifies the gain register. A trigger then starts the first **1,024-sample capture at 8 MSPS**.
2. When the first **128 µs** capture ends, the FPGA starts its FFT/CZT and concurrently writes **50 dB** over SPI. It verifies the write and allows 10 µs to settle. The second 128 µs capture starts when both the first result and the new gain are ready.
3. When the second capture ends, the FPGA restores **15 dB** while processing the second frame. It publishes both results together through `axi_cpu_interconnect/M03_AXI` once the gain is ready for the next trigger.

The FPGA uses 9.375 MHz, 4-wire SPI to read, modify and verify AD9361 register `0x109` (RX1 manual gain). The full gain table for the application's 999 MHz LO maps 15 dB to index 18 and 50 dB to index 53. Vitis checks the table selection and LO range before handing off SPI. Qualify the 10 µs settling allowance on hardware. [AD9361 manual gain control](https://www.analog.com/media/en/technical-documentation/user-guides/ad9361.pdf#page=39)

For each frame, the coarse FFT pads to 2,048 points and searches bins **52 through 460** in the **200 kHz–1.8 MHz** band. The coarse spacing is **3,906.25 Hz**. The 1,024-point Bluestein CZT spans coarse bins `b − 1` through `b + 1` around the coarse winner. The fine spacing is `7812.5 / 1023 Hz` (approximately **7.63685 Hz**). At either band edge, the CZT scans only grid points inside the passband.

Frequency is positive complex baseband relative to the receiver LO. Magnitude is `abs(sum of IQ demodulated at the winning frequency) / 1024` in ADC counts. The CZT grid spacing describes the search grid. Signal noise and nearby tones affect the peak estimate.

One 16-lane, radix-2 FFT engine performs the coarse DIT FFT, the CZT DIF FFT and the inverse DIT FFT. Each stage processes 64 batches of 16 butterflies through a 32-bank in-place store inferred as block RAM. This halves the butterfly datapaths and the bank-routing width compared with the previous 32-lane design. The ADC capture RAM packs consecutive IQ samples in pairs. The coarse load writes two bit-reversed samples per clock and the fine load writes two chirped samples per clock. Both forward transforms supply zero padding directly in their first butterfly stage, so they can begin as soon as loading finishes.

The bit-reversed DIF output matches the inverse DIT input. The kernel ROM uses that layout and is computed once offline. Conjugation reuses forward twiddles for the inverse. The unit-magnitude output chirp does not affect the peak search.

The forward transforms load samples multiplied by 256 and divide by two in ten stages, giving a net transform scale of 1/4. The kernel ROM includes 1/2048 scaling and the inverse engine is unnormalized. Thus the fine convolution magnitude is the tone magnitude in counts multiplied by 256. Internal data are signed 25-bit complex components with signed 18-bit coefficient components. The FFT lanes implement 64 real 25×18 multiplies and the carrier, chirp and kernel implement another 24. Magnitude and frequency arithmetic add further DSP use.

RTL simulation measured **5,238 processing cycles per frame** (about **34.9 µs at 150 MHz**). The FFT bank outputs are registered before the lane muxes, and the host read mux is split across two registered stages before the magnitude and kernel DSPs. The regression checks 8 MSPS valid gating, paired frequency and amplitude, repeat triggers, SPI gain writes and readback, and FFT RAM bank collisions. The cycle count excludes acquisition. Rebuild and route the updated design to verify setup and hold timing.

## Rebuild the existing AntSDR project

1. Open `antsdre200.xpr` and its **system** block design. If Vivado was open before the project update, close and reopen the project so it loads the new implementation constraints. The project references the three RTL files and `capture_cdc.xdc`, and has `iq_fft_czt_axi_0` connected to RX0, the 150 MHz Clocking Wizard output and the PS AXI fabric. The existing register base address is `0x43C00000` in **Address Editor**.
2. Run the wiring command below to refresh the CZT module, connect the trigger, scope and SPI ports, and regenerate the HDL wrapper. [Vivado 2021.1 module-reference guide](https://docs.amd.com/r/2021.1-English/ug994-vivado-ip-subsystems/Editing-the-RTL-Module-After-Instantiation)
3. Disable **Incremental Implementation** for `impl_1` to clear the previous reference checkpoint. In **Design Runs**, reset the old `system_iq_fft_czt_axi_0_0_synth_1` run and the top-level synthesis and implementation runs. Select **Generate Bitstream** to rebuild with the new netlist. [Vivado incremental implementation settings](https://docs.amd.com/r/2021.1-English/ug904-vivado-implementation/Using-Incremental-Implementation-in-Project-Mode)
4. Check **Report Utilization** for the FFT banks in block RAM. In the routed **Timing Summary**, verify nonnegative setup and hold slack at the 150 MHz clock. Review **Report Exceptions** to confirm that `capture_cdc.xdc` matches the request, acknowledge, and capture-start synchronizers' first-stage D pins and the SPI MISO synchronizer's first-stage D pin, and the ADC reset synchronizer's two PRE pins. The synchronizers' Q-to-D paths remain timed.

## Measure capture and processing on J30

Run this in the Vivado Tcl Console with `antsdre200.xpr` open before rebuilding the bitstream.

```tcl
source [file join [get_property DIRECTORY [current_project]] iq_fft_czt connect_scope.tcl]
```

Probe **J30 pin 4 (FPGA U7)** for the 1 kHz square wave. The generator toggles every 75,000 cycles at 150 MHz. A rising edge starts a pair when the FPGA is idle and the 15 dB gain is ready. The ADC handshake starts capture on the next valid I/Q pair. Edges that arrive while the FPGA is busy are skipped.

Probe **J30 pin 3 (FPGA V5)** for the acquisition and processing marker. It rises within about three 150 MHz clocks of the first sample and falls when the paired result is published. The simulated pulse is about **326 µs**. Read `0x14` and `0x2C` for the individual processing times.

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

4. Configure the AD9361 RX stream for **8 MSPS**. This is the rate of valid IQ pairs, which can differ from the frequency of `l_clk`. The frequency grid assumes this exact sample rate. Both frames count only simultaneous valid I/Q pairs. If the valid signals stop mid-frame, capture waits until they resume or the peripheral is reset.
5. Connect `s_axi_aclk` to a **150 MHz** fabric clock and `s_axi_aresetn` to an active-low peripheral reset synchronized to it. One option is a Clocking Wizard driven by the existing fabric clock, with a Processor System Reset block driven by the 150 MHz output and qualified by the wizard's `locked` signal. Connect `S_AXI` to the PS GP0 AXI fabric. If the GP0 fabric remains at 100 MHz, put an AXI Clock Converter between the 100 MHz interconnect output and the new 150 MHz slave, with each side's own clock/reset.
6. In **Address Editor**, assign an unused base address to the new slave and record it for Vitis. Validate the design and generate output products. Adapt the synchronizer exceptions in `capture_cdc.xdc` to the instance's synthesized hierarchy and add the file as an implementation-only constraint. After synthesis and routing, check 150 MHz setup and hold slack, resource use and **Report CDC** at system level.

## AXI4-Lite register map

Offsets are byte offsets from the base address assigned in Vivado. Use aligned 32-bit accesses.

| Offset | Name | Fields |
|---:|---|---|
| `0x00` | CONTROL | Write bit 0 to START or bit 1 to clear sticky DONE. Commands require byte strobe 0. START while BUSY or while gain is unavailable returns a slave error. Reads return zero. |
| `0x04` | STATUS | Bit 0 BUSY, bit 1 DONE, bit 2 ACQUIRING, bit 3 Frame 1 result valid, bit 4 Frame 2 result valid. An accepted trigger clears DONE. A zero-power frame clears its validity bit when the pair is published. |
| `0x08` | FREQ1 | Frame 1 frequency in unsigned millihertz. |
| `0x0C` | AMP1 | Frame 1 amplitude in unsigned ADC counts × 256. |
| `0x10` | BINS1 | Frame 1 coarse bin in bits [10:0] and fine bin in bits [25:16]. |
| `0x14` | CYCLES1 | Frame 1 processing cycles at `s_axi_aclk`. |
| `0x18` | CORE_ID | `0x435A5404` for this register map. |
| `0x1C` | SPI_CONTROL | Write bit 0 to give SPI ownership to the FPGA after RF initialization. Write zero and wait for read bit 0 to clear before accessing SPI from the PS. Reads report FPGA ownership in bit 0, gain ready in bit 1, and gain verification error in bit 2. |
| `0x20` | FREQ2 | Frame 2 frequency in unsigned millihertz. |
| `0x24` | AMP2 | Frame 2 amplitude in unsigned ADC counts × 256. |
| `0x28` | BINS2 | Frame 2 coarse bin in bits [10:0] and fine bin in bits [25:16]. |
| `0x2C` | CYCLES2 | Frame 2 processing cycles at `s_axi_aclk`. |
| `0x30` | RESULT_SEQUENCE | Starts at zero and increments when both results are published. |

Read the sequence before and after reading status and the results. Matching values identify a consistent snapshot. The previous pair remains readable during the next acquisition. For software-triggered operation, hold the hardware trigger low and write 1 to CONTROL when BUSY is clear and gain is ready.

## Build and run the Vitis receiver

Export a fresh XSA with the rebuilt bitstream and update the hardware platform for `antsdre200.sdk/my-app`. Rebuild the platform and app. Check the **Program FPGA** bitstream in the Vitis launch configuration. The checked-in app debugger points to `my-app/_ide/bitstream/system_top.bit`, which can be an older copy. Select the freshly built bitstream before running the new ELF. Reading `0x435A5401` at `0x43C00018` identifies the older single-result hardware. The FPGA SPI gain-switching build reads `0x435A5404`.

The app programs and checks the 8 MSPS AD9361 rate. The AD9361 driver configures RX1 and RX2 for manual gain control during initialization. The app checks both mode fields, then hands off SPI once. It reads the paired CZT results over AXI and reports any FPGA gain readback error. Periodic RSSI and temperature polling is disabled because those calls use the same SPI bus. The existing console displays `AMP1 FREQ1 AMP2 FREQ2` for the latest available pair at the rate the console can transmit. Amplitudes are in ADC counts and frequencies are in baseband Hz. A zero-power frame produces zero amplitude and frequency.

## Reproduce the checks

Run the RTL test from the `iq_fft_czt` directory with Icarus Verilog.

```sh
iverilog -g2012 -Wall -s tb_iq_fft_czt_axi -o /tmp/tb_iq_fft_czt \
  iq_fft_czt_axi.v iq_czt_fft2048.v iq_fft_czt_roms.v czt_trigger_1khz.v sim/tb_iq_fft_czt_axi.sv
vvp /tmp/tb_iq_fft_czt
```

Run the standalone synthesis and implementation from a Vivado command prompt. The arguments are the report directory and the ADC clock period in ns. The 31.25 ns example uses a 32 MHz ADC interface clock with one valid IQ pair every four clock cycles. Use the actual `l_clk` period for your setup. This isolates the block's internal timing. Use the full project's routed reports to verify clocking, interfaces, resources and timing when integrated. [AMD's timing summary guide](https://docs.amd.com/r/2021.2-English/ug835-vivado-tcl-commands/report_timing_summary)

```sh
vivado -mode batch -source iq_fft_czt/verify_ooc.tcl -tclargs iq_czt_ooc 31.25
```

The source includes precomputed coefficients. Run `python3 iq_fft_czt/generate_roms.py` from the project directory to reproduce the ROM Verilog.
