// Conservative single-byte FT245 synchronous FIFO transfers.
// Outputs are registered for a complete 60-MHz cycle before acceptance.
module ft232h_fifo(input wire clk,rst,inout wire[7:0]data,
 input wire rxf_n,txe_n,output reg rd_n,wr_n,oe_n,
 input wire[7:0]tx_data,input wire tx_valid,output reg tx_taken,
 output reg[7:0]rx_data,output reg rx_valid,input wire rx_ready);
reg[2:0]state;reg drive;reg[7:0]held;
assign data=drive?held:8'bz;
always @(posedge clk)begin
 if(rst)begin state<=0;drive<=0;rd_n<=1;wr_n<=1;oe_n<=1;tx_taken<=0;rx_valid<=0;held<=0;rx_data<=0;end
 else begin
 tx_taken<=0;rx_valid<=0;
 case(state)
 0:begin
  if(!rxf_n&&rx_ready)begin drive<=0;oe_n<=0;state<=4;end
  else if(tx_valid&&!txe_n)begin held<=tx_data;drive<=1;state<=1;end
 end
 1:begin if(!txe_n)begin wr_n<=0;state<=2;end else begin drive<=0;state<=3;end end
 2:begin if(!txe_n)tx_taken<=1;wr_n<=1;drive<=0;state<=3;end
 3:state<=0;
 4:begin
 // Recheck before committing RD#: RXF# or downstream space may change
 // during the OE# preparation cycle. Once committed, one byte is reserved.
 if(!rxf_n&&rx_ready)begin rd_n<=0;state<=5;end
 else begin oe_n<=1;state<=3;end
 end
 5:begin if(!rxf_n&&rx_ready)begin rx_data<=data;rx_valid<=1;end rd_n<=1;oe_n<=1;state<=3;end
 default:begin state<=0;drive<=0;rd_n<=1;wr_n<=1;oe_n<=1;end
 endcase
 end
end
endmodule
