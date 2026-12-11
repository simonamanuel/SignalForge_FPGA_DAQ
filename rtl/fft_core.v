`timescale 1ns/1ps

module fft_core (
    input wire clk,
    input wire rst,

    // Input sample interface
    input wire signed [11:0] sample_in,
    input wire sample_valid,
    output wire sample_ready,

    // Frequency-domain output
    output wire signed [17:0] fft_real,
    output wire signed [17:0] fft_imag,
    output wire [9:0] fft_bin,

    output wire fft_valid,
    input wire fft_ready,
    output wire fft_last,

    output wire busy
);

    localparam LOAD      = 3'd0;
    localparam READ_A    = 3'd1;
    localparam READ_B    = 3'd2;
    localparam CALCULATE = 3'd3;
    localparam WRITE_A   = 3'd4;
    localparam WRITE_B   = 3'd5;
    localparam OUT_READ  = 3'd6;
    localparam OUT_SEND  = 3'd7;

    reg [2:0] state;

    // Complex sample memory

    reg [35:0] memory [0:1023];
    reg [35:0] mem_q;

    // Twiddle-factor ROM

    reg [35:0] twiddle_rom [0:511];
    reg [35:0] twiddle_q;

    initial begin
        $readmemh(
            "rtl/fft_twiddle.mem",
            twiddle_rom
        );
    end

    // FFT addressing registers

    reg [9:0] load_index;
    reg [9:0] output_index;

    reg [3:0] stage;
    reg [9:0] half;
    reg [9:0] group_base;
    reg [9:0] j;

    wire [9:0] address_a;
    wire [9:0] address_b;

    wire [9:0] twiddle_index;
    wire [10:0] next_group;

    assign address_a = group_base + j;
    assign address_b = address_a + half;

    assign twiddle_index = j << (4'd9 - stage);

    assign next_group =
        {1'b0, group_base} +
        ({1'b0, half} << 1);

    // Butterfly operand registers

    reg signed [17:0] ar;
    reg signed [17:0] ai;

    wire signed [17:0] br;
    wire signed [17:0] bi;

    wire signed [17:0] wr;
    wire signed [17:0] wi;

    assign br = mem_q[35:18];
    assign bi = mem_q[17:0];

    assign wr = twiddle_q[35:18];
    assign wi = twiddle_q[17:0];

    // Complex multiplication

    wire signed [35:0] product_rr;
    wire signed [35:0] product_ii;
    wire signed [35:0] product_ri;
    wire signed [35:0] product_ir;

    assign product_rr = br * wr;
    assign product_ii = bi * wi;

    assign product_ri = br * wi;
    assign product_ir = bi * wr;

    wire signed [36:0] complex_real;
    wire signed [36:0] complex_imag;

    assign complex_real =
        $signed({product_rr[35], product_rr}) -
        $signed({product_ii[35], product_ii});

    assign complex_imag =
        $signed({product_ri[35], product_ri}) +
        $signed({product_ir[35], product_ir});

    // Remove twiddle fractional bits

    wire signed [18:0] tr;
    wire signed [18:0] ti;

    assign tr = complex_real >>> 16;
    assign ti = complex_imag >>> 16;

    // Radix-2 butterfly arithmetic

    wire signed [19:0] sum_real;
    wire signed [19:0] sum_imag;

    wire signed [19:0] diff_real;
    wire signed [19:0] diff_imag;

    assign sum_real = ar + tr;
    assign sum_imag = ai + ti;

    assign diff_real = ar - tr;
    assign diff_imag = ai - ti;

    reg signed [17:0] result_ar;
    reg signed [17:0] result_ai;

    reg signed [17:0] result_br;
    reg signed [17:0] result_bi;

    // Memory interface

    reg mem_write;
    reg mem_read;

    reg [9:0] mem_write_addr;
    reg [9:0] mem_read_addr;

    reg [35:0] mem_write_data;

    // Bit-reversed input addressing

    function [9:0] reverse_bits;
        input [9:0] value;
        integer i;

        begin
            for (i = 0; i < 10; i = i + 1)
                reverse_bits[i] = value[9-i];
        end

    endfunction

    assign sample_ready = (state == LOAD);

    assign fft_valid = (state == OUT_SEND);

    assign fft_real = mem_q[35:18];
    assign fft_imag = mem_q[17:0];

    assign fft_bin = output_index;

    assign fft_last =
        fft_valid && (output_index == 1023);

    assign busy =
        (state != LOAD) || (load_index != 0);

    // Memory control

    always @(*) begin

        mem_write = 0;
        mem_read = 0;

        mem_write_addr = 0;
        mem_read_addr = 0;

        mem_write_data = 0;

        case (state)

            LOAD: begin

                if (sample_valid) begin

                    mem_write = 1;

                    mem_write_addr =
                        reverse_bits(load_index);

                    mem_write_data = {
                        sample_in[11],
                        sample_in,
                        5'b00000,
                        18'd0
                    };

                end

            end

            READ_A: begin

                mem_read = 1;
                mem_read_addr = address_a;

            end

            READ_B: begin

                mem_read = 1;
                mem_read_addr = address_b;

            end

            WRITE_A: begin

                mem_write = 1;
                mem_write_addr = address_a;

                mem_write_data = {
                    result_ar,
                    result_ai
                };

            end

            WRITE_B: begin

                mem_write = 1;
                mem_write_addr = address_b;

                mem_write_data = {
                    result_br,
                    result_bi
                };

            end

            OUT_READ: begin

                mem_read = 1;
                mem_read_addr = output_index;

            end

            default: begin
                mem_write = 0;
                mem_read = 0;
            end

        endcase

    end

    // Synchronous memory operations

    always @(posedge clk) begin

        if (!rst && mem_write)
            memory[mem_write_addr] <= mem_write_data;

        if (!rst && mem_read)
            mem_q <= memory[mem_read_addr];

        if (!rst && state == READ_A)
            twiddle_q <= twiddle_rom[twiddle_index[8:0]];

    end

    // FFT state machine

    always @(posedge clk) begin

        if (rst) begin

            state <= LOAD;

            load_index <= 0;
            output_index <= 0;

            stage <= 0;
            half <= 1;

            group_base <= 0;
            j <= 0;

            ar <= 0;
            ai <= 0;

            result_ar <= 0;
            result_ai <= 0;

            result_br <= 0;
            result_bi <= 0;

        end
        else begin

            case (state)

                LOAD: begin

                    if (sample_valid) begin

                        if (load_index == 1023) begin

                            load_index <= 0;

                            stage <= 0;
                            half <= 1;

                            group_base <= 0;
                            j <= 0;

                            state <= READ_A;

                        end
                        else begin

                            load_index <= load_index + 1'b1;

                        end

                    end

                end

                READ_A: begin

                    state <= READ_B;

                end

                READ_B: begin

                    ar <= mem_q[35:18];
                    ai <= mem_q[17:0];

                    state <= CALCULATE;

                end

                CALCULATE: begin

                    // Divide each stage by two
                    // to limit arithmetic growth

                    result_ar <= sum_real >>> 1;
                    result_ai <= sum_imag >>> 1;

                    result_br <= diff_real >>> 1;
                    result_bi <= diff_imag >>> 1;

                    state <= WRITE_A;

                end

                WRITE_A: begin

                    state <= WRITE_B;

                end

                WRITE_B: begin

                    if (j == half - 1'b1) begin

                        j <= 0;

                        if (next_group == 1024) begin

                            group_base <= 0;

                            if (stage == 9) begin

                                output_index <= 0;
                                state <= OUT_READ;

                            end
                            else begin

                                stage <= stage + 1'b1;
                                half <= half << 1;

                                state <= READ_A;

                            end

                        end
                        else begin

                            group_base <= next_group[9:0];
                            state <= READ_A;

                        end

                    end
                    else begin

                        j <= j + 1'b1;
                        state <= READ_A;

                    end

                end

                OUT_READ: begin

                    state <= OUT_SEND;

                end

                OUT_SEND: begin

                    if (fft_ready) begin

                        if (output_index == 1023) begin

                            output_index <= 0;
                            state <= LOAD;

                        end
                        else begin

                            output_index <= output_index + 1'b1;
                            state <= OUT_READ;

                        end

                    end

                end

                default: begin

                    state <= LOAD;
                    load_index <= 0;

                end

            endcase

        end

    end

endmodule