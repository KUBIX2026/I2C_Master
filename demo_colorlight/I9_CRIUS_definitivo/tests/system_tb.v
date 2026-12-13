`timescale 1ns/1ps
module system_tb;
 reg clk=0,resetn=0,jtck=1,jce=0,jshift=0,jrstn=0,jtdi=0;
 wire jtdo,tx; tri1 sda,scl;
 always #20 clk=~clk;
 i9_system dut(.clk(clk),.resetn(resetn),.RXD(1'b1),.TXD(tx),.sda(sda),.scl(scl),.jtck(jtck),.jce(jce),.jshift(jshift),.jrstn(jrstn),.jtdi(jtdi),.jtdo(jtdo));
 eeprom_model eep(.sda(sda),.scl(scl));
 integer fd,k; reg [7:0] ub;
 // Decode actual TX pad, 27 x 16 clocks per bit at 25 MHz.
 initial begin fd=$fopen("uart_sim.bin","wb"); if(!fd)$fatal(1,"UART file"); wait(resetn); #1000;
 forever begin @(negedge tx); #8640;if(tx!==0)$fatal(1,"UART start");
 for(k=0;k<8;k=k+1)begin #17280;ub[k]=tx;end
 #17280;if(tx!==1)$fatal(1,"UART stop");$fwrite(fd,"%c",ub);end end
 task scan(input [127:0] data,output reg [127:0] response); integer i;
 begin
  jce=1;jshift=0;jtck=0;#400;jtck=1;#400;
  for(i=0;i<128;i=i+1) begin jshift=1;jtdi=data[i];jtck=0;#400;response[i]=jtdo;jtck=1;#400;end
  jce=0;jshift=0;jtck=0;#400;jtck=1;#400;
 end endtask
 reg [127:0] r; integer polls;
 task cmd(input [31:0] seq,input [31:0] opaddr,input [31:0] payload,input [15:0] expected);
 begin
  scan({payload,opaddr,seq,32'h4939434d},r);
  polls=0;scan(0,r);
  while(!(r[63:32]==seq && r[95:64]==3) && polls<500)begin #1000000;scan(0,r);polls=polls+1;end
  if(r[31:0]!==32'h49394352||r[63:32]!==seq||r[95:64]!==3||r[111:96]!==expected)$fatal(1,"JTAG response %h expected %h",r,expected);
 end endtask
 initial begin
  #400;resetn=1;jrstn=1;#20000000;
  scan(0,r);if(r[31:0]!==32'h49394352||r[95:64]!==1)$fatal(1,"boot %h",r);
  cmd(1,32'h0001023f,32'h48,16'h0048);
  cmd(2,32'h00010240,32'h4f,16'h004f);
  if(eep.payload_writes!=2||eep.mem[16'h023f]!==8'h48||eep.mem[16'h0240]!==8'h4f)$fatal(1,"EEPROM write");
  // Replay same sequence must not write again or replace previous result.
  scan({32'h99,32'h00010240,32'd2,32'h4939434d},r);#10000000;
  if(eep.payload_writes!=2)$fatal(1,"duplicate accepted");
  cmd(3,32'h0002023f,0,16'h0048);
  cmd(4,32'h00020240,0,16'h004f);
  cmd(5,32'h00028000,0,16'hfd00);
  if(eep.payload_writes!=2)$fatal(1,"reader wrote payload");
  #1000000;$fclose(fd);$display("PASS I9: JTAG commands, EEPROM write/read across page, duplicate rejection, invalid address, zero read payload writes, UART decoded");$finish;
 end
 initial begin #3000000000;$fatal(1,"timeout");end
endmodule
