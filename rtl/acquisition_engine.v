`timescale 1ns/1ps

module acquisition_engine #(
    parameter CLK_FREQ = 50_000_000,
    parameter SAMPLE_RATE = 1_000_000,
    parameter DATA_WIDTH = 12,
    parameter ADDR_WIDTH = 10
)(
    input wire clk,
    input wire rst,

    // Acquisition configuration
    input wire arm,
    input wire stop,
    input wire triggered_mode,

    input wire trigger_channel,
    input wire trigger_edge,
    input wire [DATA_WIDTH-1:0] trigger_level,

    // ADC interface
    output wire adc_start,
    input wire adc_valid,
    input wire [DATA_WIDTH-1:0] adc_ch1,
    input wire [DATA_WIDTH-1:0] adc_ch2,

    // FIFO read interface
    input wire rd_en,
    output wire [DATA_WIDTH-1:0] rd_ch1,
    output wire [DATA_WIDTH-1:0] rd_ch2,
    output wire rd_valid,

    // Acquisition status
    output wire capture_active,
    output wire waiting_trigger,
    output wire capture_done,
    output wire trigger_pulse,

    // Memory status
    output wire full,
    output wire empty,
    output wire [ADDR_WIDTH:0] level,

    // Error status
    output wire overrun,
    output wire overflow,
    output wire underflow
);

    localparam DEPTH = 2**ADDR_WIDTH;

    localparam IDLE         = 3'd0;
    localparam CONTINUOUS   = 3'd1;
    localparam WAIT_TRIGGER = 3'd2;
    localparam CAPTURE      = 3'd3;
    localparam DONE         = 3'd4;

    reg [2:0] state;

    reg [ADDR_WIDTH:0] capture_count;

    wire [DATA_WIDTH-1:0] sample_ch1;
    wire [DATA_WIDTH-1:0] sample_ch2;

    wire sample_valid;
    wire busy;

    reg [DATA_WIDTH-1:0] aligned_ch1;
    reg [DATA_WIDTH-1:0] aligned_ch2;

    reg aligned_valid;

    wire fifo_wr_en;
    wire write_accepted;

    assign capture_active =
        (state == CONTINUOUS) ||
        (state == WAIT_TRIGGER) ||
        (state == CAPTURE);

    assign waiting_trigger =
        (state == WAIT_TRIGGER);

    assign capture_done =
        (state == DONE);

    assign fifo_wr_en =
        !rst &&
        !stop &&
        aligned_valid &&
        (
            (state == CONTINUOUS) ||
            (state == CAPTURE) ||
            ((state == WAIT_TRIGGER) && trigger_pulse)
        );

    assign write_accepted =
        fifo_wr_en && !full;

    // Integrated acquisition subsystem

    acquisition_top #(
        .CLK_FREQ(CLK_FREQ),
        .SAMPLE_RATE(SAMPLE_RATE),
        .DATA_WIDTH(DATA_WIDTH)
    ) acquisition_inst (
        .clk(clk),
        .rst(rst),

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

    // Configurable trigger detector

    trigger_ctrl #(
        .DATA_WIDTH(DATA_WIDTH)
    ) trigger_inst (
        .clk(clk),
        .rst(rst),

        .sample_valid(sample_valid),
        .sample_ch1(sample_ch1),
        .sample_ch2(sample_ch2),

        .trigger_enable(waiting_trigger),
        .trigger_channel(trigger_channel),
        .trigger_edge(trigger_edge),
        .trigger_level(trigger_level),

        .trigger_pulse(trigger_pulse)
    );

    // Align samples with trigger detector latency

    always @(posedge clk) begin

        if (rst) begin
            aligned_ch1   <= 0;
            aligned_ch2   <= 0;
            aligned_valid <= 1'b0;
        end
        else begin

            aligned_valid <= sample_valid;

            if (sample_valid) begin
                aligned_ch1 <= sample_ch1;
                aligned_ch2 <= sample_ch2;
            end

        end

    end

    // Dual-channel acquisition memory

    sample_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) fifo_inst (
        .clk(clk),
        .rst(rst),

        .wr_en(fifo_wr_en),
        .wr_ch1(aligned_ch1),
        .wr_ch2(aligned_ch2),

        .rd_en(rd_en),
        .rd_ch1(rd_ch1),
        .rd_ch2(rd_ch2),
        .rd_valid(rd_valid),

        .full(full),
        .empty(empty),
        .level(level),

        .overflow(overflow),
        .underflow(underflow)
    );

    // Acquisition state machine

    always @(posedge clk) begin

        if (rst) begin

            state <= IDLE;
            capture_count <= 0;

        end
        else if (stop) begin

            state <= IDLE;
            capture_count <= 0;

        end
        else begin

            case (state)

                IDLE, DONE: begin

                    if (arm && empty) begin

                        capture_count <= 0;

                        if (triggered_mode)
                            state <= WAIT_TRIGGER;
                        else
                            state <= CONTINUOUS;

                    end

                end

                CONTINUOUS: begin

                    state <= CONTINUOUS;

                end

                WAIT_TRIGGER: begin

                    if (trigger_pulse &&
                        write_accepted) begin

                        capture_count <= 1;

                        if (DEPTH == 1)
                            state <= DONE;
                        else
                            state <= CAPTURE;

                    end

                end

                CAPTURE: begin

                    if (write_accepted) begin

                        capture_count <=
                            capture_count + 1'b1;

                        if (capture_count == DEPTH - 1)
                            state <= DONE;

                    end

                end

                default: begin

                    state <= IDLE;
                    capture_count <= 0;

                end

            endcase

        end

    end

endmodule