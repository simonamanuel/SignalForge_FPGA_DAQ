
`timescale 1ns/1ps

module acquisition_ctrl #(
    parameter DATA_WIDTH = 12
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  sample_en,

    // ADC interface
    output reg                   adc_start,
    input  wire                  adc_valid,
    input  wire [DATA_WIDTH-1:0] adc_ch1,
    input  wire [DATA_WIDTH-1:0] adc_ch2,

    // Acquired samples
    output reg  [DATA_WIDTH-1:0] sample_ch1,
    output reg  [DATA_WIDTH-1:0] sample_ch2,
    output reg                   sample_valid,

    // Status
    output reg                   busy,
    output reg                   overrun
);

    always @(posedge clk) begin
        if (rst) begin
            adc_start    <= 1'b0;
            sample_valid <= 1'b0;
            sample_ch1   <= 0;
            sample_ch2   <= 0;
            busy         <= 1'b0;
            overrun      <= 1'b0;
        end
        else begin
            adc_start    <= 1'b0;
            sample_valid <= 1'b0;

            // Capture completed ADC conversion
            if (busy && adc_valid) begin
                sample_ch1   <= adc_ch1;
                sample_ch2   <= adc_ch2;
                sample_valid <= 1'b1;
                busy         <= 1'b0;
            end

            // Request a new ADC conversion
            if (sample_en) begin
                if (!busy || adc_valid) begin
                    adc_start <= 1'b1;
                    busy      <= 1'b1;
                end
                else begin
                    overrun <= 1'b1;
                end
            end
        end
    end

endmodule
