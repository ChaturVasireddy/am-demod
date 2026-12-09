#include "czt.h"

#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <string.h>

#include "parameters.h"

#define CZT_MAX_FFT_SIZE (2U * MY_ADC_BUFFER_SIZE)

static kiss_fft_cpx czt_data[CZT_MAX_FFT_SIZE];
static kiss_fft_cpx czt_kernel[CZT_MAX_FFT_SIZE];
static kiss_fft_cpx czt_spectrum[CZT_MAX_FFT_SIZE];
static union {
	void *pointer_alignment;
	kiss_fft_cpx complex_alignment;
	unsigned char bytes[CZT_MAX_FFT_SIZE * sizeof(kiss_fft_cpx) + 1024U];
} czt_cfg_workspace;

int czt(const kiss_fft_cpx *iq_samples,
	size_t sample_count,
	double sample_rate_hz,
	double center_freq_hz,
	double bandwidth_hz,
	kiss_fft_cpx *czt_output)
{
	const double pi = 3.14159265358979323846;
	size_t min_fft_size;
	size_t cfg_workspace_size = sizeof(czt_cfg_workspace.bytes);
	int fft_size;
	kiss_fft_cfg cfg = NULL;
	kiss_fft_cpx *data = czt_data;
	kiss_fft_cpx *kernel = czt_kernel;
	kiss_fft_cpx *spectrum = czt_spectrum;
	double start_freq_hz;
	double freq_step_hz;

	if (iq_samples == NULL || czt_output == NULL || sample_count == 0 ||
	    sample_count > MY_ADC_BUFFER_SIZE ||
	    sample_count > ((size_t)INT_MAX + 1U) / 2U ||
	    !isfinite(sample_rate_hz) || sample_rate_hz <= 0.0 ||
	    !isfinite(center_freq_hz) || !isfinite(bandwidth_hz) ||
	    bandwidth_hz <= 0.0 || bandwidth_hz > sample_rate_hz)
		return -1;

	min_fft_size = 2U * sample_count - 1U;
	fft_size = kiss_fft_next_fast_size((int)min_fft_size);
	if (fft_size <= 0 ||
	    (size_t)fft_size > CZT_MAX_FFT_SIZE ||
	    (size_t)fft_size > SIZE_MAX / sizeof(*data))
		return -1;

	memset(data, 0, (size_t)fft_size * sizeof(*data));
	memset(kernel, 0, (size_t)fft_size * sizeof(*kernel));
	cfg = kiss_fft_alloc(fft_size, 0, czt_cfg_workspace.bytes,
			     &cfg_workspace_size);
	if (cfg == NULL)
		return -2;

	start_freq_hz = sample_count == 1
		? center_freq_hz
		: center_freq_hz - bandwidth_hz / 2.0;
	freq_step_hz = sample_count == 1
		? 0.0
		: bandwidth_hz / (double)(sample_count - 1U);

	for (size_t n = 0; n < sample_count; n++)
	{
		double nd = (double)n;
		double phase = -2.0 * pi * start_freq_hz * nd / sample_rate_hz
			       - pi * freq_step_hz * nd * nd / sample_rate_hz;
		double cosine = cos(phase);
		double sine = sin(phase);
		double input_real = iq_samples[n].r;
		double input_imag = iq_samples[n].i;

		data[n].r = (kiss_fft_scalar)(input_real * cosine - input_imag * sine);
		data[n].i = (kiss_fft_scalar)(input_real * sine + input_imag * cosine);
	}

	for (size_t m = 0; m < sample_count; m++)
	{
		double md = (double)m;
		double phase = pi * freq_step_hz * md * md / sample_rate_hz;

		kernel[m].r = (kiss_fft_scalar)cos(phase);
		kernel[m].i = (kiss_fft_scalar)sin(phase);
		if (m != 0)
		{
			kernel[(size_t)fft_size - m] = kernel[m];
		}
	}

	kiss_fft(cfg, data, spectrum);
	kiss_fft(cfg, kernel, data);
	for (int i = 0; i < fft_size; i++)
	{
		double real = spectrum[i].r * data[i].r -
			      spectrum[i].i * data[i].i;
		double imag = spectrum[i].r * data[i].i +
			      spectrum[i].i * data[i].r;

		spectrum[i].r = (kiss_fft_scalar)real;
		spectrum[i].i = (kiss_fft_scalar)imag;
	}

	for (int i = 0; i < fft_size; i++)
		spectrum[i].i = -spectrum[i].i;
	kiss_fft(cfg, spectrum, data);

	for (size_t k = 0; k < sample_count; k++)
	{
		double kd = (double)k;
		double phase = -pi * freq_step_hz * kd * kd / sample_rate_hz;
		double cosine = cos(phase);
		double sine = sin(phase);
		double conv_real = data[k].r / (double)fft_size;
		double conv_imag = -data[k].i / (double)fft_size;
		double output_real = conv_real * cosine - conv_imag * sine;
		double output_imag = conv_real * sine + conv_imag * cosine;

		czt_output[k].r =
			(kiss_fft_scalar)(output_real / (double)sample_count);
		czt_output[k].i =
			(kiss_fft_scalar)(output_imag / (double)sample_count);
	}

	return 0;
}