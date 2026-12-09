#ifndef CZT_H_
#define CZT_H_

#include <stddef.h>

#include "kissfft/kiss_fft.h"

#ifdef __cplusplus
extern "C" {
#endif

/*
 * Calculate sample_count complex CZT bins across the frequency range centered
 * at center_freq_hz with width bandwidth_hz, inclusive of both endpoints.
 *
 * iq_samples contains one complex I/Q sample per element (r = I, i = Q).
 * czt_output receives normalized complex bins in the same units as the input.
 * The implementation uses shared static workspace sized to the configured
 * capture size; calls must not overlap.
 *
 * Returns 0 on success, -1 for invalid arguments, or -2 on allocation failure.
 */
int czt(const kiss_fft_cpx *iq_samples,
	size_t sample_count,
	double sample_rate_hz,
	double center_freq_hz,
	double bandwidth_hz,
	kiss_fft_cpx *czt_output);

#ifdef __cplusplus
}
#endif

#endif