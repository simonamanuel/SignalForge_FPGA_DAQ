`timescale 1ns/1ps

module acquisition_top #(
    parameter CLK_FREQ = 50_000_000,
    parameter SAMPLE_RATE = 1_000_000,
    parameter DATA_WIDTH = 12
)(
    input  wire                  clk,
    input  wire                  rst,

    // External ADC interface
    output wire                  adc_start,
    input  wire                  adc_valid,
    input  wire [DATA_WIDTH-1:0] adc_ch1,
    input  wire [DATA_WIDTH-1:0] adc_ch2,

    // Acquisition outputs
    output wire [DATA_WIDTH-1:0] sample_ch1,
    output wire [DATA_WIDTH-1:0] sample_ch2,
    output wire                  sample_valid,

    // Status outputs
    output wire                  busy,
    output wire                  overrun
);

    wire sample_en;

    // Sampling timing generator
    sample_timer #(
        .CLK_FREQ(CLK_FREQ),
        .SAMPLE_RATE(SAMPLE_RATE)
    ) timer_inst (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en)
    );

    // Dual-channel acquisition controller
    acquisition_ctrl #(
        .DATA_WIDTH(DATA_WIDTH)
    ) acquisition_inst (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),

        .adc_start(adc_start),
        .adc_valid(adc_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2),

        .sample_ch1(sample_ch1),
        .sample_ch2(sample_ch2),
        .sample_valid(sample_valid),

        .busy(busy),
        .overrun(overrun)
    );

endmodule