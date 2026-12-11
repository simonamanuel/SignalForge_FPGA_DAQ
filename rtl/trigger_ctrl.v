`timescale 1ns/1ps

module trigger_ctrl #(
    parameter DATA_WIDTH = 12
)(
    input  wire                  clk,
    input  wire                  rst,

    // Acquired samples
    input  wire                  sample_valid,
    input  wire [DATA_WIDTH-1:0] sample_ch1,
    input  wire [DATA_WIDTH-1:0] sample_ch2,

    // Trigger configuration
    input  wire                  trigger_enable,
    input  wire                  trigger_channel,
    input  wire                  trigger_edge,
    input  wire [DATA_WIDTH-1:0] trigger_level,

    // Trigger output
    output reg                   trigger_pulse
);

    reg [DATA_WIDTH-1:0] previous_sample;
    reg previous_valid;
    reg previous_channel;

    wire [DATA_WIDTH-1:0] selected_sample;

    assign selected_sample =
        trigger_channel ? sample_ch2 : sample_ch1;

    always @(posedge clk) begin

        if (rst) begin

            previous_sample  <= 0;
            previous_valid   <= 1'b0;
            previous_channel <= 1'b0;
            trigger_pulse    <= 1'b0;

        end
        else begin

            trigger_pulse <= 1'b0;

            if (!trigger_enable) begin

                previous_valid <= 1'b0;

            end
            else if (sample_valid) begin

                if (previous_valid &&
                    previous_channel == trigger_channel) begin

                    // Rising-edge trigger

                    if (!trigger_edge) begin

                        if (previous_sample < trigger_level &&
                            selected_sample >= trigger_level)

                            trigger_pulse <= 1'b1;

                    end

                    // Falling-edge trigger

                    else begin

                        if (previous_sample > trigger_level &&
                            selected_sample <= trigger_level)

                            trigger_pulse <= 1'b1;

                    end

                end

                previous_sample  <= selected_sample;
                previous_valid   <= 1'b1;
                previous_channel <= trigger_channel;

            end

        end

    end

endmodule