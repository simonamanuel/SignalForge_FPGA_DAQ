`timescale 1ns/1ps

module acquisition_engine_tb;

    localparam DEPTH = 1024;

    reg clk = 0;
    reg rst = 1;

    reg arm = 0;
    reg stop = 0;
    reg triggered_mode = 0;

    reg trigger_channel = 0;
    reg trigger_edge = 0;
    reg [11:0] trigger_level = 12'h103;

    reg rd_en = 0;

    wire adc_start;
    wire adc_valid;

    wire [11:0] adc_ch1;
    wire [11:0] adc_ch2;

    wire [11:0] rd_ch1;
    wire [11:0] rd_ch2;

    wire rd_valid;

    wire capture_active;
    wire waiting_trigger;
    wire capture_done;
    wire trigger_pulse;

    wire full;
    wire empty;

    wire [10:0] level;

    wire overrun;
    wire overflow;
    wire underflow;

    integer i;

    always #10 clk = ~clk;

    acquisition_engine dut (
        .clk(clk),
        .rst(rst),

        .arm(arm),
        .stop(stop),
        .triggered_mode(triggered_mode),

        .trigger_channel(trigger_channel),
        .trigger_edge(trigger_edge),
        .trigger_level(trigger_level),

        .adc_start(adc_start),
        .adc_valid(adc_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2),

        .rd_en(rd_en),
        .rd_ch1(rd_ch1),
        .rd_ch2(rd_ch2),
        .rd_valid(rd_valid),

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

    adc_model #(
        .CONVERSION_CYCLES(8)
    ) adc (
        .clk(clk),
        .rst(rst),
        .adc_start(adc_start),
        .adc_valid(adc_valid),
        .adc_ch1(adc_ch1),
        .adc_ch2(adc_ch2)
    );

    // Global simulation timeout

    initial begin
        #2_000_000;
        $fatal(1, "FAIL: Simulation timeout");
    end

    task reset_system;

        begin

            @(negedge clk);

            rst = 1;
            arm = 0;
            stop = 0;
            rd_en = 0;

            repeat (5) @(negedge clk);

            rst = 0;

        end

    endtask

    task arm_capture;
        input mode;

        begin

            @(negedge clk);

            triggered_mode = mode;
            arm = 1;

            @(negedge clk);

            arm = 0;

        end

    endtask

    task stop_capture;

        begin

            @(negedge clk);

            stop = 1;

            @(negedge clk);

            stop = 0;

        end

    endtask

    task read_pair;
        input [11:0] expected_ch1;
        input [11:0] expected_ch2;

        begin

            @(negedge clk);

            rd_en = 1;

            @(posedge clk);
            #1;

            if (rd_valid !== 1'b1)
                $fatal(1, "FAIL: Read valid");

            if (rd_ch1 !== expected_ch1)
                $fatal(1, "FAIL: Channel 1 data");

            if (rd_ch2 !== expected_ch2)
                $fatal(1, "FAIL: Channel 2 data");

            @(negedge clk);

            rd_en = 0;

        end

    endtask

    initial begin

        // Test 1: Continuous acquisition

        reset_system();

        arm_capture(0);

        if (!capture_active || waiting_trigger)
            $fatal(1, "FAIL: Continuous mode");

        wait (level == 4);

        stop_capture();

        if (capture_active || level != 4)
            $fatal(1, "FAIL: Stop acquisition");

        for (i = 0; i < 4; i = i + 1) begin

            read_pair(
                12'h100 + i,
                12'h800 + i
            );

        end

        if (!empty)
            $fatal(1, "FAIL: Continuous FIFO drain");

        $display("PASS: Continuous acquisition");
        $display("PASS: Acquisition stop");
        $display("PASS: Continuous sample ordering");

        // Test 2: Triggered acquisition

        reset_system();

        trigger_channel = 0;
        trigger_edge = 0;
        trigger_level = 12'h103;

        arm_capture(1);

        if (!waiting_trigger || !capture_active)
            $fatal(1, "FAIL: Trigger arming");

        wait (trigger_pulse == 1'b1);

        if (level != 0)
            $fatal(1, "FAIL: Pre-trigger storage");

        $display("PASS: Trigger arming");
        $display("PASS: Pre-trigger sample rejection");
        $display("PASS: Threshold detection");

        // Test 3: Full single-shot capture

        wait (capture_done == 1'b1);

        @(negedge clk);

        if (level != DEPTH || !full)
            $fatal(1, "FAIL: Capture length");

        if (capture_active)
            $fatal(1, "FAIL: Capture completion");

        $display("PASS: 1024-sample capture");
        $display("PASS: Automatic capture completion");

        // Test 4: Reject new capture if FIFO is not empty

        arm_capture(0);

        if (!capture_done || capture_active)
            $fatal(1, "FAIL: Rearm protection");

        $display("PASS: Rearm protection");

        // Test 5: Verify every captured sample

        for (i = 0; i < DEPTH; i = i + 1) begin

            read_pair(
                12'h103 + i,
                12'h803 + i
            );

        end

        if (!empty || level != 0)
            $fatal(1, "FAIL: Triggered FIFO drain");

        $display("PASS: Trigger sample alignment");
        $display("PASS: All 1024 sample pairs verified");
        $display("PASS: FIFO drain");

        // Test 6: Rearm and cancel

        trigger_level = 12'hFFF;

        arm_capture(1);

        if (!waiting_trigger)
            $fatal(1, "FAIL: Rearm");

        stop_capture();

        if (capture_active || waiting_trigger)
            $fatal(1, "FAIL: Trigger cancellation");

        $display("PASS: Rearm after completed capture");
        $display("PASS: Trigger cancellation");

        // Final error checks

        if (overrun || overflow || underflow)
            $fatal(1, "FAIL: Unexpected error flag");

        $display("PASS: No acquisition errors");

        $display("ALL INTEGRATION TESTS PASSED");

        $finish;

    end

endmodule