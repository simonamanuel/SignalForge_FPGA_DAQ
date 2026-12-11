module signalforge_board_top #(parameter POR_CYCLES=5000000) (
 input wire CLK_50MHZ,FTDI_CLK_60MHZ,
 output wire ADC_CS_N,ADC_SCLK,ADC_SDI,input wire ADC_SDO_A,ADC_SDO_B,
 inout wire[7:0]FTDI_D,input wire FTDI_RXF_N,FTDI_TXE_N,
 output wire FTDI_RD_N,FTDI_WR_N,FTDI_OE_N,
 output wire LED_STATUS,LED_ACQ,LED_TRIGGER,LED_USB,output wire[3:0]DEBUG);
// No invented external reset pin: synchronous power-on hold and host reset command.
reg[22:0]por=POR_CYCLES;reg common_rst=1;
(* async_reg="true", keep=1 *) reg[1:0]sr=3,ur=3;
always @(posedge CLK_50MHZ or posedge common_rst)if(common_rst)sr<=3;else sr<={sr[0],1'b0};
always @(posedge FTDI_CLK_60MHZ or posedge common_rst)if(common_rst)ur<=3;else ur<={ur[0],1'b0};
wire rst=sr[1],usb_rst=ur[1];
wire[7:0]cmd;wire cmd_empty,cmd_full,cmd_af;wire cmd_read=!cmd_empty&&!rst;
wire[7:0]rxbyte;wire rxvalid;wire[7:0]txbyte;wire txtaken,txvalid;
ft232h_fifo usb(FTDI_CLK_60MHZ,usb_rst,FTDI_D,FTDI_RXF_N,FTDI_TXE_N,
 FTDI_RD_N,FTDI_WR_N,FTDI_OE_N,txbyte,txvalid,txtaken,rxbyte,rxvalid,!cmd_full);
async_fifo #(.WIDTH(8),.AW(6)) commands(FTDI_CLK_60MHZ,usb_rst,rxvalid,rxbyte,cmd_full,
 CLK_50MHZ,rst,cmd_read,cmd,cmd_empty,cmd_af);
reg arm,stop,process;reg triggered=0;reg[1:0]filter=0;reg channel=0;
reg[11:0]level=2048;reg edge_select=0;
reg[1:0]command_state=0;reg[23:0]command_timeout=0;
wire active,full,overrun,overflow,adc_overrun;reg halt=0;wire packet_drop;
always @(posedge CLK_50MHZ)begin
 if(por!=0)por<=por-1;
 if(por==1)common_rst<=0;
 arm<=0;stop<=0;process<=0;
 if(rst)begin triggered<=0;filter<=0;channel<=0;level<=2048;edge_select<=0;command_state<=0;command_timeout<=0;halt<=0;end
 else begin
 if(packet_drop || overflow || overrun || adc_overrun || (!triggered && full && active))begin halt<=1;stop<=1;end
 if(command_state!=0)begin command_timeout<=command_timeout+1;if(command_timeout==2500000)begin command_state<=0;command_timeout<=0;end end
 if(cmd_read)begin
 command_timeout<=0;
 if(command_state==1)begin level[7:0]<=cmd;command_state<=2;end
 else if(command_state==2)begin level[11:8]<=cmd[3:0];command_state<=0;end
 else case(cmd)
 8'h01:begin arm<=!halt;triggered<=0;end
 8'h02:stop<=1;
 8'h03:begin arm<=!halt;triggered<=1;end
 8'h04:process<=1;
 8'h05:begin por<=POR_CYCLES;common_rst<=1;end
 8'h20:command_state<=1;
 8'h40,8'h41,8'h42,8'h43:filter<=cmd[1:0];
 8'h50,8'h51:channel<=cmd[0];
 8'h60,8'h61:edge_select<=cmd[0];
 default:begin end
 endcase
 end
 end
end
wire adc_ready;wire adc_start,adc_valid,adc_busy;wire[11:0]adc_a,adc_b;
ads7253_serial adc(CLK_50MHZ,rst,adc_start,ADC_SDO_A,ADC_SDO_B,ADC_CS_N,ADC_SCLK,ADC_SDI,adc_a,adc_b,adc_valid,adc_busy,adc_overrun,adc_ready);
wire[11:0]raw_a,raw_b;wire raw_valid;wire signed[11:0]fa,fb;wire fv;
wire signed[11:0]mina,maxa,minb,maxb;wire[11:0]vppa,vppb;
wire signed[23:0]suma,sumb;wire[35:0]energya,energyb;wire mv;
wire signed[17:0]fre,fim;wire[36:0]fpow;wire[9:0]bin;wire spectrum_valid,spectrum_last;
wire waiting,done,trigger,empty,frame_ready,frame_busy,frame_done,underflow;wire[10:0]fill;
wire output_almost_full;reg write_record;wire output_full;reg[2:0]measure_pending;wire spectrum_ready=!output_full&&(measure_pending==0)&&!halt&&!write_record;
signalforge_top #(.SAMPLE_RATE(250000),.ENABLE_STREAM_BACKPRESSURE(1)) core(
 .stream_ready(!output_almost_full),.clk(CLK_50MHZ),.rst(rst||!adc_ready),.arm(arm),.stop(stop),.triggered_mode(triggered),
 .trigger_channel(channel),.trigger_edge(edge_select),.trigger_level(level),.process_start(process),.filter_mode(filter),.fft_channel(channel),
 .adc_start(adc_start),.adc_valid(adc_valid),.adc_ch1(adc_a),.adc_ch2(adc_b),
 .raw_rd_en(!output_full&&!halt&&!empty&&!triggered),.raw_ch1(raw_a),.raw_ch2(raw_b),.raw_valid(raw_valid),
 .filtered_ch1(fa),.filtered_ch2(fb),.filtered_valid(fv),
 .min_ch1(mina),.max_ch1(maxa),.vpp_ch1(vppa),.sum_ch1(suma),.energy_ch1(energya),
 .min_ch2(minb),.max_ch2(maxb),.vpp_ch2(vppb),.sum_ch2(sumb),.energy_ch2(energyb),.measurement_valid(mv),
 .spectrum_real(fre),.spectrum_imag(fim),.spectrum_power(fpow),.spectrum_bin(bin),.spectrum_valid(spectrum_valid),.spectrum_ready(spectrum_ready),.spectrum_last(spectrum_last),
 .capture_active(active),.waiting_trigger(waiting),.capture_done(done),.trigger_pulse(trigger),.full(full),.empty(empty),.level(fill),.frame_ready(frame_ready),.frame_busy(frame_busy),.frame_done(frame_done),.overrun(overrun),.overflow(overflow),.underflow(underflow));
// Packet: A5 5A, seqno LE16, type, flags, payload LE64, CRC-CCITT LE16.
function[127:0]packet;
 input[15:0]seqno;input[7:0]kind,flags;input[63:0]payload;
 reg[111:0]h;reg[15:0]crc;integer i,j;
 begin h={payload,flags,kind,seqno,16'h5aa5};crc=16'hffff;
 for(i=0;i<14;i=i+1)begin crc=crc^{h[i*8+:8],8'h00};for(j=0;j<8;j=j+1)crc=crc[15]?(crc<<1)^16'h1021:crc<<1;end
 packet={crc,h};end
endfunction
reg[15:0]seqno=0;reg[31:0]ticks=0;reg[127:0]record;
reg drop=0;assign packet_drop=drop;
wire[7:0]flags={halt,adc_overrun,overrun,overflow,underflow,frame_ready,waiting,active};
reg[63:0]measure[0:3];reg event_valid;reg[7:0]kind;reg[63:0]payload;
always @*begin
 event_valid=0;kind=0;payload=0;
 if(measure_pending!=0)begin event_valid=1;kind=8-measure_pending;payload=measure[4-measure_pending];end
 else if(spectrum_valid&&spectrum_ready)begin event_valid=1;kind=3;payload={{6{fim[17]}},fim,{6{fre[17]}},fre,6'b0,bin};end
 else if(fv)begin event_valid=1;kind=2;payload={ticks,4'b0,fb,4'b0,fa};end
 else if(raw_valid)begin event_valid=1;kind=1;payload={ticks,4'b0,raw_b,4'b0,raw_a};end
 else if(ticks[15:0]==0&&!output_full&&!write_record)begin event_valid=1;kind=8;payload={21'b0,fill,ticks};end
end
always @(posedge CLK_50MHZ)begin
 if(rst)begin seqno<=0;ticks<=0;write_record<=0;record<=0;measure_pending<=0;drop<=0;end
 else begin
 ticks<=ticks+1;write_record<=0;
 if(mv)begin
 measure[0]<={16'b0,4'b0,vppa,4'b0,maxa,4'b0,mina};
 measure[1]<={16'b0,4'b0,vppb,4'b0,maxb,4'b0,minb};
 measure[2]<={4'b0,energya,suma};measure[3]<={4'b0,energyb,sumb};measure_pending<=4;
 end
 if(event_valid)begin
 if(!output_full&&!write_record)begin record<=packet(seqno,kind,flags,payload);write_record<=1;seqno<=seqno+1;if(measure_pending!=0)measure_pending<=measure_pending-1;end
 else if(measure_pending==0)drop<=1;
 end
 end
end
wire output_empty;wire[127:0]usb_record;reg pop;
async_fifo #(.WIDTH(128),.AW(6)) output_fifo(CLK_50MHZ,rst,write_record,record,output_full,
 FTDI_CLK_60MHZ,usb_rst,pop,usb_record,output_empty,output_almost_full);
reg sending=0;reg[127:0]held;reg[3:0]byte_index;
assign txvalid=sending;assign txbyte=held[7:0];
always @(posedge FTDI_CLK_60MHZ)begin
 if(usb_rst)begin sending<=0;pop<=0;held<=0;byte_index<=0;end
 else begin pop<=0;
 if(!sending&&!output_empty)begin held<=usb_record;pop<=1;sending<=1;byte_index<=0;end
 else if(sending&&txtaken)begin held<=held>>8;byte_index<=byte_index+1;if(byte_index==15)sending<=0;end
 end
end
reg[25:0]heartbeat=0;always @(posedge CLK_50MHZ)heartbeat<=heartbeat+1;
// LEDs have cathodes to GND: FPGA drives the resistor/anode high to light.
(* async_reg="true", keep=1 *) reg[1:0]usb_activity=0;
always @(posedge CLK_50MHZ or posedge rst)
 if(rst)usb_activity<=0;else usb_activity<={usb_activity[0],sending};
assign LED_STATUS=heartbeat[25];assign LED_ACQ=active;assign LED_TRIGGER=trigger;assign LED_USB=usb_activity[1];
assign DEBUG={halt,adc_busy,waiting,active};
endmodule
