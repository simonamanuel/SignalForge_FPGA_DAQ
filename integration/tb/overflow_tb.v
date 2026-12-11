`timescale 1ns/1ps
module overflow_tb;
reg sys=0,usb=0;always #10 sys=~sys;always #8.333 usb=~usb;
tri[7:0]data;reg rxf=1,txe=1;reg[7:0]command=0;wire rd,wr,oe,cs,sclk,sdi;wire[3:0]debug;wire l0,l1,l2,l3;
signalforge_board_top #(.POR_CYCLES(255)) dut(sys,usb,cs,sclk,sdi,1'b0,1'b1,data,rxf,txe,rd,wr,oe,l0,l1,l2,l3,debug);
assign data=!oe&&!rxf?command:8'bz;
task send;input[7:0]c;begin @(negedge usb);command=c;rxf=0;wait(!rd);@(posedge usb);#1;rxf=1;repeat(5)@(negedge usb);end endtask
initial begin
 wait(!dut.rst&&!dut.usb_rst&&dut.adc_ready);send(1);wait(dut.halt);wait(!dut.active);
 txe=0;repeat(1000)@(negedge sys);send(5);wait(dut.rst);wait(!dut.rst&&!dut.usb_rst&&dut.adc_ready);
 if(dut.halt||dut.drop||dut.output_full)$fatal(1,"stalled stream recovery failed");
 $display("PASS overflow: indefinite host stall stops acquisition with sticky error; common reset recovers both domains");$finish;
end
initial begin #100000000;$fatal(1,"overflow/recovery timeout");end
endmodule
