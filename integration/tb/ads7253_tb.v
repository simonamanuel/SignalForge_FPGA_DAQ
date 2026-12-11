`timescale 1ns/1ps
module ads7253_tb;
reg clk=0,rst=1,start=0;always #10 clk=~clk;
wire cs,sck,sdi,busy,valid,overrun,ready;wire[11:0]a,b;reg sa=0,sb=0;reg[15:0]config_seen;integer edge_count=0;reg[11:0]stim_a=0,stim_b=0;
ads7253_serial dut(clk,rst,start,sa,sb,cs,sck,sdi,a,b,valid,busy,overrun,ready);
always @(negedge cs) begin edge_count=0;sa=0;sb=0;end
always @(negedge sck) if(!cs) begin
 edge_count=edge_count+1;
 if(!ready&&edge_count<=16)config_seen={config_seen[14:0],sdi};
 if(edge_count>=16 && edge_count<=27) begin sa<=#20 stim_a[27-edge_count];sb<=#20 stim_b[27-edge_count];end else begin sa=0;sb=0;end
end
always @(negedge cs)config_seen=0;

realtime config_end=-1;
always @(posedge cs)if(!rst&&!ready&&edge_count==32)config_end=$realtime;
always @(posedge ready)begin
 if(config_end<0 || $realtime-config_end<16000000.0)$fatal(1,"reference settling wait shorter than 16ms");
end
always @(posedge clk)if(!rst&&!ready&&valid)$fatal(1,"sample valid before reference-ready");
always @(posedge ready)if(config_seen!==16'h8240)$fatal(1,"ADC configuration mismatch %h",config_seen);
ads7253_timing_checks timing(rst,cs,sck,sdi);
reg previous_valid=0;integer valids=0;
always @(posedge clk)if(!rst)begin
 if(valid&&previous_valid)$fatal(1,"ADC valid wider than one cycle");
 previous_valid<=valid;if(valid)valids=valids+1;
end
integer i;
initial begin
 repeat(4)@(negedge clk);rst=0;wait(ready&&!busy);
 for(i=0;i<128;i=i+1) begin
 stim_a=(i*37)&4095;stim_b=4095-stim_a;
 @(negedge clk);start=1;@(negedge clk);start=0;
 wait(valid);#1;
 if(a!==stim_a||b!==stim_b||edge_count!=32) $fatal(1,"ADC scoreboard mismatch %d %d %d",i,a,b);
 wait(!busy);
 end
 @(negedge clk);start=1;repeat(3)@(negedge clk);start=0;wait(overrun);
 rst=1;@(negedge clk);#1;if(!cs||busy||valid||overrun)$fatal(1,"reset failure");
 if(valids!=128)$fatal(1,"ADC valid count");
 $display("PASS ADC: 128 dual-channel frames, bit alignment, overrun, reset");$finish;
end
initial begin #20000000;$fatal(1,"ADC timeout");end
endmodule
