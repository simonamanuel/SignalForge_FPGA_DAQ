`timescale 1ns/1ps

module trigger_ctrl_tb;

    reg clk = 0;
    reg rst = 1;

    reg sample_valid = 0;
    reg [11:0] sample_ch1 = 0;
    reg [11:0] sample_ch2 = 0;

    reg trigger_enable = 1;
    reg trigger_channel = 0;
    reg trigger_edge = 0;
    reg [11:0] trigger_level = 12'd2048;

    wire trigger_pulse;

    always #10 clk = ~clk;

    trigger_ctrl dut (
        .clk(clk),
        .rst(rst),
        .sample_valid(sample_valid),
        .sample_ch1(sample_ch1),
        .sample_ch2(sample_ch2),

        .trigger_enable(trigger_enable),
        .trigger_channel(trigger_channel),
        .trigger_edge(trigger_edge),
        .trigger_level(trigger_level),

        .trigger_pulse(trigger_pulse)
    );

    task check_sample;
        input valid;
        input [11:0] ch1;
        input [11:0] ch2;
        input expected_trigger;

        begin
            @(negedge clk);

            sample_valid = valid;
            sample_ch1 = ch1;
            sample_ch2 = ch2;

            @(posedge clk);
            #1;

            if (trigger_pulse !== expected_trigger)
                $fatal(
                    1,
                    "FAIL: CH1=%d CH2=%d Expected=%b Actual=%b",
                    ch1,
                    ch2,
                    expected_trigger,
                    trigger_pulse
                );
        end
    endtask

    initial begin

        $dumpfile("sim/trigger_ctrl.vcd");
        $dumpvars(0, trigger_ctrl_tb);

        repeat (5) @(negedge clk);
        rst = 0;

        // Test 1: Rising-edge detection

        check_sample(1, 1000, 0, 0);
        check_sample(1, 1500, 0, 0);
        check_sample(1, 2048, 0, 1);
        check_sample(1, 2500, 0, 0);
        check_sample(1, 3000, 0, 0);

        $display("PASS: Rising-edge detection");

        // Test 2: Repeated threshold crossing

        check_sample(1, 1000, 0, 0);
        check_sample(1, 3000, 0, 1);

        $display("PASS: Repeated threshold crossing");

        // Test 3: Trigger pulse duration

        check_sample(0, 3000, 0, 0);

        $display("PASS: Trigger pulse duration");

        // Test 4: Falling-edge detection

        trigger_edge = 1;

        check_sample(1, 3500, 0, 0);
        check_sample(1, 2500, 0, 0);
        check_sample(1, 2048, 0, 1);
        check_sample(1, 1000, 0, 0);

        $display("PASS: Falling-edge detection");

        // Test 5: Invalid samples

        trigger_edge = 0;

        check_sample(1, 1000, 0, 0);
        check_sample(0, 3000, 0, 0);
        check_sample(1, 3000, 0, 1);

        $display("PASS: Invalid sample rejection");

        // Test 6: Disabled trigger

        trigger_enable = 0;

        check_sample(1, 1000, 0, 0);
        check_sample(1, 3000, 0, 0);

        $display("PASS: Disabled trigger");

        // Test 7: Re-enable trigger

        trigger_enable = 1;

        check_sample(1, 3000, 0, 0);
        check_sample(1, 1000, 0, 0);
        check_sample(1, 3000, 0, 1);

        $display("PASS: Trigger re-enable");

        // Test 8: Channel 2 selection

        trigger_channel = 1;

        check_sample(1, 1000, 1000, 0);
        check_sample(1, 3000, 1500, 0);
        check_sample(1, 3000, 2500, 1);

        $display("PASS: Channel 2 selection");

        // Test 9: Channel switching

        trigger_channel = 0;

        check_sample(1, 1000, 3000, 0);
        check_sample(1, 3000, 3000, 1);

        $display("PASS: Channel switching");

        // Test 10: Configurable threshold

        trigger_level = 12'd3500;

        check_sample(1, 3000, 0, 0);
        check_sample(1, 3400, 0, 0);
        check_sample(1, 3500, 0, 1);

        $display("PASS: Configurable threshold");

        // Test 11: Reset behaviour

        @(negedge clk);

        rst = 1;
        sample_valid = 0;

        @(posedge clk);
        #1;

        if (trigger_pulse !== 1'b0)
            $fatal(1, "FAIL: Trigger reset");

        if (dut.previous_valid !== 1'b0)
            $fatal(1, "FAIL: Sample history reset");

        $display("PASS: Reset behaviour");
        $display("ALL TESTS PASSED");

        $finish;

    end

endmodule