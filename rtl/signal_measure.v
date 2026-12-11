`timescale 1ns/1ps

module signal_measure (
    input  wire               clk,
    input  wire               rst,

    input  wire               sample_valid,
    input  wire signed [11:0] sample_in,

    output reg signed [11:0] min_value,
    output reg signed [11:0] max_value,

    output wire [11:0]       peak_to_peak,

    output reg signed [23:0] sample_sum,
    output reg [35:0]        square_sum,

    output reg               frame_valid
);

    localparam FRAME_SIZE = 1024;

    reg [9:0] count;

    reg signed [11:0] running_min;
    reg signed [11:0] running_max;

    reg signed [23:0] sum_acc;
    reg [35:0] square_acc;

    wire signed [23:0] sample_square;

    wire signed [11:0] next_min;
    wire signed [11:0] next_max;

    wire signed [23:0] next_sum;
    wire [35:0] next_square_sum;

    assign sample_square =
        sample_in * sample_in;

    assign next_min =
        (count == 0 || sample_in < running_min)
        ? sample_in : running_min;

    assign next_max =
        (count == 0 || sample_in > running_max)
        ? sample_in : running_max;

    assign next_sum =
        sum_acc + sample_in;

    assign next_square_sum =
        square_acc + $unsigned(sample_square);

    assign peak_to_peak =
        $unsigned(max_value) -
        $unsigned(min_value);

    always @(posedge clk) begin

        if (rst) begin

            count <= 0;

            running_min <= 0;
            running_max <= 0;

            sum_acc <= 0;
            square_acc <= 0;

            min_value <= 0;
            max_value <= 0;

            sample_sum <= 0;
            square_sum <= 0;

            frame_valid <= 0;

        end
        else begin

            frame_valid <= 0;

            if (sample_valid) begin

                if (count == FRAME_SIZE - 1) begin

                    min_value <= next_min;
                    max_value <= next_max;

                    sample_sum <= next_sum;
                    square_sum <= next_square_sum;

                    frame_valid <= 1;

                    count <= 0;

                    running_min <= 0;
                    running_max <= 0;

                    sum_acc <= 0;
                    square_acc <= 0;

                end
                else begin

                    count <= count + 1'b1;

                    running_min <= next_min;
                    running_max <= next_max;

                    sum_acc <= next_sum;
                    square_acc <= next_square_sum;

                end

            end

        end

    end

endmodule