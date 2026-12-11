`timescale 1ns/1ps

module signalforge_top_tb;

    reg clk = 0;
    reg rst = 1;

    reg arm = 0;
    reg stop = 0;
    reg triggered_mode = 1;

    reg trigger_channel = 0;
    reg trigger_edge = 0;
    reg [11:0] trigger_level = 2048;

    reg process_start = 0;

    reg [1:0] filter_mode = 0;
    reg fft_channel = 0;

    reg raw_rd_en = 0;

    wire adc_start;

    reg adc_valid = 0;

    reg [11:0] adc_ch1 = 0;
    reg [11:0] adc_ch2 = 0;

    reg [11:0] stimulus_ch1 = 1900;
    reg [11:0] stimulus_ch2 = 1792;

    wire [11:0] raw_ch1;
    wire [11:0] raw_ch2;
    wire raw_valid;

    wire signed [11:0] filtered_ch1;
    wire signed [11:0] filtered_ch2;

    wire filtered_valid;

    wire signed [11:0] min_ch1;
    wire signed [11:0] max_ch1;

    wire [11:0] vpp_ch1;

    wire signed [23:0] sum_ch1;
    wire [35:0] energy_ch1;

    wire signed [11:0] min_ch2;
    wire signed [11:0] max_ch2;

    wire [11:0] vpp_ch2;

    wire signed [23:0] sum_ch2;
    wire [35:0] energy_ch2;

    wire measurement_valid;

    wire signed [17:0] spectrum_real;
    wire signed [17:0] spectrum_imag;

    wire [36:0] spectrum_power;
    wire [9:0] spectrum_bin;

    wire spectrum_valid;
    reg spectrum_ready = 1;
    wire spectrum_last;

    wire capture_active;
    wire waiting_trigger;
    wire capture_done;
    wire trigger_pulse;

    wire full;
    wire empty;
    wire [10:0] level;

    wire frame_ready;
    wire frame_busy;
    wire frame_done;

    wire overrun;
    wire overflow;
    wire underflow;

    integer filtered_count = 0;
    integer measurement_count = 0;
    integer spectrum_count = 0;

    integer flow_count = 0;

    integer expected_amplitude;
    integer expected_dc;
    reg signed [63:0] expected_power;
    integer expected_real;
    integer expected_imag;

    always #10 clk = ~clk;

    signalforge_top dut (
        .clk(clk),
        .rst(rst),

        .arm(arm),
        .stop(stop),
        .triggered_mode(triggered_mode),

        .trigger_channel(trigger_channel),
        .trigger_edge(trigger_edge),
        .trigger_level(trigger_level),

        .process_start(process_start),
        .filter_mode(filter_mode),
        .fft_channel(fft_channel),

        .adc_start(adc_start),
        .adc_valid(adc_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2),

        .raw_rd_en(raw_rd_en),
        .raw_ch1(raw_ch1),
        .raw_ch2(raw_ch2),
        .raw_valid(raw_valid),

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

        .measurement_valid(measurement_valid),

        .spectrum_real(spectrum_real),
        .spectrum_imag(spectrum_imag),
        .spectrum_power(spectrum_power),
        .spectrum_bin(spectrum_bin),

        .spectrum_valid(spectrum_valid),
        .spectrum_ready(spectrum_ready),
        .spectrum_last(spectrum_last),

        .capture_active(capture_active),
        .waiting_trigger(waiting_trigger),
        .capture_done(capture_done),
        .trigger_pulse(trigger_pulse),

        .full(full),
        .empty(empty),
        .level(level),

        .frame_ready(frame_ready),
        .frame_busy(frame_busy),
        .frame_done(frame_done),

        .overrun(overrun),
        .overflow(overflow),
        .underflow(underflow)
    );

    // Virtual dual-channel ADC

    always @(posedge clk) begin

        if (rst) begin

            adc_valid <= 0;
            adc_ch1 <= 0;
            adc_ch2 <= 0;

        end
        else begin

            adc_valid <= adc_start;

            if (adc_start) begin

                adc_ch1 <= stimulus_ch1;
                adc_ch2 <= stimulus_ch2;

            end

        end

    end

    // Exercise FFT output flow control

    always @(negedge clk) begin

        flow_count = flow_count + 1;

        spectrum_ready =
            (flow_count % 7 != 0);

    end

    // Verify processed waveforms and measurements

    always @(posedge clk) begin

        if (!rst) begin

            if (filtered_valid) begin

                expected_amplitude = 256;

                if (filter_mode == 1 &&
                    filtered_count < 3)

                    expected_amplitude =
                        64 * (filtered_count + 1);

                if ($signed(filtered_ch1) !=
                    expected_amplitude)

                    $fatal(1, "FAIL: CH1 filtered data");

                if ($signed(filtered_ch2) !=
                    -expected_amplitude)

                    $fatal(1, "FAIL: CH2 filtered data");

                filtered_count =
                    filtered_count + 1;

            end

            if (measurement_valid) begin

                measurement_count =
                    measurement_count + 1;

                if (filter_mode == 0) begin

                    if (min_ch1 != 256 ||
                        max_ch1 != 256 ||
                        vpp_ch1 != 0 ||
                        sum_ch1 != 262144 ||
                        energy_ch1 != 36'd67108864)

                        $fatal(1, "FAIL: CH1 measurements");

                    if (min_ch2 != -256 ||
                        max_ch2 != -256 ||
                        vpp_ch2 != 0 ||
                        sum_ch2 != -262144 ||
                        energy_ch2 != 36'd67108864)

                        $fatal(1, "FAIL: CH2 measurements");

                end
                else begin

                    if (min_ch1 != 64 ||
                        max_ch1 != 256 ||
                        vpp_ch1 != 192 ||
                        sum_ch1 != 261760 ||
                        energy_ch1 != 36'd66969600)

                        $fatal(1, "FAIL: Filtered CH1 measurements");

                    if (min_ch2 != -256 ||
                        max_ch2 != -64 ||
                        vpp_ch2 != 192 ||
                        sum_ch2 != -261760 ||
                        energy_ch2 != 36'd66969600)

                        $fatal(1, "FAIL: Filtered CH2 measurements");

                end

            end

            // Verify FFT output

            if (spectrum_valid && spectrum_ready) begin

                if (spectrum_bin != spectrum_count)
                    $fatal(1, "FAIL: Spectrum bin order");

                expected_real = $signed(spectrum_real);
                expected_imag = $signed(spectrum_imag);

                expected_power = $signed(expected_real) * $signed(expected_real);
                expected_power = expected_power + $signed(expected_imag) * $signed(expected_imag);
                if ({27'b0,spectrum_power} !== expected_power)
                    $fatal(1,"FAIL: Spectrum power");

                if (spectrum_count == 0) begin

                    expected_dc =
                        fft_channel ? -8192 : 8192;

                    if (filter_mode == 1)
                        expected_dc =
                            fft_channel ? -8180 : 8180;

                    if (spectrum_real != expected_dc ||
                        spectrum_imag != 0)

                        $fatal(1, "FAIL: FFT DC component");

                end
                else if (filter_mode == 0) begin

                    if (spectrum_real != 0 ||
                        spectrum_imag != 0)

                        $fatal(1, "FAIL: Unexpected AC component");

                end

                if (spectrum_last !=
                    (spectrum_count == 1023))

                    $fatal(1, "FAIL: Spectrum last flag");

                spectrum_count =
                    spectrum_count + 1;

            end

        end

    end

    task run_frame;

        input [1:0] selected_mode;
        input selected_channel;

        begin

            @(negedge clk);

            filtered_count = 0;
            measurement_count = 0;
            spectrum_count = 0;

            filter_mode = selected_mode;
            fft_channel = selected_channel;

            stimulus_ch1 = 1900;
            stimulus_ch2 = 1792;

            triggered_mode = 1;
            arm = 1;

            @(negedge clk);

            arm = 0;

            repeat (150) @(negedge clk);

            if (!waiting_trigger || !empty)
                $fatal(1, "FAIL: Trigger waiting");

            stimulus_ch1 = 2304;

            wait (frame_ready);

            @(negedge clk);

            if (!capture_done || level != 1024)
                $fatal(1, "FAIL: Complete capture");

            process_start = 1;

            @(negedge clk);

            process_start = 0;

            wait (frame_done);

            @(negedge clk);

            if (filtered_count != 1024)
                $fatal(1, "FAIL: Filtered sample count");

            if (measurement_count != 1)
                $fatal(1, "FAIL: Measurement count");

            if (spectrum_count != 1024)
                $fatal(1, "FAIL: Spectrum output count");

            if (!empty || frame_busy)
                $fatal(1, "FAIL: Frame completion");

            if (overrun || overflow || underflow)
                $fatal(1, "FAIL: Acquisition error");

            $display(
                "PASS: Complete frame filter=%0d channel=%0d",
                selected_mode,
                selected_channel
            );

        end

    endtask

    // Global timeout

    initial begin

        #10_000_000;

        $fatal(1, "FAIL: Simulation timeout");

    end

    initial begin

        repeat (5) @(negedge clk);

        rst = 0;

        // Frame 1: Channel 1, filter bypass

        run_frame(0, 0);

        $display("PASS: Triggered capture");
        $display("PASS: Dual-channel processing");
        $display("PASS: Signal measurements");
        $display("PASS: Channel 1 FFT");

        // Frame 2: Channel 2, four-tap FIR

        run_frame(1, 1);

        $display("PASS: Four-tap filtering");
        $display("PASS: Channel 2 FFT");
        $display("PASS: Spectrum power");
        $display("PASS: Spectrum flow control");
        $display("PASS: Consecutive frame acquisition");

        // Continuous raw acquisition

        @(negedge clk);

        triggered_mode = 0;
        arm = 1;

        @(negedge clk);

        arm = 0;

        wait (level >= 4);

        @(negedge clk);

        stop = 1;

        @(negedge clk);

        stop = 0;

        repeat (4) begin

            raw_rd_en = 1;

            @(posedge clk);
            #1;

            if (!raw_valid ||
                raw_ch1 != 2304 ||
                raw_ch2 != 1792)

                $fatal(1, "FAIL: Continuous raw read");

            @(negedge clk);

        end

        raw_rd_en = 0;

        if (!empty)
            $fatal(1, "FAIL: Continuous FIFO drain");

        if (overrun || overflow || underflow)
            $fatal(1, "FAIL: Final error status");

        $display("PASS: Continuous raw acquisition");
        $display("PASS: No system errors");

        $display("ALL SIGNALFORGE SYSTEM TESTS PASSED");

        $finish;

    end

endmodule