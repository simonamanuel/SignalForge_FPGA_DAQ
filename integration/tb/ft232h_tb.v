`timescale 1ns/1ps
module ft232h_tb;
reg clk=0,rst=1;always #8.333 clk=~clk;
tri[7:0]data;reg rxf=1,txe=1,valid=0;reg[7:0]tx=0;wire rd,wr,oe,taken,rv;wire[7:0]rx;
reg[7:0]hostbyte=8'hc3;reg ready=1;
assign #9 data=!oe&&!rxf?hostbyte:8'bz;
ft232h_fifo dut(clk,rst,data,rxf,txe,rd,wr,oe,tx,valid,taken,rx,rv,ready);
integer sent=0,received=0,readcount=0;
realtime data_changed=-1000,rd_changed=-1000,wr_changed=-1000,oe_changed=-1000;
realtime last_accept=-1000;reg accepted_write=0;
always @(data)begin
 // FTDI specifies 0ns hold: data may change after this accepting edge.
 // Pad-level minimum delays and clock skew still require external STA.
 data_changed=$realtime;
end
always @(rd)rd_changed=$realtime;
always @(wr)wr_changed=$realtime;
always @(oe)oe_changed=$realtime;
always @(posedge clk)if(!rst)begin
 if(!wr&&!txe)begin
  if($realtime-data_changed<7.5 || $realtime-wr_changed<7.5)$fatal(1,"FTDI TX setup <7.5ns");
  last_accept=$realtime;accepted_write=1;
 end else accepted_write=0;
 if(!rd&&!rxf)begin
  if($realtime-rd_changed<7.5 || $realtime-oe_changed<7.5 || oe)$fatal(1,"FTDI RX control setup");
  if(data!==hostbyte)$fatal(1,"FTDI read DATA not valid at accepting edge");
 end
end
always @(posedge clk)begin if(!rst)txe<=#9 ($random%5==0);end
always @(posedge clk)if(!rst)begin
 if(!oe&&dut.drive)$fatal(1,"bus contention");
 if(!wr&&!txe)begin if(data!==received[7:0])$fatal(1,"TX integrity");received=received+1;end
 if(taken)begin sent=sent+1;tx<=sent;end
 if(rv)begin if(rx!==hostbyte)$fatal(1,"RX integrity");readcount=readcount+1;end
end
initial begin
 repeat(4)@(negedge clk);rst=0;valid=1;
 wait(sent==128);@(negedge clk);valid=0;wait(received==sent);
 ready=0;rxf=0;repeat(10)@(negedge clk);if(readcount!=0||!rd)$fatal(1,"RX backpressure failure");ready=1;repeat(10)@(negedge clk);rxf=1;repeat(8)@(negedge clk);
 if(readcount==0)$fatal(1,"no RX traffic");
 wait(dut.state==0);@(negedge clk);rxf=0;ready=1;
 wait(!oe);@(negedge clk);rxf=1;
 @(negedge clk);if(!rd)$fatal(1,"RD committed after RXF withdrawal");
 // Asynchronous external reset is sampled by this clocked PHY; board reset
 // asserts independently in both domains before traffic may resume.
 rst=1;@(negedge clk);#1;if(!rd||!wr||!oe||dut.drive)$fatal(1,"unsafe reset");
 $display("PASS FT232H: 128 TX bytes under stalls, RX commands, no contention, reset");$finish;
end
initial begin #100000;$fatal(1,"FTDI timeout");end
endmodule
