// Default ADS7253 32-clock dual-SDO mode. 50 MHz domain, SCLK 12.5 MHz.
// Sample rising edges AFTER falling-edge launches 16..27 (TI SBAS584B table 12).
module ads7253_serial #(parameter REFERENCE_WAIT_CYCLES=800000)(input wire clk,rst,start,input wire sdo_a,sdo_b,
 output reg cs_n,output reg sclk,output reg sdi,
 output reg [11:0] ch_a,ch_b,output reg valid,busy,overrun,output reg ready);
// CFR 0x8240: internal 2.5V references, 0..2*Vref, ground-referenced inputs, binary dual-SDO/32-clock.
localparam [15:0] CONFIG_WORD=16'h8240;

reg phase;reg [1:0] divider;reg [5:0] falls;reg [11:0] shift_a,shift_b;
// SDI changes only at the opposite (rising) SCLK edge, or when a frame starts.
// At 50 MHz / divide-by-four this gives 40 ns hold/setup about falling SCLK.
reg [1:0] recovery;
// 16ms at 50MHz, twice TI's 8ms typical reference-settling time with 10uF.
// A deliberate startup policy, not a guaranteed analog settling maximum.
reg [19:0] reference_wait;
always @(posedge clk) begin
 if(rst) begin cs_n<=1;sclk<=1;sdi<=0;recovery<=0;reference_wait<=0;busy<=0;valid<=0;overrun<=0;ready<=0;divider<=0;falls<=0;phase<=0;shift_a<=0;shift_b<=0;ch_a<=0;ch_b<=0;end
 else begin
 valid<=0;
 if(start && busy && ready) overrun<=1;
 if(!busy) begin
  cs_n<=1;sclk<=1;
  if(start || !ready) begin busy<=1;cs_n<=0;sdi<=ready?1'b0:CONFIG_WORD[15];divider<=0;falls<=0;phase<=0;shift_a<=0;shift_b<=0;end
 end else if(reference_wait!=0) begin
  reference_wait<=reference_wait-1;
  if(reference_wait==1)ready<=1;
 end else if(recovery!=0) begin
  recovery<=recovery-1;
  if(recovery==1)busy<=0;
 end else if(divider==1) begin
  divider<=0;
  if(!phase) begin sclk<=0;phase<=1;falls<=falls+1;end
  else begin
   sclk<=1;phase<=0;
   sdi<=(!ready && falls<16)?CONFIG_WORD[15-falls]:1'b0;
   if(falls>=16 && falls<=27) begin shift_a<={shift_a[10:0],sdo_a};shift_b<={shift_b[10:0],sdo_b};end
   if(falls==32) begin cs_n<=1;recovery<=2;ch_a<=shift_a;ch_b<=shift_b;valid<=ready;
    if(!ready)begin
     reference_wait<=REFERENCE_WAIT_CYCLES;
     if(REFERENCE_WAIT_CYCLES==0)ready<=1;
    end
   end
  end
 end else divider<=divider+1;
 end
end
endmodule
