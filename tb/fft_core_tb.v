`timescale 1ns/1ps

module fft_core_tb;

    reg clk = 0;
    reg rst = 1;

    reg signed [11:0] sample_in = 0;
    reg sample_valid = 0;

    wire sample_ready;

    wire signed [17:0] fft_real;
    wire signed [17:0] fft_imag;

    wire [9:0] fft_bin;

    wire fft_valid;
    wire fft_last;
    wire busy;

    reg fft_ready = 0;

    reg [11:0] input_data [0:4095];
    reg [35:0] expected_data [0:4095];

    reg [35:0] expected_word;

    integer frame;
    integer i;
    integer received;
    integer cycles;

    always #10 clk = ~clk;

    fft_core dut (
        .clk(clk),
        .rst(rst),

        .sample_in(sample_in),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),

        .fft_real(fft_real),
        .fft_imag(fft_imag),
        .fft_bin(fft_bin),

        .fft_valid(fft_valid),
        .fft_ready(fft_ready),
        .fft_last(fft_last),

        .busy(busy)
    );

    initial begin

        #5_000_000;

        $fatal(1, "FAIL: Simulation timeout");

    end

    initial begin

        $readmemh(
            "sim/fft_input.mem",
            input_data
        );

        $readmemh(
            "sim/fft_expected.mem",
            expected_data
        );

        repeat (5) @(negedge clk);

        rst = 0;

        // Verify four complete FFT frames

        for (frame = 0; frame < 4; frame = frame + 1) begin

            // Load 1024 samples

            for (i = 0; i < 1024; i = i + 1) begin

                @(negedge clk);

                while (!sample_ready)
                    @(negedge clk);

                // Insert occasional input gaps

                if (i % 17 == 0) begin

                    sample_valid = 0;

                    @(negedge clk);

                end

                sample_in =
                    input_data[frame * 1024 + i];

                sample_valid = 1;

                @(posedge clk);
                #1;

            end

            @(negedge clk);

            sample_valid = 0;

            // Verify every complex frequency bin

            received = 0;
            cycles = 0;

            while (received < 1024) begin

                // Exercise output flow control

                fft_ready = (cycles % 7 != 0);

                @(posedge clk);

                if (fft_valid && fft_ready) begin

                    expected_word =
                        expected_data[
                            frame * 1024 + received
                        ];

                    if (fft_bin !== received[9:0])
                        $fatal(
                            1,
                            "FAIL: FFT bin ordering"
                        );

                    if (fft_real !== expected_word[35:18])
                        $fatal(
                            1,
                            "FAIL: Real output frame=%0d bin=%0d",
                            frame,
                            received
                        );

                    if (fft_imag !== expected_word[17:0])
                        $fatal(
                            1,
                            "FAIL: Imaginary output frame=%0d bin=%0d",
                            frame,
                            received
                        );

                    if (fft_last !== (received == 1023))
                        $fatal(
                            1,
                            "FAIL: FFT last flag"
                        );

                    received = received + 1;

                end

                cycles = cycles + 1;

                @(negedge clk);

            end

            fft_ready = 0;

            if (!sample_ready || busy)
                $fatal(1, "FAIL: FFT frame completion");

            case (frame)

                0: $display(
                    "PASS: Impulse response"
                );

                1: $display(
                    "PASS: DC frequency response"
                );

                2: $display(
                    "PASS: 62.5 kHz sinusoidal response"
                );

                3: $display(
                    "PASS: Nyquist frequency response"
                );

            endcase

        end

        $display("PASS: All 4096 complex FFT bins");
        $display("PASS: Output bin ordering");
        $display("PASS: Consecutive frame processing");
        $display("PASS: Input and output flow control");
        $display("ALL FFT TESTS PASSED");

        $finish;

    end

endmodule