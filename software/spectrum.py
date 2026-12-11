import math

FFT_SIZE = 1024
SAMPLE_RATE = 1_000_000

FFT_INPUT_SCALE = 32
ADC_RESOLUTION = 4096
INPUT_SPAN = 12.5


def bin_frequency(bin_index, sample_rate=SAMPLE_RATE):

    if not 0 <= bin_index < FFT_SIZE:
        raise ValueError("Invalid FFT bin")

    return bin_index * sample_rate / FFT_SIZE


def spectrum_amplitude(
    real,
    imag,
    bin_index,
    input_span=INPUT_SPAN
):

    magnitude = math.hypot(real, imag)

    adc_counts = magnitude / FFT_INPUT_SCALE

    if bin_index not in (0, FFT_SIZE // 2):
        adc_counts *= 2

    return adc_counts * input_span / ADC_RESOLUTION


def amplitude_dbfs(real, imag, bin_index):

    magnitude = math.hypot(real, imag)

    amplitude = magnitude / FFT_INPUT_SCALE

    if bin_index not in (0, FFT_SIZE // 2):
        amplitude *= 2

    normalized = amplitude / 2048

    return 20 * math.log10(
        max(normalized, 1e-15)
    )


def decode_spectrum(bins):

    result = []

    for index, real, imag in bins:

        if not 0 <= index <= FFT_SIZE // 2:
            continue

        result.append({
            "bin": index,
            "frequency_hz": bin_frequency(index),
            "amplitude_v": spectrum_amplitude(
                real, imag, index
            ),
            "amplitude_dbfs": amplitude_dbfs(
                real, imag, index
            ),
            "power": real**2 + imag**2
        })

    return result


def dominant_frequency(bins, ignore_dc=True):

    spectrum = decode_spectrum(bins)

    if ignore_dc:
        spectrum = [
            item for item in spectrum
            if item["bin"] != 0
        ]

    if not spectrum:
        return None

    return max(
        spectrum,
        key=lambda item: item["amplitude_v"]
    )