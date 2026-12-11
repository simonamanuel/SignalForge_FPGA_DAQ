`timescale 1ns/1ps

module sample_fifo #(
    parameter DATA_WIDTH = 12,
    parameter ADDR_WIDTH = 10
)(
    input  wire                  clk,
    input  wire                  rst,

    // Write interface
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wr_ch1,
    input  wire [DATA_WIDTH-1:0] wr_ch2,

    // Read interface
    input  wire                  rd_en,
    output reg  [DATA_WIDTH-1:0] rd_ch1,
    output reg  [DATA_WIDTH-1:0] rd_ch2,
    output reg                   rd_valid,

    // FIFO status
    output wire                  full,
    output wire                  empty,
    output reg  [ADDR_WIDTH:0]   level,
    output reg                   overflow,
    output reg                   underflow
);

    localparam DEPTH = 2**ADDR_WIDTH;

    reg [(2*DATA_WIDTH)-1:0] memory [0:DEPTH-1];

    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;

    wire write_valid;
    wire read_valid;

    assign full  = (level == DEPTH);
    assign empty = (level == 0);

    assign write_valid = wr_en && !full;
    assign read_valid  = rd_en && !empty;

    // Memory write operation
    always @(posedge clk) begin
        if (!rst && write_valid) begin
            memory[wr_ptr] <= {wr_ch1, wr_ch2};
        end
    end

    // Memory read operation
    always @(posedge clk) begin
        if (!rst && read_valid) begin
            {rd_ch1, rd_ch2} <= memory[rd_ptr];
        end
    end

    // FIFO control logic
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr    <= 0;
            rd_ptr    <= 0;
            level     <= 0;
            rd_valid  <= 1'b0;
            overflow  <= 1'b0;
            underflow <= 1'b0;
        end
        else begin
            rd_valid <= 1'b0;

            if (write_valid) begin
                wr_ptr <= wr_ptr + 1'b1;
            end

            if (read_valid) begin
                rd_ptr   <= rd_ptr + 1'b1;
                rd_valid <= 1'b1;
            end

            case ({write_valid, read_valid})

                2'b10: level <= level + 1'b1;

                2'b01: level <= level - 1'b1;

                default: level <= level;

            endcase

            if (wr_en && full)
                overflow <= 1'b1;

            if (rd_en && empty)
                underflow <= 1'b1;
        end
    end

endmodule