"""Generate fixed CZT ROMs from the constants in adc_czt.v."""
import cmath
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SOURCE = (ROOT / "adc_czt.v").read_text()

def constant(name):
    match = re.search(r"localparam integer " + name + r" = (\d+);", SOURCE)
    return int(match.group(1))

def fft(values):
    size = len(values)
    if size == 1:
        return values
    even, odd = fft(values[::2]), fft(values[1::2])
    rotated = [cmath.exp(-2j * math.pi * k / size) * odd[k]
               for k in range(size // 2)]
    return ([a + b for a, b in zip(even, rotated)] +
            [a - b for a, b in zip(even, rotated)])

def write(name, values):
    def word(value):
        fixed = round(value * (1 << 20))
        if not -(1 << 31) <= fixed < (1 << 31):
            raise ValueError("Coefficient exceeds signed Q20 ROM width")
        return fixed & 0xffffffff
    (ROOT / name).write_text("".join(
        f"{word(value.real):08x}{word(value.imag):08x}\n" for value in values))

n = constant("FRAME_SIZE")
fs = constant("SAMPLE_RATE_HZ")
center = constant("CENTER_FREQ_HZ")
bandwidth = constant("BANDWIDTH_HZ")
if n != 1024:
    raise ValueError("The FFT architecture requires FRAME_SIZE = 1024")
length = 2 * n
start = center - bandwidth / 2
delta = bandwidth / (n - 1)
pre = [cmath.exp(-2j * math.pi * start * k / fs -
                 1j * math.pi * delta * k * k / fs) for k in range(n)]
post = [cmath.exp(-1j * math.pi * delta * k * k / fs) for k in range(n)]
kernel = [0j] * length
for k in range(n):
    value = cmath.exp(1j * math.pi * delta * k * k / fs)
    kernel[k] = value
    if k:
        kernel[length - k] = value
write("adc_czt_pre.mem", pre)
write("adc_czt_post.mem", post)
write("adc_czt_kernel.mem", fft(kernel))
write("adc_czt_twiddle.mem",
      [cmath.exp(-2j * math.pi * k / length) for k in range(length // 2)])
print(f"Generated {n}-sample Bluestein ROMs, convolution length {length}")

write("adc_czt_inverse_twiddle.mem",
      [cmath.exp(2j * math.pi * k / length) for k in range(length // 2)])
