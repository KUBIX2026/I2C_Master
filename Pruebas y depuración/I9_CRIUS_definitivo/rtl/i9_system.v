// Dedicated diagnostic SoC; uses unchanged I8 CPU, BRAM, I2C and original UART.
// No other collective peripherals in this build. Private diagnostic MMIO windows.
module i9_system(input wire clk,resetn,RXD,output wire TXD,inout wire sda,scl,
 input wire jtck,jce,jshift,jrstn,jtdi,output wire jtdo);
 wire [31:0] a,w,r,ram_r,i2c_r,uart_r,mb_r,tr_r;
 wire rd; wire [3:0] mask; wire wr=|mask;
 wire ram_sel=a<4096, i2c_sel=a[31:16]==16'h0046, uart_sel=a[31:16]==16'h0040;
 wire mb_sel=a[31:16]==16'h0049, tr_sel=a[31:16]==16'h004a;
 assign r=ram_sel?ram_r:i2c_sel?i2c_r:uart_sel?uart_r:mb_sel?mb_r:tr_sel?tr_r:32'd0;
 FemtoRV32 cpu(.clk(clk),.reset(resetn),.mem_addr(a),.mem_wdata(w),.mem_wmask(mask),.mem_rdata(r),.mem_rstrb(rd),.mem_rbusy(1'b0),.mem_wbusy(1'b0),.interrupt_request(1'b0));
 bram ram(.clk(clk),.mem_addr(a),.mem_rdata(ram_r),.mem_rstrb(ram_sel&&rd),.mem_wdata(w),.mem_wmask(mask&{4{ram_sel}}));
 perip_i2c i2c(.clk(clk),.reset(!resetn),.cs(i2c_sel),.addr(a[15:0]),.d_in(w),.rd(rd),.wr(wr),.wmask(mask),.d_out(i2c_r),.sda(sda),.scl(scl));
 peripheral_uart #(.clk_freq(25000000),.baud(57600)) uart0(.clk(clk),.rst(!resetn),.d_in(w),.cs(uart_sel),.addr(a[4:0]),.rd(rd),.wr(wr),.d_out(uart_r),.uart_tx(TXD),.uart_rx(RXD),.ledout());
 i9_mailbox mb(.clk(clk),.resetn(resetn),.jtck(jtck),.jce(jce),.jshift(jshift),.jrstn(jrstn),.jtdi(jtdi),.jtdo(jtdo),.sel(mb_sel),.rd(rd),.wr(mask==4'hf),.addr(a[15:0]),.din(w),.dout(mb_r));
 i9_trace tr(.clk(clk),.resetn(resetn),.sda(sda),.scl(scl),.sel(tr_sel),.rd(rd),.wr(mask==4'hf),.addr(a[15:0]),.din(w),.dout(tr_r));
endmodule
