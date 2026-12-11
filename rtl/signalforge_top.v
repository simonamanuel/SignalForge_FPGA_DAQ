`timescale 1ns/1ps

module signalforge_top #(parameter SAMPLE_RATE=1_000_000, parameter ENABLE_STREAM_BACKPRESSURE=0) (
    input wire clk,
    input wire rst,

    // Acquisition commands
    input wire arm,
    input wire stop,
    input wire triggered_mode,

    // Trigger configuration
    input wire trigger_channel,
    input wire trigger_edge,
    input wire [11:0] trigger_level,

    // DSP configuration
    input wire process_start,
    input wire [1:0] filter_mode,
    input wire fft_channel,

    // External ADC interface
    output wire adc_start,
    input wire adc_valid,
    input wire [11:0] adc_ch1,
    input wire [11:0] adc_ch2,

    // Raw sample interface
    input wire raw_rd_en,
    output wire [11:0] raw_ch1,
    output wire [11:0] raw_ch2,
    output wire raw_valid,

    // Filtered sample interface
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

    output wire measurement_valid,

    // FFT spectrum interface
    output wire signed [17:0] spectrum_real,
    output wire signed [17:0] spectrum_imag,
    output wire [36:0] spectrum_power,
    output wire [9:0] spectrum_bin,

    output wire spectrum_valid,
    input wire spectrum_ready,
    output wire spectrum_last,

    // Acquisition status
    output wire capture_active,
    output wire waiting_trigger,
    output wire capture_done,
    output wire trigger_pulse,

    output wire full,
    output wire empty,
    output wire [10:0] level,

    // Processing status
    output wire frame_ready,
    output wire frame_busy,
    output reg frame_done,

    // Error status
    output wire overrun,
    output wire overflow,
    output wire underflow,
    input wire stream_ready
);

    localparam IDLE        = 3'd0;
    localparam CLEAR      = 3'd1;
    localparam REQUEST    = 3'd2;
    localparam WAIT_SAMPLE = 3'd3;
    localparam SPECTRUM    = 3'd4;

    reg [2:0] state;

    reg [9:0] processed_count;

    reg [1:0] selected_filter;
    reg selected_channel;
    reg armed_triggered;

    wire accept_start;
    wire arm_allowed;

    wire fifo_rd_en;
    wire fifo_rd_valid;

    wire [11:0] fifo_ch1;
    wire [11:0] fifo_ch2;

    wire processing_reset;
    wire processing_sample_valid;

    wire fft_sample_ready;
    wire signed [11:0] fft_sample;
    wire fft_input_valid;

    // Processing control

    assign frame_busy = (state != IDLE);

    assign frame_ready =
        capture_done && full && !frame_busy;

    assign accept_start =
        process_start && frame_ready && !stop;

    assign arm_allowed =
        arm && !frame_busy && !accept_start && !stop;

    assign processing_reset =
        rst || (state == CLEAR);

    // FIFO data routing

    assign fifo_rd_en =
        ((state == REQUEST) && (!ENABLE_STREAM_BACKPRESSURE || stream_ready)) ||
        (
            state == IDLE &&
            !accept_start &&
            raw_rd_en &&
            (!capture_active || !armed_triggered)
        );

    assign raw_ch1 = fifo_ch1;
    assign raw_ch2 = fifo_ch2;

    assign raw_valid =
        fifo_rd_valid && (state == IDLE);

    assign processing_sample_valid =
        fifo_rd_valid && (state == WAIT_SAMPLE);

    // FFT input channel selection

    assign fft_sample =
        selected_channel
        ? filtered_ch2
        : filtered_ch1;

    assign fft_input_valid =
        filtered_valid && (state == WAIT_SAMPLE);

    // Spectrum magnitude squared

    wire signed [35:0] real_squared;
    wire signed [35:0] imag_squared;

    assign real_squared =
        spectrum_real * spectrum_real;

    assign imag_squared =
        spectrum_imag * spectrum_imag;

    assign spectrum_power =
        {1'b0, real_squared} +
        {1'b0, imag_squared};

    // Acquisition engine

    acquisition_engine #(.SAMPLE_RATE(SAMPLE_RATE)) acquisition_inst (
        .clk(clk),
        .rst(rst),

        .arm(arm_allowed),
        .stop(stop),
        .triggered_mode(triggered_mode),

        .trigger_channel(trigger_channel),
        .trigger_edge(trigger_edge),
        .trigger_level(trigger_level),

        .adc_start(adc_start),
        .adc_valid(adc_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2),

        .rd_en(fifo_rd_en),
        .rd_ch1(fifo_ch1),
        .rd_ch2(fifo_ch2),
        .rd_valid(fifo_rd_valid),

        .capture_active(capture_active),
        .waiting_trigger(waiting_trigger),
        .capture_done(capture_done),
        .trigger_pulse(trigger_pulse),

        .full(full),
        .empty(empty),
        .level(level),

        .overrun(overrun),
        .overflow(overflow),
        .underflow(underflow)
    );

    // Dual-channel DSP

    dsp_top dsp_inst (
        .clk(clk),
        .rst(processing_reset),

        .sample_valid(processing_sample_valid),
        .adc_ch1(fifo_ch1),
        .adc_ch2(fifo_ch2),

        .filter_mode(selected_filter),

        .filtered_ch1(filtered_ch1),
        .filtered_ch2(filtered_ch2),
        .filtered_valid(filtered_valid),

        .min_ch1(min_ch1),
        .max_ch1(max_ch1),
        .vpp_ch1(vpp_ch1),
        .sum_ch1(sum_ch1),
        .energy_ch1(energy_ch1),

        .min_ch2(min_ch2),
        .max_ch2(max_ch2),
        .vpp_ch2(vpp_ch2),
        .sum_ch2(sum_ch2),
        .energy_ch2(energy_ch2),

        .measurement_valid(measurement_valid)
    );

    // Shared hardware FFT

    fft_core fft_inst (
        .clk(clk),
        .rst(processing_reset),

        .sample_in(fft_sample),
        .sample_valid(fft_input_valid),
        .sample_ready(fft_sample_ready),

        .fft_real(spectrum_real),
        .fft_imag(spectrum_imag),
        .fft_bin(spectrum_bin),

        .fft_valid(spectrum_valid),
        .fft_ready(spectrum_ready),
        .fft_last(spectrum_last),

        .busy()
    );

    // Frame processing controller

    always @(posedge clk) begin

        if (rst) begin

            state <= IDLE;

            processed_count <= 0;

            selected_filter <= 0;
            selected_channel <= 0;
            armed_triggered <= 0;

            frame_done <= 0;

        end
        else begin

            frame_done <= 0;

            if (arm_allowed && empty && !capture_active)
                armed_triggered <= triggered_mode;

            case (state)

                IDLE: begin

                    if (accept_start) begin

                        selected_filter <= filter_mode;
                        selected_channel <= fft_channel;

                        processed_count <= 0;

                        state <= CLEAR;

                    end

                end

                CLEAR: begin

                    state <= REQUEST;

                end

                REQUEST: begin

                    if (!ENABLE_STREAM_BACKPRESSURE || stream_ready) state <= WAIT_SAMPLE;

                end

                WAIT_SAMPLE: begin

                    if (filtered_valid &&
                        fft_sample_ready) begin

                        if (processed_count == 1023) begin

                            state <= SPECTRUM;

                        end
                        else begin

                            processed_count <=
                                processed_count + 1'b1;

                            state <= REQUEST;

                        end

                    end

                end

                SPECTRUM: begin

                    if (spectrum_valid &&
                        spectrum_ready &&
                        spectrum_last) begin

                        frame_done <= 1;

                        state <= IDLE;

                    end

                end

                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule