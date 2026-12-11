// Dual-clock FIFO: binary memory addressing, Gray pointer CDC, two-stage synchronizers.
// Both domains must receive reset together; deassert reset synchronously in each domain.
module async_fifo #(parameter WIDTH=8, AW=4)(
 input wire wclk,wrst,we,input wire[WIDTH-1:0]wdata,output wire full,
 input wire rclk,rrst,re,output wire[WIDTH-1:0]rdata,output wire empty,output wire almost_full);
 reg[WIDTH-1:0]mem[0:(1<<AW)-1];
 reg[AW:0]wb=0,rb=0,wg=0,rg=0;
 (* async_reg="true", keep=1 *) reg[AW:0]rg1=0,rg2=0,wg1=0,wg2=0;
 wire[AW:0]wn=wb+(we&&!full),rn=rb+(re&&!empty);
 wire[AW:0]wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 function[AW:0]binary;
 input[AW:0]g;integer i;begin binary[AW]=g[AW];for(i=AW-1;i>=0;i=i-1)binary[i]=binary[i+1]^g[i];end
 endfunction
 wire[AW:0]used=wb-binary(rg2);
 assign almost_full=used>=((1<<AW)-4);
 assign full=(wg=={~rg2[AW:AW-1],rg2[AW-2:0]});
 assign empty=(rg==wg2);
 assign rdata=mem[rb[AW-1:0]];
 always @(posedge wclk or posedge wrst)
 if(wrst)begin wb<=0;wg<=0;rg1<=0;rg2<=0;end
 else begin rg1<=rg;rg2<=rg1;if(we&&!full)begin mem[wb[AW-1:0]]<=wdata;wb<=wn;wg<=wgn;end end
 always @(posedge rclk or posedge rrst)
 if(rrst)begin rb<=0;rg<=0;wg1<=0;wg2<=0;end
 else begin wg1<=wg;wg2<=wg1;if(re&&!empty)begin rb<=rn;rg<=rgn;end end
endmodule
