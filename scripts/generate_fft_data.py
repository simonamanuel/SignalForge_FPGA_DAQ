import math
from pathlib import Path

N = 1024
BITS = 18
FRAC = 16
SCALE = 1 << FRAC
MASK = (1 << BITS) - 1

ROOT = Path(__file__).resolve().parents[1]


def bit_reverse(value, width=10):
    return int(f"{value:0{width}b}"[::-1], 2)


def pack_complex(real, imag):
    return ((real & MASK) << BITS) | (imag & MASK)


def write_hex(path, values, digits):
    with open(path, "w") as file:
        for value in values:
            file.write(f"{value:0{digits}X}\n")


# Q2.16 fixed-point twiddle factors

twiddles = []

for k in range(N // 2):
    angle = -2 * math.pi * k / N

    real = round(math.cos(angle) * SCALE)
    imag = round(math.sin(angle) * SCALE)

    twiddles.append((real, imag))


write_hex(
    ROOT / "rtl/fft_twiddle.mem",
    [pack_complex(r, i) for r, i in twiddles],
    9
)


# Bit-exact reference FFT

def reference_fft(samples):

    real = [0] * N
    imag = [0] * N

    for k, sample in enumerate(samples):
        real[bit_reverse(k)] = sample << 5

    half = 1

    while half < N:

        span = half * 2
        stride = N // span

        for base in range(0, N, span):

            for j in range(half):

                a = base + j
                b = a + half

                wr, wi = twiddles[j * stride]

                tr = (
                    real[b] * wr - imag[b] * wi
                ) >> FRAC

                ti = (
                    real[b] * wi + imag[b] * wr
                ) >> FRAC

                ar = real[a]
                ai = imag[a]

                real[a] = (ar + tr) >> 1
                imag[a] = (ai + ti) >> 1

                real[b] = (ar - tr) >> 1
                imag[b] = (ai - ti) >> 1

        half *= 2

    return list(zip(real, imag))


# Four verification frames

frames = [
    [1024] + [0] * (N - 1),

    [1024] * N,

    [
        round(1000 * math.sin(2 * math.pi * 64 * n / N))
        for n in range(N)
    ],

    [
        1024 if n % 2 == 0 else -1024
        for n in range(N)
    ]
]


input_data = []
expected_data = []

for frame in frames:

    input_data.extend(
        sample & 0xFFF for sample in frame
    )

    expected_data.extend(
        pack_complex(r, i)
        for r, i in reference_fft(frame)
    )


write_hex(
    ROOT / "sim/fft_input.mem",
    input_data,
    3
)

write_hex(
    ROOT / "sim/fft_expected.mem",
    expected_data,
    9
)

print("Generated 512 complex twiddle factors")
print("Generated 4096 input samples")
print("Generated 4096 expected FFT outputs")
print("FFT DATA GENERATION COMPLETE")