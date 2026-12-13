// All state in clk domain. JTAG is deliberately slow (10 kHz, validated I8).
// 128-bit ER1, four 32-bit words, LSB first. Request: magic, seq, op/address, byte.
// Response: signature, last accepted seq, state (0 boot,1 ready,2 busy,3 done), result.
// CPU writes result before publishing done. Poll scans carry zero magic.
module i9_mailbox(input wire clk,resetn,
 input wire jtck,jce,jshift,jrstn,jtdi, output wire jtdo,
 input wire sel,rd,wr,input wire [15:0] addr,input wire [31:0] din,output reg [31:0] dout);
 reg [4:0] meta,sync;
 reg prev,cap_q,shift_q;
 reg [127:0] shreg,rx;
 reg [7:0] count;
 reg [31:0] seq,cmd,payload,result;
 reg [1:0] state;
 wire rise=sync[0]&&!prev, fall=!sync[0]&&prev;
 wire [127:0] incoming={sync[4],rx[127:1]};
 assign jtdo=shreg[0];
 always @(posedge clk) begin
   if(!resetn) begin
     meta<=0;sync<=0;prev<=0;cap_q<=0;shift_q<=0;shreg<=0;rx<=0;count<=0;
     seq<=0;cmd<=0;payload<=0;result<=0;state<=0;
   end else begin
     meta<={jtdi,jrstn,jce,jshift,jtck};sync<=meta;prev<=sync[0];
     if(!sync[3]) begin shreg<=0;rx<=0;count<=0;cap_q<=0;shift_q<=0; end
     else begin
       if(fall) begin cap_q<=sync[2]&&!sync[1];shift_q<=sync[2]&&sync[1];end
       if(rise) begin
         if(cap_q) begin shreg<={result,30'b0,state,seq,32'h49394352};rx<=0;count<=0;end
         else if(shift_q && count<128) begin
           shreg<={1'b0,shreg[127:1]};rx<=incoming;count<=count+1'b1;
           if(count==127 && incoming[31:0]==32'h4939434d && incoming[63:32]!=0 && incoming[63:32]!=seq && (state==1 || state==3)) begin
             seq<=incoming[63:32];cmd<=incoming[95:64];payload<=incoming[127:96];result<=0;state<=2;
           end
         end
       end
     end
     if(sel && wr) begin
       if(addr==16'h0010 && state==2) result<=din;
       if(addr==16'h0000 && din==1 && state==0) state<=1;
       if(addr==16'h0000 && din==3 && state==2) state<=3;
     end
   end
 end
 always @(posedge clk) begin
   if(!resetn) dout<=0;
   else if(sel && rd) case(addr)
     0:dout<={30'b0,state};4:dout<=seq;8:dout<=cmd;12:dout<=payload;16:dout<=result;default:dout<=0;
   endcase
 end
endmodule
