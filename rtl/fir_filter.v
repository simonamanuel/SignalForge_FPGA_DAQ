`timescale 1ns/1ps

module fir_filter (
    input  wire               clk,
    input  wire               rst,

    input  wire               sample_valid,
    input  wire signed [11:0] sample_in,

    input  wire [1:0]         filter_mode,

    output reg signed [11:0] sample_out,
    output reg                output_valid
);

    reg signed [11:0] delay_line [0:7];

    reg signed [15:0] sum4;
    reg signed [15:0] sum8;

    wire signed [15:0] next_sum4;
    wire signed [15:0] next_sum8;

    integer i;

    assign next_sum4 =
        sum4 + sample_in - delay_line[3];

    assign next_sum8 =
        sum8 + sample_in - delay_line[7];

    always @(posedge clk) begin

        if (rst) begin

            sum4 <= 0;
            sum8 <= 0;

            sample_out <= 0;
            output_valid <= 0;

            for (i = 0; i < 8; i = i + 1)
                delay_line[i] <= 0;

        end
        else begin

            output_valid <= 0;

            if (sample_valid) begin

                for (i = 7; i > 0; i = i - 1)
                    delay_line[i] <= delay_line[i-1];

                delay_line[0] <= sample_in;

                sum4 <= next_sum4;
                sum8 <= next_sum8;

                case (filter_mode)

                    2'b00:
                        sample_out <= sample_in;

                    2'b01:
                        sample_out <= next_sum4 >>> 2;

                    2'b10:
                        sample_out <= next_sum8 >>> 3;

                    default:
                        sample_out <= sample_in;

                endcase

                output_valid <= 1;

            end

        end

    end

endmodule