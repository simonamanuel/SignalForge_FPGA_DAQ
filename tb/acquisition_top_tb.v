`timescale 1ns/1ps

module acquisition_top_tb;

    reg clk = 0;
    reg rst = 1;

    wire adc_start;
    wire adc_valid;

    wire [11:0] adc_ch1;
    wire [11:0] adc_ch2;

    wire [11:0] sample_ch1;
    wire [11:0] sample_ch2;

    wire sample_valid;
    wire busy;
    wire overrun;

    integer cycle_count = 0;
    integer sample_count = 0;
    integer last_sample_cycle = 0;

    always #10 clk = ~clk;

    acquisition_top dut (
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

    always @(posedge clk) begin
        #1;

        if (!rst) begin

            cycle_count = cycle_count + 1;

            if (overrun !== 1'b0)
                $fatal(1, "FAIL: Unexpected overrun");

            if (sample_valid) begin

                if (sample_count > 0) begin
                    if (cycle_count - last_sample_cycle != 50)
                        $fatal(1, "FAIL: Sampling interval");
                end

                if (sample_ch1 !== (12'h100 + sample_count))
                    $fatal(1, "FAIL: Channel 1 data");

                if (sample_ch2 !== (12'h800 + sample_count))
                    $fatal(1, "FAIL: Channel 2 data");

                sample_count = sample_count + 1;
                last_sample_cycle = cycle_count;

                $display(
                    "Sample %0d: CH1=%h CH2=%h Cycle=%0d",
                    sample_count,
                    sample_ch1,
                    sample_ch2,
                    cycle_count
                );

            end
        end
    end

    initial begin

        $dumpfile("sim/acquisition_top.vcd");
        $dumpvars(0, acquisition_top_tb);

        repeat (5) @(negedge clk);
        rst = 0;

        repeat (520) @(negedge clk);

        if (sample_count != 10)
            $fatal(1, "FAIL: Incorrect sample count");

        $display("PASS: Integrated sampling timer");
        $display("PASS: Dual-channel acquisition");
        $display("PASS: 1 MHz sampling frequency");
        $display("PASS: Sample count");
        $display("PASS: No acquisition overruns");
        $display("ALL TESTS PASSED");

        $finish;

    end

endmodule