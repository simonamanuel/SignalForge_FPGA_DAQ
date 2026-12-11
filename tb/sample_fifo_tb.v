`timescale 1ns/1ps

module sample_fifo_tb;

    localparam DEPTH = 1024;

    reg clk = 0;
    reg rst = 1;

    reg wr_en = 0;
    reg [11:0] wr_ch1 = 0;
    reg [11:0] wr_ch2 = 0;

    reg rd_en = 0;

    wire [11:0] rd_ch1;
    wire [11:0] rd_ch2;
    wire rd_valid;

    wire full;
    wire empty;
    wire [10:0] level;

    wire overflow;
    wire underflow;

    integer i;

    always #10 clk = ~clk;

    sample_fifo dut (
        .clk(clk),
        .rst(rst),

        .wr_en(wr_en),
        .wr_ch1(wr_ch1),
        .wr_ch2(wr_ch2),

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

    task tick;
        input write_request;
        input read_request;
        input [11:0] ch1;
        input [11:0] ch2;

        begin
            @(negedge clk);

            wr_en = write_request;
            rd_en = read_request;
            wr_ch1 = ch1;
            wr_ch2 = ch2;

            @(posedge clk);
            #1;
        end
    endtask

    task check_data;
        input [11:0] expected_ch1;
        input [11:0] expected_ch2;

        begin
            if (rd_valid !== 1'b1)
                $fatal(1, "FAIL: Read valid");

            if (rd_ch1 !== expected_ch1)
                $fatal(1, "FAIL: Channel 1 data");

            if (rd_ch2 !== expected_ch2)
                $fatal(1, "FAIL: Channel 2 data");
        end
    endtask

    initial begin

        $dumpfile("sim/sample_fifo.vcd");
        $dumpvars(0, sample_fifo_tb);

        repeat (5) @(negedge clk);
        rst = 0;

        // Test 1: Initial state

        if (!empty || full || level != 0)
            $fatal(1, "FAIL: Initial FIFO state");

        $display("PASS: Initial FIFO state");

        // Test 2: Underflow detection

        tick(0, 1, 0, 0);

        if (!underflow || rd_valid)
            $fatal(1, "FAIL: Underflow detection");

        $display("PASS: Underflow detection");

        // Test 3: Fill entire FIFO

        for (i = 0; i < DEPTH; i = i + 1) begin

            tick(1, 0, i, 12'h800 + i);

            if (level != i + 1)
                $fatal(1, "FAIL: FIFO write level");

        end

        if (!full || empty || level != DEPTH)
            $fatal(1, "FAIL: FIFO capacity");

        $display("PASS: Full 1024-sample capacity");

        // Test 4: Overflow detection

        tick(1, 0, 12'hFFF, 12'hFFF);

        if (!overflow || level != DEPTH)
            $fatal(1, "FAIL: Overflow detection");

        $display("PASS: Overflow detection");

        // Test 5: Simultaneous access when full

        tick(1, 1, 12'hFFF, 12'hFFF);

        check_data(12'h000, 12'h800);

        if (level != DEPTH - 1)
            $fatal(1, "FAIL: Full boundary operation");

        $display("PASS: Full boundary operation");

        // Test 6: Simultaneous read and write

        for (i = 1; i < DEPTH; i = i + 1) begin

            tick(
                1,
                1,
                DEPTH + i - 1,
                12'h800 + DEPTH + i - 1
            );

            check_data(i, 12'h800 + i);

            if (level != DEPTH - 1)
                $fatal(1, "FAIL: Simultaneous operation");

        end

        $display("PASS: Simultaneous read and write");
        $display("PASS: Write pointer wraparound");

        // Test 7: Drain FIFO and verify ordering

        for (i = DEPTH; i < 2*DEPTH - 1;
             i = i + 1) begin

            tick(0, 1, 0, 0);

            check_data(i, 12'h800 + i);

        end

        if (!empty || full || level != 0)
            $fatal(1, "FAIL: FIFO drain");

        $display("PASS: FIFO data ordering");
        $display("PASS: Read pointer wraparound");
        $display("PASS: Empty detection");

        // Test 8: Simultaneous access when empty

        tick(1, 1, 12'h123, 12'hABC);

        if (rd_valid || level != 1)
            $fatal(1, "FAIL: Empty boundary operation");

        tick(0, 1, 0, 0);

        check_data(12'h123, 12'hABC);

        $display("PASS: Empty boundary operation");

        // Test 9: Sticky error flags

        tick(0, 0, 0, 0);

        if (!overflow || !underflow)
            $fatal(1, "FAIL: Sticky error flags");

        if (rd_valid)
            $fatal(1, "FAIL: Read valid deassertion");

        $display("PASS: Sticky error flags");
        $display("PASS: Read valid timing");

        // Test 10: Reset behaviour

        tick(1, 0, 12'h456, 12'h789);

        @(negedge clk);

        rst = 1;
        wr_en = 0;
        rd_en = 0;

        @(posedge clk);
        #1;

        if (!empty || full || level != 0)
            $fatal(1, "FAIL: FIFO reset");

        if (overflow || underflow || rd_valid)
            $fatal(1, "FAIL: Status reset");

        $display("PASS: Reset behaviour");
        $display("ALL TESTS PASSED");

        $finish;

    end

endmodule