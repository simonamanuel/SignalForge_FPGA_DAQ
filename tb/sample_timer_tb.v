
`timescale 1ns/1ps

module sample_timer_tb;

    reg clk = 0;
    reg rst = 1;
    wire sample_en;

    integer cycle_count = 0;
    integer pulse_count = 0;
    integer last_pulse = 0;

    reg prev_sample_en = 0;

    sample_timer #(
        .CLK_FREQ(50_000_000),
        .SAMPLE_RATE(1_000_000)
    ) dut (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en)
    );

    // 50 MHz system clock
    always #10 clk = ~clk;

    initial begin
        $dumpfile("sim/sample_timer.vcd");
        $dumpvars(0, sample_timer_tb);

        repeat (5) @(negedge clk);
        rst = 0;

        repeat (500) @(negedge clk);

        if (pulse_count != 10)
            $fatal(1, "FAIL: Incorrect pulse count");

        // Verify reset during operation
        rst = 1;
        @(posedge clk);
        #1;

        if (sample_en !== 1'b0)
            $fatal(1, "FAIL: Reset failed");

        if (dut.counter !== 0)
            $fatal(1, "FAIL: Counter reset failed");

        $display("PASS: Sampling frequency");
        $display("PASS: Pulse duration");
        $display("PASS: Pulse count");
        $display("PASS: Reset behaviour");
        $display("ALL TESTS PASSED");

        $finish;
    end

    always @(posedge clk) begin
        #1;

        if (!rst) begin
            cycle_count = cycle_count + 1;

            if (sample_en) begin

                if (cycle_count - last_pulse != 50)
                    $fatal(1, "FAIL: Incorrect sampling interval");

                if (prev_sample_en)
                    $fatal(1, "FAIL: Pulse exceeds one clock cycle");

                pulse_count = pulse_count + 1;
                last_pulse = cycle_count;

                $display(
                    "Sample %0d generated at cycle %0d",
                    pulse_count, cycle_count
                );
            end

            prev_sample_en = sample_en;
        end
        else begin
            prev_sample_en = 0;
        end
    end

endmodule
