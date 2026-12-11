`timescale 1ns/1ps

module acquisition_ctrl_tb;

    reg clk = 0;
    reg rst = 1;
    reg sample_en = 0;

    wire adc_start;
    wire adc_valid;

    wire [11:0] adc_ch1;
    wire [11:0] adc_ch2;

    wire [11:0] sample_ch1;
    wire [11:0] sample_ch2;

    wire sample_valid;
    wire busy;
    wire overrun;

    always #10 clk = ~clk;

    acquisition_ctrl dut (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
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

    task tick;
        input request;
        begin
            @(negedge clk);
            sample_en = request;
            @(posedge clk);
            #1;
        end
    endtask

    task expect_sample;
        input [11:0] expected_ch1;
        input [11:0] expected_ch2;
        integer timeout;

        begin
            timeout = 0;

            while (sample_valid !== 1'b1 && timeout < 30) begin
                tick(0);
                timeout = timeout + 1;
            end

            if (sample_valid !== 1'b1)
                $fatal(1, "FAIL: Acquisition timeout");

            if (sample_ch1 !== expected_ch1)
                $fatal(1, "FAIL: Channel 1 data");

            if (sample_ch2 !== expected_ch2)
                $fatal(1, "FAIL: Channel 2 data");

            $display("PASS: CH1=%h CH2=%h",
                     sample_ch1, sample_ch2);
        end
    endtask

    initial begin

        $dumpfile("sim/acquisition_ctrl.vcd");
        $dumpvars(0, acquisition_ctrl_tb);

        repeat (5) @(negedge clk);
        rst = 0;

        // Test 1: Normal acquisition

        tick(1);

        if (!adc_start || !busy)
            $fatal(1, "FAIL: Conversion initiation");

        $display("PASS: Conversion initiation");

        tick(0);

        if (adc_start)
            $fatal(1, "FAIL: ADC start pulse");

        expect_sample(12'h100, 12'h800);

        if (busy)
            $fatal(1, "FAIL: Busy flag");

        tick(0);

        if (sample_valid)
            $fatal(1, "FAIL: Sample valid pulse");

        $display("PASS: Control signal timing");

        // Test 2: Acquisition overrun

        tick(1);
        tick(1);

        if (!overrun || adc_start !== 1'b0)
            $fatal(1, "FAIL: Overrun detection");

        $display("PASS: Overrun detection");

        expect_sample(12'h101, 12'h801);

        tick(0);

        if (!overrun)
            $fatal(1, "FAIL: Sticky overrun flag");

        $display("PASS: Sticky overrun flag");

        // Test 3: Continued acquisition

        tick(1);

        expect_sample(12'h102, 12'h802);

        $display("PASS: Continued acquisition");

        // Test 4: Reset during conversion

        tick(1);

        @(negedge clk);
        rst = 1;
        sample_en = 0;

        @(posedge clk);
        #1;

        if ({busy, overrun, adc_start, sample_valid} !== 4'b0000)
            $fatal(1, "FAIL: Reset");

        if (sample_ch1 !== 0 || sample_ch2 !== 0)
            $fatal(1, "FAIL: Sample register reset");

        $display("PASS: Reset behaviour");
        $display("ALL TESTS PASSED");

        $finish;

    end

endmodule