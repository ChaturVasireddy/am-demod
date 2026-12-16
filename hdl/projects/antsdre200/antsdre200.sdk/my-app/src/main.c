/**
 *   @file   ad9361/src/main.c
 *   @brief  Implementation of Main Function.
 *   @author DBogdan (dragos.bogdan@analog.com)
 ********************************************************************************
 * Copyright 2013(c) Analog Devices, Inc.
 *
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *  - Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 *  - Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in
 *    the documentation and/or other materials provided with the
 *    distribution.
 *  - Neither the name of Analog Devices, Inc. nor the names of its
 *    contributors may be used to endorse or promote products derived
 *    from this software without specific prior written permission.
 *  - The use of this software may or may not infringe the patent rights
 *    of one or more patent holders.  This license does not release you
 *    from the requirement that you obtain separate licenses from these
 *    patent holders to use this software.
 *  - Use of the software either in source or binary form, must be run
 *    on or directly connected to an Analog Devices Inc. component.
 *
 * THIS SOFTWARE IS PROVIDED BY ANALOG DEVICES "AS IS" AND ANY EXPRESS OR
 * IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, NON-INFRINGEMENT,
 * MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED.
 * IN NO EVENT SHALL ANALOG DEVICES BE LIABLE FOR ANY DIRECT, INDIRECT,
 * INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 * LIMITED TO, INTELLECTUAL PROPERTY RIGHTS, PROCUREMENT OF SUBSTITUTE GOODS OR
 * SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
 * CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
 * OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 * OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 *******************************************************************************/

/******************************************************************************/
/***************************** Include Files **********************************/
/******************************************************************************/
#include <inttypes.h>
#include <math.h>
#include "app_config.h"
#include "ad9361_api.h"
#include "parameters.h"
#include "no_os_spi.h"
#include "no_os_gpio.h"
#include "no_os_delay.h"

#include <xparameters.h>
#include <xtime_l.h>
#include <xil_cache.h>
#include "spi_extra.h"
#include "gpio_extra.h"
#include "no_os_irq.h"

#include "irq_extra.h"

#include "axi_adc_core.h"
#include "axi_dac_core.h"
#include "axi_dmac.h"
#include "no_os_error.h"

#ifdef CONSOLE_COMMANDS
#include "command.h"
#include "console.h"
#endif

#include "czt.h"

/******************************************************************************/
/************************ Variables Definitions *******************************/
/******************************************************************************/

uint16_t adc_buffer[MY_ADC_BUFFER_SIZE * ADC_CHANNELS] __attribute__((aligned(64)));

#define PI 3.14159265358979323846


// static int get_amp(double center_freq, double search_bw, double *amplitude,
// 		   double *peak_freq)
// {
// 	static kiss_fft_cpx iq_samples[MY_ADC_BUFFER_SIZE];
// 	static kiss_fft_cpx czt_spectrum[MY_ADC_BUFFER_SIZE];
// 	double peak_magnitude_squared = 0.0;
// 	double start_freq;
// 	double freq_step;
// 	uint32_t peak_bin = 0;
// 	int status;

// 	for (uint32_t n = 0; n < MY_ADC_BUFFER_SIZE; n++)
// 	{
// 		uint32_t word = n * ADC_CHANNELS;
// 		iq_samples[n].r = (kiss_fft_scalar)(int16_t)adc_buffer[word];
// 		iq_samples[n].i = (kiss_fft_scalar)(int16_t)adc_buffer[word + 1];
// 	}

// 	status = czt(iq_samples, MY_ADC_BUFFER_SIZE, RX_SAMPLING_RATE_HZ,
// 		     center_freq, search_bw, czt_spectrum);
// 	if (status < 0)
// 		return status;

// 	start_freq = center_freq - search_bw / 2.0;
// 	freq_step = search_bw / (MY_ADC_BUFFER_SIZE - 1U);
// 	for (uint32_t k = 0; k < MY_ADC_BUFFER_SIZE; k++)
// 	{
// 		double real = czt_spectrum[k].r;
// 		double imag = czt_spectrum[k].i;
// 		double magnitude_squared = real * real + imag * imag;

// 		if (magnitude_squared > peak_magnitude_squared)
// 		{
// 			peak_magnitude_squared = magnitude_squared;
// 			peak_bin = k;
// 		}
// 	}

// 	double peak_real = czt_spectrum[peak_bin].r;
// 	double peak_imag = czt_spectrum[peak_bin].i;
// 	*amplitude = sqrt(peak_real * peak_real + peak_imag * peak_imag);
// 	*peak_freq = start_freq + peak_bin * freq_step;
// 	return 0;
// }

#define AD9361_ADC_DAC_BYTES_PER_SAMPLE 2

#ifdef XILINX_PLATFORM
struct xil_spi_init_param xil_spi_param = {
#ifdef PLATFORM_MB
	.type = SPI_PL,
#else
	.type = SPI_PS,
#endif
	.flags = 0};

struct xil_gpio_init_param xil_gpio_param = {
#ifdef PLATFORM_MB
	.type = GPIO_PL,
#else
	.type = GPIO_PS,
#endif
	.device_id = GPIO_DEVICE_ID};

#define GPIO_OPS &xil_gpio_ops
#define SPI_OPS &xil_spi_ops
#define GPIO_PARAM &xil_gpio_param
#define SPI_PARAM &xil_spi_param
#endif

struct axi_adc_init rx_adc_init = {
	"cf-ad9361-lpc",
	RX_CORE_BASEADDR,
	4};
struct axi_dac_init tx_dac_init = {
	"cf-ad9361-dds-core-lpc",
	TX_CORE_BASEADDR,
	4,
	NULL};
struct axi_dmac_init rx_dmac_init = {"rx_dmac", CF_AD9361_RX_DMA_BASEADDR, IRQ_DISABLED};
struct axi_dmac *rx_dmac;

struct axi_dmac_init tx_dmac_init = {"tx_dmac", CF_AD9361_TX_DMA_BASEADDR, IRQ_DISABLED};
struct axi_dmac *tx_dmac;

#ifdef CONSOLE_COMMANDS
extern command cmd_list[];
extern char cmd_no;
extern cmd_function cmd_functions[11];
unsigned char cmd = 0;
double param[5] = {0, 0, 0, 0, 0};
char param_no = 0;
int cmd_type = -1;
char invalid_cmd = 0;
char received_cmd[30] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
						 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
						 0, 0, 0, 0, 0, 0, 0, 0, 0, 0};
#endif

AD9361_InitParam default_init_param = {
	/* Device selection */
	ID_AD9361, // dev_sel
	/* Reference Clock */
	40000000UL, // reference_clk_rate
	/* Base Configuration */
	1,				// two_rx_two_tx_mode_enable *** adi,2rx-2tx-mode-enable
	1,				// one_rx_one_tx_mode_use_rx_num *** adi,1rx-1tx-mode-use-rx-num
	1,				// one_rx_one_tx_mode_use_tx_num *** adi,1rx-1tx-mode-use-tx-num
	1,				// frequency_division_duplex_mode_enable *** adi,frequency-division-duplex-mode-enable
	0,				// frequency_division_duplex_independent_mode_enable *** adi,frequency-division-duplex-independent-mode-enable
	0,				// tdd_use_dual_synth_mode_enable *** adi,tdd-use-dual-synth-mode-enable
	0,				// tdd_skip_vco_cal_enable *** adi,tdd-skip-vco-cal-enable
	0,				// tx_fastlock_delay_ns *** adi,tx-fastlock-delay-ns
	0,				// rx_fastlock_delay_ns *** adi,rx-fastlock-delay-ns
	0,				// rx_fastlock_pincontrol_enable *** adi,rx-fastlock-pincontrol-enable
	0,				// tx_fastlock_pincontrol_enable *** adi,tx-fastlock-pincontrol-enable
	0,				// external_rx_lo_enable *** adi,external-rx-lo-enable
	0,				// external_tx_lo_enable *** adi,external-tx-lo-enable
	5,				// dc_offset_tracking_update_event_mask *** adi,dc-offset-tracking-update-event-mask
	6,				// dc_offset_attenuation_high_range *** adi,dc-offset-attenuation-high-range
	5,				// dc_offset_attenuation_low_range *** adi,dc-offset-attenuation-low-range
	0x28,			// dc_offset_count_high_range *** adi,dc-offset-count-high-range
	0x32,			// dc_offset_count_low_range *** adi,dc-offset-count-low-range
	0,				// split_gain_table_mode_enable *** adi,split-gain-table-mode-enable
	MAX_SYNTH_FREF, // trx_synthesizer_target_fref_overwrite_hz *** adi,trx-synthesizer-target-fref-overwrite-hz
	0,				// qec_tracking_slow_mode_enable *** adi,qec-tracking-slow-mode-enable
	/* ENSM Control */
	0, // ensm_enable_pin_pulse_mode_enable *** adi,ensm-enable-pin-pulse-mode-enable
	0, // ensm_enable_txnrx_control_enable *** adi,ensm-enable-txnrx-control-enable
	/* LO Control */
	2400000000UL, // rx_synthesizer_frequency_hz *** adi,rx-synthesizer-frequency-hz
	2400000000UL, // tx_synthesizer_frequency_hz *** adi,tx-synthesizer-frequency-hz
	1,			  // tx_lo_powerdown_managed_enable *** adi,tx-lo-powerdown-managed-enable
	/* Rate & BW Control */
	{983040000, 245760000, 122880000, 61440000, 30720000, 30720000}, // rx_path_clock_frequencies[6] *** adi,rx-path-clock-frequencies
	{983040000, 122880000, 122880000, 61440000, 30720000, 30720000}, // tx_path_clock_frequencies[6] *** adi,tx-path-clock-frequencies
	18000000,														 // rf_rx_bandwidth_hz *** adi,rf-rx-bandwidth-hz
	18000000,														 // rf_tx_bandwidth_hz *** adi,rf-tx-bandwidth-hz
	/* RF Port Control */
	0, // rx_rf_port_input_select *** adi,rx-rf-port-input-select
	0, // tx_rf_port_input_select *** adi,tx-rf-port-input-select
	/* TX Attenuation Control */
	10000, // tx_attenuation_mdB *** adi,tx-attenuation-mdB
	0,	   // update_tx_gain_in_alert_enable *** adi,update-tx-gain-in-alert-enable
	/* Reference Clock Control */
	0,				// xo_disable_use_ext_refclk_enable *** adi,xo-disable-use-ext-refclk-enable
	{8, 5920},		// dcxo_coarse_and_fine_tune[2] *** adi,dcxo-coarse-and-fine-tune
	CLKOUT_DISABLE, // clk_output_mode_select *** adi,clk-output-mode-select
	/* Gain Control */
	RF_GAIN_MGC, // gc_rx1_mode *** adi,gc-rx1-mode
	RF_GAIN_MGC, // gc_rx2_mode *** adi,gc-rx2-mode
	58,	  // gc_adc_large_overload_thresh *** adi,gc-adc-large-overload-thresh
	4,	  // gc_adc_ovr_sample_size *** adi,gc-adc-ovr-sample-size
	47,	  // gc_adc_small_overload_thresh *** adi,gc-adc-small-overload-thresh
	8192, // gc_dec_pow_measurement_duration *** adi,gc-dec-pow-measurement-duration
	0,	  // gc_dig_gain_enable *** adi,gc-dig-gain-enable
	800,  // gc_lmt_overload_high_thresh *** adi,gc-lmt-overload-high-thresh
	704,  // gc_lmt_overload_low_thresh *** adi,gc-lmt-overload-low-thresh
	24,	  // gc_low_power_thresh *** adi,gc-low-power-thresh
	15,	  // gc_max_dig_gain *** adi,gc-max-dig-gain
	0,	  // gc_use_rx_fir_out_for_dec_pwr_meas_enable *** adi,gc-use-rx-fir-out-for-dec-pwr-meas-enable
	/* Gain MGC Control */
	2, // mgc_dec_gain_step *** adi,mgc-dec-gain-step
	2, // mgc_inc_gain_step *** adi,mgc-inc-gain-step
	0, // mgc_rx1_ctrl_inp_enable *** adi,mgc-rx1-ctrl-inp-enable
	0, // mgc_rx2_ctrl_inp_enable *** adi,mgc-rx2-ctrl-inp-enable
	0, // mgc_split_table_ctrl_inp_gain_mode *** adi,mgc-split-table-ctrl-inp-gain-mode
	/* Gain AGC Control */
	10,	  // agc_adc_large_overload_exceed_counter *** adi,agc-adc-large-overload-exceed-counter
	2,	  // agc_adc_large_overload_inc_steps *** adi,agc-adc-large-overload-inc-steps
	0,	  // agc_adc_lmt_small_overload_prevent_gain_inc_enable *** adi,agc-adc-lmt-small-overload-prevent-gain-inc-enable
	10,	  // agc_adc_small_overload_exceed_counter *** adi,agc-adc-small-overload-exceed-counter
	4,	  // agc_dig_gain_step_size *** adi,agc-dig-gain-step-size
	3,	  // agc_dig_saturation_exceed_counter *** adi,agc-dig-saturation-exceed-counter
	1000, // agc_gain_update_interval_us *** adi,agc-gain-update-interval-us
	0,	  // agc_immed_gain_change_if_large_adc_overload_enable *** adi,agc-immed-gain-change-if-large-adc-overload-enable
	0,	  // agc_immed_gain_change_if_large_lmt_overload_enable *** adi,agc-immed-gain-change-if-large-lmt-overload-enable
	10,	  // agc_inner_thresh_high *** adi,agc-inner-thresh-high
	1,	  // agc_inner_thresh_high_dec_steps *** adi,agc-inner-thresh-high-dec-steps
	12,	  // agc_inner_thresh_low *** adi,agc-inner-thresh-low
	1,	  // agc_inner_thresh_low_inc_steps *** adi,agc-inner-thresh-low-inc-steps
	10,	  // agc_lmt_overload_large_exceed_counter *** adi,agc-lmt-overload-large-exceed-counter
	2,	  // agc_lmt_overload_large_inc_steps *** adi,agc-lmt-overload-large-inc-steps
	10,	  // agc_lmt_overload_small_exceed_counter *** adi,agc-lmt-overload-small-exceed-counter
	5,	  // agc_outer_thresh_high *** adi,agc-outer-thresh-high
	2,	  // agc_outer_thresh_high_dec_steps *** adi,agc-outer-thresh-high-dec-steps
	18,	  // agc_outer_thresh_low *** adi,agc-outer-thresh-low
	2,	  // agc_outer_thresh_low_inc_steps *** adi,agc-outer-thresh-low-inc-steps
	1,	  // agc_attack_delay_extra_margin_us; *** adi,agc-attack-delay-extra-margin-us
	0,	  // agc_sync_for_gain_counter_enable *** adi,agc-sync-for-gain-counter-enable
	/* Fast AGC */
	64,	 // fagc_dec_pow_measuremnt_duration ***  adi,fagc-dec-pow-measurement-duration
	260, // fagc_state_wait_time_ns ***  adi,fagc-state-wait-time-ns
	/* Fast AGC - Low Power */
	0, // fagc_allow_agc_gain_increase ***  adi,fagc-allow-agc-gain-increase-enable
	5, // fagc_lp_thresh_increment_time ***  adi,fagc-lp-thresh-increment-time
	1, // fagc_lp_thresh_increment_steps ***  adi,fagc-lp-thresh-increment-steps
	/* Fast AGC - Lock Level (Lock Level is set via slow AGC inner high threshold) */
	1, // fagc_lock_level_lmt_gain_increase_en ***  adi,fagc-lock-level-lmt-gain-increase-enable
	5, // fagc_lock_level_gain_increase_upper_limit ***  adi,fagc-lock-level-gain-increase-upper-limit
	/* Fast AGC - Peak Detectors and Final Settling */
	1, // fagc_lpf_final_settling_steps ***  adi,fagc-lpf-final-settling-steps
	1, // fagc_lmt_final_settling_steps ***  adi,fagc-lmt-final-settling-steps
	3, // fagc_final_overrange_count ***  adi,fagc-final-overrange-count
	/* Fast AGC - Final Power Test */
	0, // fagc_gain_increase_after_gain_lock_en ***  adi,fagc-gain-increase-after-gain-lock-enable
	/* Fast AGC - Unlocking the Gain */
	0,	// fagc_gain_index_type_after_exit_rx_mode ***  adi,fagc-gain-index-type-after-exit-rx-mode
	1,	// fagc_use_last_lock_level_for_set_gain_en ***  adi,fagc-use-last-lock-level-for-set-gain-enable
	1,	// fagc_rst_gla_stronger_sig_thresh_exceeded_en ***  adi,fagc-rst-gla-stronger-sig-thresh-exceeded-enable
	5,	// fagc_optimized_gain_offset ***  adi,fagc-optimized-gain-offset
	10, // fagc_rst_gla_stronger_sig_thresh_above_ll ***  adi,fagc-rst-gla-stronger-sig-thresh-above-ll
	1,	// fagc_rst_gla_engergy_lost_sig_thresh_exceeded_en ***  adi,fagc-rst-gla-engergy-lost-sig-thresh-exceeded-enable
	1,	// fagc_rst_gla_engergy_lost_goto_optim_gain_en ***  adi,fagc-rst-gla-engergy-lost-goto-optim-gain-enable
	10, // fagc_rst_gla_engergy_lost_sig_thresh_below_ll ***  adi,fagc-rst-gla-engergy-lost-sig-thresh-below-ll
	8,	// fagc_energy_lost_stronger_sig_gain_lock_exit_cnt ***  adi,fagc-energy-lost-stronger-sig-gain-lock-exit-cnt
	1,	// fagc_rst_gla_large_adc_overload_en ***  adi,fagc-rst-gla-large-adc-overload-enable
	1,	// fagc_rst_gla_large_lmt_overload_en ***  adi,fagc-rst-gla-large-lmt-overload-enable
	0,	// fagc_rst_gla_en_agc_pulled_high_en ***  adi,fagc-rst-gla-en-agc-pulled-high-enable
	0,	// fagc_rst_gla_if_en_agc_pulled_high_mode ***  adi,fagc-rst-gla-if-en-agc-pulled-high-mode
	64, // fagc_power_measurement_duration_in_state5 ***  adi,fagc-power-measurement-duration-in-state5
	2,	// fagc_large_overload_inc_steps *** adi,fagc-adc-large-overload-inc-steps
	/* RSSI Control */
	1,	  // rssi_delay *** adi,rssi-delay
	1000, // rssi_duration *** adi,rssi-duration
	3,	  // rssi_restart_mode *** adi,rssi-restart-mode
	0,	  // rssi_unit_is_rx_samples_enable *** adi,rssi-unit-is-rx-samples-enable
	1,	  // rssi_wait *** adi,rssi-wait
	/* Aux ADC Control */
	256,		// aux_adc_decimation *** adi,aux-adc-decimation
	40000000UL, // aux_adc_rate *** adi,aux-adc-rate
	/* AuxDAC Control */
	1, // aux_dac_manual_mode_enable ***  adi,aux-dac-manual-mode-enable
	0, // aux_dac1_default_value_mV ***  adi,aux-dac1-default-value-mV
	0, // aux_dac1_active_in_rx_enable ***  adi,aux-dac1-active-in-rx-enable
	0, // aux_dac1_active_in_tx_enable ***  adi,aux-dac1-active-in-tx-enable
	0, // aux_dac1_active_in_alert_enable ***  adi,aux-dac1-active-in-alert-enable
	0, // aux_dac1_rx_delay_us ***  adi,aux-dac1-rx-delay-us
	0, // aux_dac1_tx_delay_us ***  adi,aux-dac1-tx-delay-us
	0, // aux_dac2_default_value_mV ***  adi,aux-dac2-default-value-mV
	0, // aux_dac2_active_in_rx_enable ***  adi,aux-dac2-active-in-rx-enable
	0, // aux_dac2_active_in_tx_enable ***  adi,aux-dac2-active-in-tx-enable
	0, // aux_dac2_active_in_alert_enable ***  adi,aux-dac2-active-in-alert-enable
	0, // aux_dac2_rx_delay_us ***  adi,aux-dac2-rx-delay-us
	0, // aux_dac2_tx_delay_us ***  adi,aux-dac2-tx-delay-us
	/* Temperature Sensor Control */
	256,  // temp_sense_decimation *** adi,temp-sense-decimation
	1000, // temp_sense_measurement_interval_ms *** adi,temp-sense-measurement-interval-ms
	0xCE, // temp_sense_offset_signed *** adi,temp-sense-offset-signed
	1,	  // temp_sense_periodic_measurement_enable *** adi,temp-sense-periodic-measurement-enable
	/* Control Out Setup */
	0xFF, // ctrl_outs_enable_mask *** adi,ctrl-outs-enable-mask
	0,	  // ctrl_outs_index *** adi,ctrl-outs-index
	/* External LNA Control */
	0, // elna_settling_delay_ns *** adi,elna-settling-delay-ns
	0, // elna_gain_mdB *** adi,elna-gain-mdB
	0, // elna_bypass_loss_mdB *** adi,elna-bypass-loss-mdB
	0, // elna_rx1_gpo0_control_enable *** adi,elna-rx1-gpo0-control-enable
	0, // elna_rx2_gpo1_control_enable *** adi,elna-rx2-gpo1-control-enable
	0, // elna_gaintable_all_index_enable *** adi,elna-gaintable-all-index-enable
	/* Digital Interface Control */
	0,	  // digital_interface_tune_skip_mode *** adi,digital-interface-tune-skip-mode
	0,	  // digital_interface_tune_fir_disable *** adi,digital-interface-tune-fir-disable
	1,	  // pp_tx_swap_enable *** adi,pp-tx-swap-enable
	1,	  // pp_rx_swap_enable *** adi,pp-rx-swap-enable
	0,	  // tx_channel_swap_enable *** adi,tx-channel-swap-enable
	0,	  // rx_channel_swap_enable *** adi,rx-channel-swap-enable
	1,	  // rx_frame_pulse_mode_enable *** adi,rx-frame-pulse-mode-enable
	0,	  // two_t_two_r_timing_enable *** adi,2t2r-timing-enable
	0,	  // invert_data_bus_enable *** adi,invert-data-bus-enable
	0,	  // invert_data_clk_enable *** adi,invert-data-clk-enable
	0,	  // fdd_alt_word_order_enable *** adi,fdd-alt-word-order-enable
	0,	  // invert_rx_frame_enable *** adi,invert-rx-frame-enable
	0,	  // fdd_rx_rate_2tx_enable *** adi,fdd-rx-rate-2tx-enable
	0,	  // swap_ports_enable *** adi,swap-ports-enable
	0,	  // single_data_rate_enable *** adi,single-data-rate-enable
	1,	  // lvds_mode_enable *** adi,lvds-mode-enable
	0,	  // half_duplex_mode_enable *** adi,half-duplex-mode-enable
	0,	  // single_port_mode_enable *** adi,single-port-mode-enable
	0,	  // full_port_enable *** adi,full-port-enable
	0,	  // full_duplex_swap_bits_enable *** adi,full-duplex-swap-bits-enable
	0,	  // delay_rx_data *** adi,delay-rx-data
	0,	  // rx_data_clock_delay *** adi,rx-data-clock-delay
	4,	  // rx_data_delay *** adi,rx-data-delay
	7,	  // tx_fb_clock_delay *** adi,tx-fb-clock-delay
	0,	  // tx_data_delay *** adi,tx-data-delay
	150,  // lvds_bias_mV *** adi,lvds-bias-mV
	1,	  // lvds_rx_onchip_termination_enable *** adi,lvds-rx-onchip-termination-enable
	0,	  // rx1rx2_phase_inversion_en *** adi,rx1-rx2-phase-inversion-enable
	0xFF, // lvds_invert1_control *** adi,lvds-invert1-control
	0x0F, // lvds_invert2_control *** adi,lvds-invert2-control
	/* GPO Control */
	0, // gpo_manual_mode_enable *** adi,gpo-manual-mode-enable
	0, // gpo_manual_mode_enable_mask *** adi,gpo-manual-mode-enable-mask
	0, // gpo0_inactive_state_high_enable *** adi,gpo0-inactive-state-high-enable
	0, // gpo1_inactive_state_high_enable *** adi,gpo1-inactive-state-high-enable
	0, // gpo2_inactive_state_high_enable *** adi,gpo2-inactive-state-high-enable
	0, // gpo3_inactive_state_high_enable *** adi,gpo3-inactive-state-high-enable
	0, // gpo0_slave_rx_enable *** adi,gpo0-slave-rx-enable
	0, // gpo0_slave_tx_enable *** adi,gpo0-slave-tx-enable
	0, // gpo1_slave_rx_enable *** adi,gpo1-slave-rx-enable
	0, // gpo1_slave_tx_enable *** adi,gpo1-slave-tx-enable
	0, // gpo2_slave_rx_enable *** adi,gpo2-slave-rx-enable
	0, // gpo2_slave_tx_enable *** adi,gpo2-slave-tx-enable
	0, // gpo3_slave_rx_enable *** adi,gpo3-slave-rx-enable
	0, // gpo3_slave_tx_enable *** adi,gpo3-slave-tx-enable
	0, // gpo0_rx_delay_us *** adi,gpo0-rx-delay-us
	0, // gpo0_tx_delay_us *** adi,gpo0-tx-delay-us
	0, // gpo1_rx_delay_us *** adi,gpo1-rx-delay-us
	0, // gpo1_tx_delay_us *** adi,gpo1-tx-delay-us
	0, // gpo2_rx_delay_us *** adi,gpo2-rx-delay-us
	0, // gpo2_tx_delay_us *** adi,gpo2-tx-delay-us
	0, // gpo3_rx_delay_us *** adi,gpo3-rx-delay-us
	0, // gpo3_tx_delay_us *** adi,gpo3-tx-delay-us
	/* Tx Monitor Control */
	37000, // low_high_gain_threshold_mdB *** adi,txmon-low-high-thresh
	0,	   // low_gain_dB *** adi,txmon-low-gain
	24,	   // high_gain_dB *** adi,txmon-high-gain
	0,	   // tx_mon_track_en *** adi,txmon-dc-tracking-enable
	0,	   // one_shot_mode_en *** adi,txmon-one-shot-mode-enable
	511,   // tx_mon_delay *** adi,txmon-delay
	8192,  // tx_mon_duration *** adi,txmon-duration
	2,	   // tx1_mon_front_end_gain *** adi,txmon-1-front-end-gain
	2,	   // tx2_mon_front_end_gain *** adi,txmon-2-front-end-gain
	48,	   // tx1_mon_lo_cm *** adi,txmon-1-lo-cm
	48,	   // tx2_mon_lo_cm *** adi,txmon-2-lo-cm
	/* GPIO definitions */
	{
		.number = -1,
		.platform_ops = GPIO_OPS,
		.extra = GPIO_PARAM}, // gpio_resetb *** reset-gpios
	/* MCS Sync */
	{
		.number = -1,
		.platform_ops = GPIO_OPS,
		.extra = GPIO_PARAM}, // gpio_sync *** sync-gpios

	{
		.number = -1,
		.platform_ops = GPIO_OPS,
		.extra = GPIO_PARAM}, // gpio_cal_sw1 *** cal-sw1-gpios

	{
		.number = -1,
		.platform_ops = GPIO_OPS,
		.extra = GPIO_PARAM}, // gpio_cal_sw2 *** cal-sw2-gpios

	{
		.device_id = SPI_DEVICE_ID,
		.mode = NO_OS_SPI_MODE_1,
		.chip_select = SPI_CS,
		.platform_ops = SPI_OPS,
		.extra = SPI_PARAM},

	/* External LO clocks */
	NULL,		  //(*ad9361_rfpll_ext_recalc_rate)()
	NULL,		  //(*ad9361_rfpll_ext_round_rate)()
	NULL,		  //(*ad9361_rfpll_ext_set_rate)()
	&rx_adc_init, // *rx_adc_init
	&tx_dac_init, // *tx_dac_init
};

AD9361_RXFIRConfig rx_fir_config = {
	// BPF PASSBAND 3/20 fs to 1/4 fs
	3, // rx
	0, // rx_gain
	1, // rx_dec
	{
		-4, -6, -37, 35, 186, 86, -284, -315,
		107, 219, -4, 271, 558, -307, -1182, -356,
		658, 157, 207, 1648, 790, -2525, -2553, 748,
		865, -476, 3737, 6560, -3583, -14731, -5278, 14819,
		14819, -5278, -14731, -3583, 6560, 3737, -476, 865,
		748, -2553, -2525, 790, 1648, 207, 157, 658,
		-356, -1182, -307, 558, 271, -4, 219, 107,
		-315, -284, 86, 186, 35, -37, -6, -4,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0}, // rx_coef[128]
	64,							 // rx_coef_size
	{0, 0, 0, 0, 0, 0},			 // rx_path_clks[6]
	0							 // rx_bandwidth
};

AD9361_TXFIRConfig tx_fir_config = {
	// BPF PASSBAND 3/20 fs to 1/4 fs
	3,	// tx
	-6, // tx_gain
	1,	// tx_int
	{
		-4, -6, -37, 35, 186, 86, -284, -315,
		107, 219, -4, 271, 558, -307, -1182, -356,
		658, 157, 207, 1648, 790, -2525, -2553, 748,
		865, -476, 3737, 6560, -3583, -14731, -5278, 14819,
		14819, -5278, -14731, -3583, 6560, 3737, -476, 865,
		748, -2553, -2525, 790, 1648, 207, 157, 658,
		-356, -1182, -307, 558, 271, -4, 219, 107,
		-315, -284, 86, 186, 35, -37, -6, -4,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0}, // tx_coef[128]
	64,							 // tx_coef_size
	{0, 0, 0, 0, 0, 0},			 // tx_path_clks[6]
	0							 // tx_bandwidth
};
struct ad9361_rf_phy *ad9361_phy;
#ifdef FMCOMMS5
struct ad9361_rf_phy *ad9361_phy_b;
#endif

/**
 * @brief main
 *******************************************************************************/
int main(void)
{
	int32_t status;

	struct no_os_gpio_desc *led_gpio;
	struct no_os_gpio_init_param led_gpio_init = {
		.number = 0,
		.platform_ops = GPIO_OPS,
		.extra = GPIO_PARAM};
	status = no_os_gpio_get(&led_gpio, &led_gpio_init);
	if (status != 0)
	{
		printf("LED GPIO init failed\n");
		return status;
	}
	status = no_os_gpio_direction_output(led_gpio, NO_OS_GPIO_HIGH);
	if (status != 0)
	{
		printf("LED GPIO direction failed\n");
		return status;
	}
	no_os_gpio_set_value(led_gpio, NO_OS_GPIO_HIGH);

	Xil_ICacheEnable();
	Xil_DCacheDisable();
	default_init_param.spi_param.extra = &xil_spi_param;
	default_init_param.spi_param.platform_ops = &xil_spi_ops;

	// NOTE: The user has to choose the GPIO numbers according to desired
	// carrier board.
	default_init_param.gpio_resetb.number = GPIO_RESET_PIN;

	default_init_param.gpio_sync.number = -1;
	default_init_param.gpio_cal_sw1.number = -1;
	default_init_param.gpio_cal_sw2.number = -1;

	if (AD9364_DEVICE)
		default_init_param.dev_sel = ID_AD9364;
	if (AD9363A_DEVICE)
		default_init_param.dev_sel = ID_AD9363A;

	default_init_param.xo_disable_use_ext_refclk_enable = 1;

	ad9361_init(&ad9361_phy, &default_init_param);

	status = ad9361_set_rx_lo_freq(ad9361_phy, 999500000ULL);
	if (status < 0)
	{
		printf("Failed to set RX LO frequency %" PRIi32 "\n", status);
		return status;
	}

	status = ad9361_set_rx_rf_bandwidth(ad9361_phy, 2000000);
	if (status < 0)
	{
		printf("Failed to set RX RF bandwidth to 1MHz: %" PRIi32 "\n", status);
		return status;
	}
	else
	{
		printf("bandwidth set to 1Mhz\n");
	}

	status = ad9361_set_rx_sampling_freq(ad9361_phy, RX_SAMPLING_RATE_HZ);
	if (status < 0)
	{
		printf("Failed to set RX sampling frequency %" PRIi32 "\n", status);
	}
	else
	{
		uint32_t rx_sampling_freq_hz;
		status = ad9361_get_rx_sampling_freq(ad9361_phy,
											 &rx_sampling_freq_hz);
		if (status < 0)
		{
			printf("RX sampling frequency set, but readback failed: %" PRIi32 "\n", status);
		}
		else
		{
			printf("RX sampling frequency: %" PRIu32 " Hz\n", rx_sampling_freq_hz);
		}
	}

	uint8_t rx_lo_power;
	status = ad9361_get_rx_lo_power(ad9361_phy, &rx_lo_power);
	rx_lo_power = !rx_lo_power;
	if (status < 0)
	{
		printf("Failed to read RX LO power status: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX local oscillator is %s\n", rx_lo_power == ON ? "on" : "off");
	}

	uint64_t rx_lo_freq_hz;
	status = ad9361_get_rx_lo_freq(ad9361_phy, &rx_lo_freq_hz);
	if (status < 0)
	{
		printf("Failed to read RX LO frequency: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX LO frequency: %" PRIu64 " Hz\n", rx_lo_freq_hz);
	}

	for (uint8_t rx_channel = 0; rx_channel < 2; rx_channel++)
	{
		status = ad9361_set_rx_gain_control_mode(ad9361_phy, rx_channel,
							 RF_GAIN_MGC);
		if (status < 0)
		{
			printf("Failed to set RX%u manual gain mode: %" PRIi32 "\n",
			       rx_channel + 1, status);
			return status;
		}

		status = ad9361_set_rx_rf_gain(ad9361_phy, rx_channel, 0);
		if (status < 0)
		{
			printf("Failed to set RX%u gain to 0 dB: %" PRIi32 "\n",
			       rx_channel + 1, status);
			return status;
		}
	}

	status = ad9361_set_rx_quad_track_en_dis(ad9361_phy, 0);
	if (status < 0)
	{
		printf("Failed to disable RX quadrature tracking: %" PRIi32 "\n",
		       status);
		return status;
	}

	status = ad9361_set_rx_rfdc_track_en_dis(ad9361_phy, 0);
	if (status < 0)
	{
		printf("Failed to disable RX RF DC tracking: %" PRIi32 "\n",
		       status);
		return status;
	}

	status = ad9361_set_rx_bbdc_track_en_dis(ad9361_phy, 0);
	if (status < 0)
	{
		printf("Failed to disable RX baseband DC tracking: %" PRIi32 "\n",
		       status);
		return status;
	}
	uint8_t rx1_gain_control_mode;
	status = ad9361_get_rx_gain_control_mode(ad9361_phy, 0, &rx1_gain_control_mode);
	if (status < 0)
	{
		printf("Failed to read RX1 gain control mode: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX1 gain control mode: %s\n",
			   rx1_gain_control_mode == RF_GAIN_MGC ? "manual" : rx1_gain_control_mode == RF_GAIN_FASTATTACK_AGC ? "fast AGC"
															 : rx1_gain_control_mode == RF_GAIN_SLOWATTACK_AGC	 ? "slow AGC"
															 : rx1_gain_control_mode == RF_GAIN_HYBRID_AGC		 ? "hybrid AGC"
																												 : "unknown");
	}

	uint8_t rx_quad_track_enabled;
	status = ad9361_get_rx_quad_track_en_dis(ad9361_phy,
											 &rx_quad_track_enabled);
	if (status < 0)
	{
		printf("Failed to read RX quadrature tracking status: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX quadrature tracking is %s\n", rx_quad_track_enabled ? "enabled" : "disabled");
	}

	uint8_t rx_rfdc_track_enabled;
	status = ad9361_get_rx_rfdc_track_en_dis(ad9361_phy, &rx_rfdc_track_enabled);
	if (status < 0)
	{
		printf("Failed to read RX RF DC tracking status: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX RF DC tracking is %s\n", rx_rfdc_track_enabled == ENABLE ? "enabled" : "disabled");
	}

	uint8_t rx_bbdc_track_enabled;
	status = ad9361_get_rx_bbdc_track_en_dis(ad9361_phy, &rx_bbdc_track_enabled);
	if (status < 0)
	{
		printf("Failed to read RX baseband DC tracking status: %" PRIi32 "\n", status);
	}
	else
	{
		printf("RX baseband DC tracking is %s\n", rx_bbdc_track_enabled == ENABLE ? "enabled" : "disabled");
	}

	// ad9361_set_tx_fir_config(ad9361_phy, tx_fir_config);
	// ad9361_set_rx_fir_config(ad9361_phy, rx_fir_config);

	status = ad9361_set_rx_fir_en_dis(ad9361_phy, 0);
	if (status < 0)
	{
		printf("Failed to disable RX FIR filter: %" PRIi32 "\n", status);
		return status;
	}

	status = axi_dmac_init(&rx_dmac, &rx_dmac_init);
	if (status < 0)
	{
		printf("axi_dmac_init rx init error: %" PRIi32 "\n", status);
		return status;
	}

	axi_adc_init(&ad9361_phy->rx_adc, &rx_adc_init);
	Xil_DCacheFlush();

	// NOTE: To prevent unwanted data loss, it's recommended to invalidate
	// cache after each axi_dmac_transfer_start() call, keeping in mind that the
	// size of the capture and the start address must be aligned to the size
	// of the cache line.

	struct axi_dma_transfer read_transfer = {
		// Number of bytes to write/read
		.size = sizeof(adc_buffer),
		// Transfer done flag
		.transfer_done = 0,
		// Signal transfer mode
		.cyclic = NO,
		// Address of data source
		.src_addr = 0,
		// Address of data destination
		.dest_addr = (uintptr_t)adc_buffer};

	for (;;)
	{
		XTime cycle_start;
		XTime_GetTime(&cycle_start);

		/* Read the data from the ADC DMA. */
		status = axi_dmac_transfer_start(rx_dmac, &read_transfer);
		if (status < 0)
			return status;

		/* Wait until transfer finishes */
		status = axi_dmac_transfer_wait_completion(rx_dmac, 500);
		if (status < 0)
			return status;

		Xil_DCacheInvalidateRange((uintptr_t)adc_buffer, sizeof(adc_buffer));

		double peak_magnitude_squared = 0.0;
		uint32_t peak_bin = 0;
		for (uint32_t n = 0; n < MY_ADC_BUFFER_SIZE; n++)
		{
			uint32_t word = n * ADC_CHANNELS;
			int32_t i_value =
				(int32_t)(int16_t)adc_buffer[word + 1U] * 65536 +
				adc_buffer[word];
			int32_t q_value =
				(int32_t)(int16_t)adc_buffer[word + 3U] * 65536 +
				adc_buffer[word + 2U];
			double magnitude_squared =
				(double)i_value * i_value + (double)q_value * q_value;

			// printf("%" PRIu32 ": I=%" PRId32 " Q=%" PRId32 "\n",
			//        n, i_value, q_value);
			if (magnitude_squared > peak_magnitude_squared)
			{
				peak_magnitude_squared = magnitude_squared;
				peak_bin = n;
			}
		}

		double peak_freq_hz =
			499010.0 - 50000.0 / 2.0 +
			peak_bin * (50000.0 / (MY_ADC_BUFFER_SIZE - 1U));
		double peak_amplitude = sqrt(peak_magnitude_squared) / 32768.0;
		printf("frequency=%.2f Hz 		amplitude=%.6f		", peak_freq_hz, peak_amplitude);

		// printf("DAC_DMA_EXAMPLE meow: address=%#lx samples=%lu channels=%u bits=%lu\n", (uintptr_t)adc_buffer, NO_OS_ARRAY_SIZE(adc_buffer), rx_adc_init.num_channels, 8 * sizeof(adc_buffer[0]));
		//  for (int i = 0; i < MY_ADC_BUFFER_SIZE * ADC_CHANNELS; i += 4)
		//  {
		//  	printf("%d %d\n", (int16_t)adc_buffer[i], (int16_t)adc_buffer[i + 1]);
		//  }




		// double center_freq = 499010.0;
		// double amplitude;
		// double peak_freq;
		// status = get_amp(center_freq, 50000.0, &amplitude, &peak_freq);
		// if (status < 0)
		// {
		// 	printf("Failed to calculate amplitude with CZT: %" PRIi32 "\n", status);
		// 	continue;
		// }
		

		// int32_t rx1_gain_db;
		// status = ad9361_get_rx_rf_gain(ad9361_phy, 0, &rx1_gain_db);
		// if (status < 0)
		// {
		// 	printf("Failed to read RX1 gain: %" PRIi32 "\n", status);
		// 	continue;
		// }
		// double rx1_gain_linear = pow(10.0, rx1_gain_db / 20.0);
		// double input_referred_amplitude = amplitude / rx1_gain_linear;
		// double input_referred_amplitude_db =
		// 	20.0 * log10(input_referred_amplitude);
		// printf("peak %.2f Hz 	 amp %.5f (%.2f dB) 		",peak_freq, input_referred_amplitude,input_referred_amplitude_db);




		
		struct rf_rssi rx1_rssi = {0};
		status = ad9361_get_rx_rssi(ad9361_phy, 0, &rx1_rssi);
		printf("RSSI %" PRIu32 ".%02" PRIu32 " dB		", rx1_rssi.symbol / (uint32_t)rx1_rssi.multiplier, (rx1_rssi.symbol % (uint32_t)rx1_rssi.multiplier) * 100 / (uint32_t)rx1_rssi.multiplier);

		int32_t temperature_millidegrees_c;
		status = ad9361_get_temperature(ad9361_phy, &temperature_millidegrees_c);
		if (status < 0)
		{
			printf("Failed to read AD9361 temperature: %" PRIi32 "\n", status);
		}
		else
		{
			int64_t temperature_abs = temperature_millidegrees_c < 0 ? -(int64_t)temperature_millidegrees_c : temperature_millidegrees_c;
			printf("temp %s%" PRIi64 ".%03" PRIi64 " C\n", temperature_millidegrees_c < 0 ? "-" : "", temperature_abs / 1000, temperature_abs % 1000);
		}
		// XTime cycle_end;
		// XTime_GetTime(&cycle_end);
		// uint64_t cycle_time_ms =(uint64_t)(cycle_end - cycle_start) * 1000U /COUNTS_PER_SECOND;
		// printf("Cycle time: %" PRIu64 " ms\n", cycle_time_ms);
		// no_os_mdelay(7);
	}

#ifdef CONSOLE_COMMANDS
	get_help(NULL, 0);
	while (1)
	{
		console_get_command(received_cmd);
		invalid_cmd = 0;
		for (cmd = 0; cmd < cmd_no; cmd++)
		{
			param_no = 0;
			cmd_type = console_check_commands(received_cmd, cmd_list[cmd].name,
											  param, &param_no);
			if (cmd_type == UNKNOWN_CMD)
			{
				invalid_cmd++;
			}
			else
			{
				cmd_list[cmd].function(param, param_no);
			}
		}
		if (invalid_cmd == cmd_no)
		{
			console_print("Invalid command!\n");
		}
	}
	printf("Done.\n");
#endif

	ad9361_remove(ad9361_phy);

	Xil_DCacheDisable();
	Xil_ICacheDisable();

	return 0;
}
