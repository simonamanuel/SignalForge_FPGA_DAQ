`timescale 1ns/1ps

module dsp_top_tb;

    reg clk = 0;
    reg rst = 1;

    reg sample_valid = 0;

    reg [11:0] adc_ch1 = 12'h800;
    reg [11:0] adc_ch2 = 12'h800;

    reg [1:0] filter_mode = 0;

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

    integer i;

    always #10 clk = ~clk;

    dsp_top dut (
        .clk(clk),
        .rst(rst),

        .sample_valid(sample_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2),

        .filter_mode(filter_mode),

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

    task reset_system;

        begin

            @(negedge clk);

            rst = 1;
            sample_valid = 0;

            repeat (5) @(negedge clk);

            rst = 0;

        end

    endtask

    task send_sample;

        input valid;
        input [11:0] ch1;
        input [11:0] ch2;

        begin

            @(negedge clk);

            sample_valid = valid;

            adc_ch1 = ch1;
            adc_ch2 = ch2;

            @(posedge clk);
            #1;

        end

    endtask

    task check_filtered;

        input signed [11:0] expected_ch1;
        input signed [11:0] expected_ch2;

        begin

            if (!filtered_valid)
                $fatal(1, "FAIL: Filtered valid");

            if (filtered_ch1 !== expected_ch1)
                $fatal(1, "FAIL: CH1 filter output");

            if (filtered_ch2 !== expected_ch2)
                $fatal(1, "FAIL: CH2 filter output");

        end

    endtask

    initial begin

        // Test 1: Signed conversion

        reset_system();

        filter_mode = 2'b00;

        send_sample(1, 12'h000, 12'hFFF);

        check_filtered(-2048, 2047);

        send_sample(1, 12'h800, 12'h800);

        check_filtered(0, 0);

        $display("PASS: Signed ADC conversion");
        $display("PASS: Filter bypass");

        // Test 2: Four-tap FIR impulse response

        reset_system();

        filter_mode = 2'b01;

        send_sample(1, 2848, 1248);

        check_filtered(200, -200);

        // Invalid samples must not advance filter history

        send_sample(0, 12'hFFF, 12'h000);

        if (filtered_valid)
            $fatal(1, "FAIL: Invalid sample rejection");

        for (i = 0; i < 3; i = i + 1) begin

            send_sample(1, 2048, 2048);

            check_filtered(200, -200);

        end

        send_sample(1, 2048, 2048);

        check_filtered(0, 0);

        $display("PASS: Four-tap FIR response");
        $display("PASS: Invalid sample rejection");

        // Test 3: Eight-tap FIR impulse response

        reset_system();

        filter_mode = 2'b10;

        send_sample(1, 2848, 1248);

        check_filtered(100, -100);

        for (i = 0; i < 7; i = i + 1) begin

            send_sample(1, 2048, 2048);

            check_filtered(100, -100);

        end

        send_sample(1, 2048, 2048);

        check_filtered(0, 0);

        $display("PASS: Eight-tap FIR response");

        // Test 4: Full measurement frame

        reset_system();

        filter_mode = 2'b00;

        for (i = 0; i < 1024; i = i + 1) begin

            if (i % 2 == 0)
                send_sample(1, 3072, 0);
            else
                send_sample(1, 1024, 0);

            if (measurement_valid)
                $fatal(1, "FAIL: Early measurement");

        end

        send_sample(0, 2048, 2048);

        if (!measurement_valid)
            $fatal(1, "FAIL: Measurement valid");

        // Channel 1: Alternating +1024 and -1024

        if (min_ch1 !== -12'sd1024)
            $fatal(1, "FAIL: CH1 minimum");

        if (max_ch1 !== 12'sd1024)
            $fatal(1, "FAIL: CH1 maximum");

        if (vpp_ch1 !== 12'd2048)
            $fatal(1, "FAIL: CH1 peak-to-peak");

        if (sum_ch1 !== 24'sd0)
            $fatal(1, "FAIL: CH1 sum");

        if (energy_ch1 !== 36'd1073741824)
            $fatal(1, "FAIL: CH1 square sum");

        // Channel 2: Constant -2048

        if (min_ch2 !== 12'sh800)
            $fatal(1, "FAIL: CH2 minimum");

        if (max_ch2 !== 12'sh800)
            $fatal(1, "FAIL: CH2 maximum");

        if (vpp_ch2 !== 12'd0)
            $fatal(1, "FAIL: CH2 peak-to-peak");

        if (sum_ch2 !== -24'sd2097152)
            $fatal(1, "FAIL: CH2 sum");

        if (energy_ch2 !== 36'd4294967296)
            $fatal(1, "FAIL: CH2 square sum");

        $display("PASS: 1024-sample measurement");
        $display("PASS: Minimum and maximum");
        $display("PASS: Peak-to-peak measurement");
        $display("PASS: Signed DC accumulation");
        $display("PASS: RMS square accumulation");
        $display("PASS: Accumulator width");

        // Test 5: Measurement pulse duration

        send_sample(0, 2048, 2048);

        if (measurement_valid)
            $fatal(1, "FAIL: Measurement pulse");

        $display("PASS: Measurement pulse timing");

        // Test 6: Consecutive measurement frame

        for (i = 0; i < 1024; i = i + 1)
            send_sample(1, 4095, 2048);

        send_sample(0, 2048, 2048);

        if (!measurement_valid)
            $fatal(1, "FAIL: Second frame");

        if (min_ch1 !== 12'sd2047 ||
            max_ch1 !== 12'sd2047 ||
            vpp_ch1 !== 0 ||
            sum_ch1 !== 24'sd2096128 ||
            energy_ch1 !== 36'd4290774016)

            $fatal(1, "FAIL: Second CH1 frame");

        if (sum_ch2 !== 0 || energy_ch2 !== 0)
            $fatal(1, "FAIL: Second CH2 frame");

        $display("PASS: Consecutive measurement frames");

        $display("ALL DSP TESTS PASSED");

        $finish;

    end

endmodule