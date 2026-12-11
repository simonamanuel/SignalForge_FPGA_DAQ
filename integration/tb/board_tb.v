`timescale 1ns/1ps
module board_tb;
reg sys=0,usb=0;always #10 sys=~sys;always #8.333 usb=~usb;
tri[7:0]data;reg rxf=1,txe=1;reg[7:0]command=0;wire rd,wr,oe,cs,sclk,sdi;
reg sa=0,sb=0;wire[3:0]debug;wire l0,l1,l2,l3;
signalforge_board_top #(.POR_CYCLES(255)) dut(sys,usb,cs,sclk,sdi,sa,sb,data,rxf,txe,rd,wr,oe,l0,l1,l2,l3,debug);
assign #9 data=!oe&&!rxf?command:8'bz;
ads7253_timing_checks timing(dut.rst,cs,sclk,sdi);
integer adc_edges=0,n=0;reg[11:0]a,b;
always @(negedge cs)begin adc_edges=0;a=(n*37)&4095;b=4095-a;n=n+1;sa=0;sb=0;end
always @(negedge sclk)if(!cs)begin
 adc_edges=adc_edges+1;
 if(adc_edges>=16&&adc_edges<=27)begin sa<=#20 a[27-adc_edges];sb<=#20 b[27-adc_edges];end else begin sa=0;sb=0;end
end
initial begin
 $dumpfile("integration/reports/board_interfaces.vcd");
 $dumpvars(0,sys,usb,cs,sclk,sdi,sa,sb,data,rxf,txe,rd,wr,oe,debug);
 #30000;$dumpoff;
end
integer out,bytes=0,input_file,alt=0;reg recording=0,capture_inputs=0;
initial if($value$plusargs("ALT=%d",alt))begin end
always @(posedge sys)if(capture_inputs&&dut.core.processing_sample_valid)
 $fwrite(input_file,"%d %d\n",dut.core.fifo_ch1,dut.core.fifo_ch2);
always @(negedge sys)if(!dut.rst)begin
 if(l1!==dut.active || l2!==dut.trigger)$fatal(1,"LED polarity differs from anode-drive schematic");
end
always @(posedge usb)if(!dut.usb_rst)txe<=#9 ($random%8==0);
always @(posedge usb)if(!dut.usb_rst)begin
 if(!oe&&dut.usb.drive)$fatal(1,"shared bus contention");
 if(!wr&&!txe&&recording)begin $fwrite(out,"%c",data);bytes=bytes+1;end
end
task send;
 input[7:0]c;
 begin @(negedge usb);command=c;rxf=0;wait(!rd);@(posedge usb);#1;rxf=1;repeat(5)@(negedge usb);end
endtask
initial begin
 wait(!dut.rst&&!dut.usb_rst&&dut.adc_ready);repeat(10)@(negedge sys);
 out=$fopen("integration/reports/raw_stream.bin","wb");recording=1;send(1);
 wait(bytes>=1600);send(2);repeat(10000)@(negedge sys);recording=0;$fclose(out);
 send(5);wait(dut.rst);wait(!dut.rst&&!dut.usb_rst&&dut.adc_ready);repeat(20)@(negedge sys);
 if(alt!=0)begin
  // Test the opposite trigger polarity/channel and actual MA4 filtering.
  send(8'h20);send(8'h00);send(8'h08);send(8'h41);send(8'h51);send(8'h61);
  out=$fopen("integration/reports/alt_stream.bin","wb");
  input_file=$fopen("integration/reports/alt_input.txt","w");
 end else begin
  out=$fopen("integration/reports/dsp_stream.bin","wb");
  input_file=$fopen("integration/reports/dsp_input.txt","w");
 end
 bytes=0;recording=1;capture_inputs=1;
 send(3);wait(dut.done);wait(dut.frame_ready);send(4);wait(dut.frame_done);repeat(200000)@(negedge sys);
 if(dut.halt||dut.adc_overrun||dut.overrun||dut.overflow||dut.underflow)$fatal(1,"board status error");
 recording=0;capture_inputs=0;$fclose(out);$fclose(input_file);$display("PASS BOARD: serial ADC, acquisition, triggered DSP/FFT, CDC, FTDI under host stalls; bytes=%d",bytes);$finish;
end
initial begin #100000000;$fatal(1,"board integration timeout");end
endmodule
