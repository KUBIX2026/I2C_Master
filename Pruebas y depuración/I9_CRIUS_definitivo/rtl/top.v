module top(input wire clk,resetn,RXD,output wire TXD,inout wire sda,scl);
 reg [7:0] reset_pipe=8'hff;
 always @(posedge clk) if(!resetn) reset_pipe<=8'hff; else reset_pipe<={reset_pipe[6:0],1'b0};
 wire jtck,jce,jshift,jrstn,jtdi,jtdo;
 JTAGG #(.ER1("ENABLED"),.ER2("DISABLED")) tap(.JTCK(jtck),.JCE1(jce),.JSHIFT(jshift),.JRSTN(jrstn),.JTDI(jtdi),.JTDO1(jtdo),.JTDO2(1'b0));
 i9_system soc(.clk(clk),.resetn(!reset_pipe[7]),.RXD(RXD),.TXD(TXD),.sda(sda),.scl(scl),.jtck(jtck),.jce(jce),.jshift(jshift),.jrstn(jrstn),.jtdi(jtdi),.jtdo(jtdo));
endmodule
