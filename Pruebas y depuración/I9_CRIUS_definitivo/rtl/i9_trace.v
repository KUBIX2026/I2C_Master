// Passive capture of synchronized pad levels; no drive on I2C lines.
// One independent EEPROM byte transaction per capture. Overflow is sticky.
module i9_trace(input wire clk,resetn,sda,scl,input wire sel,rd,wr,
 input wire [15:0] addr,input wire [31:0] din,output reg [31:0] dout);
 reg [1:0] meta,sync,prev;
 reg active,overflow;
 reg [3:0] bits;
 reg [7:0] shift;
 reg [5:0] count;
 reg [12:0] events[0:31];
 wire start_evt=sync[1]&&prev[1]&&prev[0]&&!sync[0];
 wire stop_evt=sync[1]&&prev[1]&&!prev[0]&&sync[0];
 wire rising=sync[1]&&!prev[1];
 wire byte_evt=active&&rising&&bits==8;
 wire event_valid=start_evt||(active&&stop_evt)||byte_evt;
 wire [12:0] event_word=start_evt?(active?13'd2:13'd1):stop_evt?13'd3:{4'b1000,shift,sync[0]};
 always @(posedge clk) begin
  if(!resetn) begin meta<=3;sync<=3;prev<=3;active<=0;overflow<=0;bits<=0;shift<=0;count<=0;end
  else begin
   meta<={scl,sda};sync<=meta;prev<=sync;
   if(sel&&wr&&addr==0&&din==1) begin active<=0;overflow<=0;bits<=0;shift<=0;count<=0;end
   else begin
    if(start_evt) begin active<=1;bits<=0;shift<=0;end
    else if(stop_evt) begin active<=0;bits<=0;end
    else if(active&&rising) begin if(bits==8) bits<=0; else begin shift<={shift[6:0],sync[0]};bits<=bits+1'b1;end end
    if(event_valid) begin if(count<32) begin events[count[4:0]]<=event_word;count<=count+1'b1;end else overflow<=1;end
   end
  end
 end
 always @(posedge clk) begin
  if(!resetn) dout<=0;
  else if(sel&&rd) begin
   if(addr==0) dout<={23'b0,overflow,2'b0,count};
   else if(addr[1:0]==0&&addr>=4&&addr<=128&&((addr>>2)-1)<count) dout<={19'b0,events[(addr[6:2]-5'd1)]};
   else dout<=0;
  end
 end
endmodule
