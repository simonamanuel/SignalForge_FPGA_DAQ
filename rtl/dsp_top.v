`timescale 1ns/1ps

module dsp_top (
    input wire clk,
    input wire rst,

    // Raw ADC samples

    input wire sample_valid,
    input wire [11:0] adc_ch1,
    input wire [11:0] adc_ch2,

    // Filter configuration

    input wire [1:0] filter_mode,

    // Filtered samples

    output wire signed [11:0] filtered_ch1,
    output wire signed [11:0] filtered_ch2,
    output wire filtered_valid,

    // Channel 1 measurements

    output wire signed [11:0] min_ch1,
    output wire signed [11:0] max_ch1,
    output wire [11:0] vpp_ch1,

    output wire signed [23:0] sum_ch1,
    output wire [35:0] energy_ch1,

    // Channel 2 measurements

    output wire signed [11:0] min_ch2,
    output wire signed [11:0] max_ch2,
    output wire [11:0] vpp_ch2,

    output wire signed [23:0] sum_ch2,
    output wire [35:0] energy_ch2,

    // Measurement status

    output wire measurement_valid
);

    wire signed [11:0] signed_ch1;
    wire signed [11:0] signed_ch2;

    wire valid_ch1;
    wire valid_ch2;

    wire frame_ch1;
    wire frame_ch2;

    // Offset binary to two's complement

    assign signed_ch1 = adc_ch1 ^ 12'h800;
    assign signed_ch2 = adc_ch2 ^ 12'h800;

    assign filtered_valid =
        valid_ch1 && valid_ch2;

    assign measurement_valid =
        frame_ch1 && frame_ch2;

    // Channel 1 FIR filter

    fir_filter filter_ch1 (
        .clk(clk),
        .rst(rst),

        .sample_valid(sample_valid),
        .sample_in(signed_ch1),

        .filter_mode(filter_mode),

        .sample_out(filtered_ch1),
        .output_valid(valid_ch1)
    );

    // Channel 2 FIR filter

    fir_filter filter_ch2 (
        .clk(clk),
        .rst(rst),

        .sample_valid(sample_valid),
        .sample_in(signed_ch2),

        .filter_mode(filter_mode),

        .sample_out(filtered_ch2),
        .output_valid(valid_ch2)
    );

    // Channel 1 measurement engine

    signal_measure measure_ch1 (
        .clk(clk),
        .rst(rst),

        .sample_valid(filtered_valid),
        .sample_in(filtered_ch1),

        .min_value(min_ch1),
        .max_value(max_ch1),
        .peak_to_peak(vpp_ch1),

        .sample_sum(sum_ch1),
        .square_sum(energy_ch1),

        .frame_valid(frame_ch1)
    );

    // Channel 2 measurement engine

    signal_measure measure_ch2 (
        .clk(clk),
        .rst(rst),

        .sample_valid(filtered_valid),
        .sample_in(filtered_ch2),

        .min_value(min_ch2),
        .max_value(max_ch2),
        .peak_to_peak(vpp_ch2),

        .sample_sum(sum_ch2),
        .square_sum(energy_ch2),

        .frame_valid(frame_ch2)
    );

endmodule