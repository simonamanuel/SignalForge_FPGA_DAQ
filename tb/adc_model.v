
`timescale 1ns/1ps

module adc_model #(
    parameter CONVERSION_CYCLES = 8
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        adc_start,

    output reg         adc_valid,
    output reg [11:0]  adc_ch1,
    output reg [11:0]  adc_ch2
);

    reg busy;
    reg [11:0] sample_index;
    integer remaining;

    always @(posedge clk) begin
        if (rst) begin
            busy         <= 0;
            remaining    <= 0;
            sample_index <= 0;
            adc_valid    <= 0;
            adc_ch1      <= 0;
            adc_ch2      <= 0;
        end
        else begin
            adc_valid <= 0;

            if (busy) begin
                if (remaining == 1) begin
                    adc_ch1 <= 12'h100 + sample_index;
                    adc_ch2 <= 12'h800 + sample_index;

                    sample_index <= sample_index + 1'b1;
                    adc_valid    <= 1;
                    busy         <= 0;
                    remaining    <= 0;
                end
                else begin
                    remaining <= remaining - 1;
                end
            end
            else if (adc_start) begin
                busy      <= 1;
                remaining <= CONVERSION_CYCLES;
            end
        end
    end

endmodule
