import math


def calculate_measurements(
    minimum,
    maximum,
    sample_sum,
    square_sum,
    sample_count=1024,
    input_span=12.5
):
    if sample_count <= 0:
        raise ValueError("Invalid sample count")

    if square_sum < 0:
        raise ValueError("Invalid square sum")

    volts_per_count = input_span / 4096

    dc = sample_sum / sample_count
    rms = math.sqrt(square_sum / sample_count)

    ac_rms = math.sqrt(
        max(0.0, rms**2 - dc**2)
    )

    return {
        "minimum_v": minimum * volts_per_count,
        "maximum_v": maximum * volts_per_count,
        "peak_to_peak_v": (
            maximum - minimum
        ) * volts_per_count,
        "dc_offset_v": dc * volts_per_count,
        "rms_v": rms * volts_per_count,
        "ac_rms_v": ac_rms * volts_per_count
    }