`timescale 1ns/1ps
module async_fifo_tb;
reg wc=0,rc=0,rst=1;always #10 wc=~wc;always #8.333 rc=~rc;
reg we=0,re=0;reg[15:0]wd=0;wire[15:0]rd;wire full,empty,af;
async_fifo #(.WIDTH(16),.AW(3))dut(wc,rst,we,wd,full,rc,rst,re,rd,empty,af);
integer sent=0,received=0;reg run=0,allow_reads=0;
always @(negedge wc)begin we=run&&!full&&($random%4!=0);wd=sent;end
always @(posedge wc)if(!rst&&we&&!full)sent=sent+1;
always @(negedge rc)re=run&&allow_reads&&!empty&&($random%3!=0);
always @(posedge rc)if(!rst&&re&&!empty)begin if(rd!==received[15:0])$fatal(1,"CDC ordering/data mismatch %d %d",rd,received);received=received+1;end
reg[3:0]prev_wg=0,prev_rg=0;reg check_w=0,check_r=0;
function onehot0;input[3:0]v;begin onehot0=(v==0)||((v&(v-1))==0);end endfunction
always @(negedge wc)begin
 if(rst)check_w=0;else begin
  if(check_w&&!onehot0(dut.wg^prev_wg))$fatal(1,"write Gray pointer changes >1 bit");
  prev_wg=dut.wg;check_w=1;
 end
end
always @(negedge rc)begin
 if(rst)check_r=0;else begin
  if(check_r&&!onehot0(dut.rg^prev_rg))$fatal(1,"read Gray pointer changes >1 bit");
  prev_rg=dut.rg;check_r=1;
 end
end
initial begin #500000;$fatal(1,"CDC timeout");end
initial begin
 #101;rst=0;run=1;wait(full);allow_reads=1;#40000;run=0;#100;rst=1;#50;sent=0;received=0;#50;rst=0;run=1;#40000;
 if(received<100)$fatal(1,"insufficient CDC traffic");
 $display("PASS CDC independent 50/60 MHz clocks, random stalls, pointer wraps, reset");$finish;
end
endmodule
