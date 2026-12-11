`timescale 1ns/1ps
// Pin-level protocol checks, not FPGA pad/PCB static timing signoff.
module ads7253_timing_checks(input wire rst,cs,sck,sdi);
realtime last_sdi=-1000,last_fall=-1000,last_rise=-1000;
realtime cs_down=-1000,cs_up=-1000;
integer falls=0,frames=0;reg seen_cs_up=0;
always @(sdi) if(!rst) begin
 if(!cs && $realtime-last_fall<5.0) $fatal(1,"ADC SDI hold <5ns");
 last_sdi=$realtime;
end
always @(negedge cs) if(!rst) begin
 if(seen_cs_up && $realtime-cs_up<40.0)$fatal(1,"ADC CS high <40ns");
 cs_down=$realtime;falls=0;last_fall=-1000;last_rise=-1000;
end
always @(negedge sck) if(!rst&&!cs) begin
 if($realtime-last_sdi<5.0)$fatal(1,"ADC SDI setup <5ns");
 if(falls==0 && $realtime-cs_down<15.0)$fatal(1,"ADC CS setup <15ns");
 if(falls!=0 && ($realtime-last_fall<79.999 || $realtime-last_fall>80.001))$fatal(1,"ADC period !=80ns");
 if(falls!=0 && $realtime-last_rise<32.0)$fatal(1,"ADC high pulse <0.4T");
 last_fall=$realtime;falls=falls+1;
end
always @(posedge sck) if(!rst&&!cs) begin
 if($realtime-last_fall<32.0)$fatal(1,"ADC low pulse <0.4T");
 last_rise=$realtime;
end
always @(posedge cs) if(!rst) begin
 if(falls!=32)$fatal(1,"ADC frame needs 32 falling edges; got %d",falls);
 if($realtime-last_fall<15.0)$fatal(1,"ADC last-clock to CS <15ns");
 cs_up=$realtime;seen_cs_up=1;frames=frames+1;
end
always @(posedge rst)begin seen_cs_up=0;falls=0;end
endmodule
