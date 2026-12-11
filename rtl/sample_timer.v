`timescale 1ns/1ps
module sample_timer #(
    parameter CLK_FREQ = 50_000_000,
    parameter SAMPLE_RATE = 1_000_000
)(
    input  wire clk,
    input  wire rst,
    output reg  sample_en
);

    localparam DIVISOR = CLK_FREQ / SAMPLE_RATE;
    localparam COUNTER_WIDTH = (DIVISOR > 1) ? $clog2(DIVISOR) : 1;

    reg [COUNTER_WIDTH-1:0] counter;

    always @(posedge clk) begin
        if (rst) begin
            counter   <= 0;
            sample_en <= 1'b0;
        end
        else begin
            if (counter == DIVISOR - 1) begin
                counter   <= 0;
                sample_en <= 1'b1;
            end
            else begin
                counter   <= counter + 1'b1;
                sample_en <= 1'b0;
            end
        end
    end

endmodule
