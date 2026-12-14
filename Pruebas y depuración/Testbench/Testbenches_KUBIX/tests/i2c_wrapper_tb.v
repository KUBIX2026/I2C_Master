`timescale 1ns/1ps
// I1: interfaz MMIO de FemtoRV32, con decoder/MUX reducido de KUBIX.
module i2c_wrapper_tb;
    reg clk=0; always #18.519 clk=~clk;
    reg reset=1,rd=0,wr=0;
    reg [31:0] mem_addr=0,mem_wdata=0;
    reg [3:0] mem_wmask=0;
    wire [10:0] cs=(mem_addr[31:16]==16'h0045) ? 11'b00000001000 : 11'b0;
    wire [31:0] i2c_dout;
    wire [31:0] mem_rdata=cs[3] ? i2c_dout : 32'b0;
    tri1 scl,sda;
    integer step=0;
    localparam [31:0] BASE=32'h00450000;
    perip_i2c dut(.clk(clk),.reset(reset),.cs(cs[3]),.addr(mem_addr[15:0]),.d_in(mem_wdata),.rd(rd),.wr(wr),.wmask(mem_wmask),.d_out(i2c_dout),.scl(scl),.sda(sda));
    eeprom_model slave(.scl(scl),.sda(sda));
    task write_bus(input [31:0] a,input [31:0] v,input [3:0] mask,input simultaneous_read);
        begin
            @(negedge clk); mem_addr=a; mem_wdata=v; mem_wmask=mask; wr=1; rd=simultaneous_read;
            @(negedge clk); wr=0; rd=0; mem_wmask=0;
        end
    endtask
    task read_bus(input [31:0] a,input [31:0] expected);
        begin
            @(negedge clk); mem_addr=a; rd=1; wr=0; mem_wmask=0;
            @(negedge clk);
            if(mem_rdata !== expected) $fatal(1,"step %0d MMIO %h=%h esperado=%h",step,a,mem_rdata,expected);
            rd=0;
        end
    endtask
    task command(input [31:0] v,input [3:0] expected);
        begin
            write_bus(BASE,v,4'hf,0);
            if(dut.u_peripheral.cmd_strobe !== 1) $fatal(1,"strobe");
            @(negedge clk);
            if(dut.u_peripheral.status[0] !== 0) $fatal(1,"no ocupado");
            wait(dut.u_peripheral.status[0] === 1 && dut.u_peripheral.status[2] === 1);
            read_bus(BASE+4,{28'b0,expected});
        end
    endtask
    initial begin
        $dumpfile("build/i2c_wrapper.vcd");
        $dumpvars(0,clk,reset,rd,wr,mem_addr,mem_wdata,mem_wmask,cs,i2c_dout,mem_rdata,scl,sda,step,dut);
        repeat(5) @(negedge clk); reset=0;
        step=1; read_bus(BASE+4,1); read_bus(BASE+12,62);
        step=2; write_bus(BASE+12,269,4'hf,0); read_bus(BASE+12,269);
        step=3; write_bus(32'h0046000c,123,4'hf,0); read_bus(BASE+12,269); // ventana I2S, no I2C
        step=4; write_bus(BASE+12,123,4'h1,0); read_bus(BASE+12,269);
        step=5; write_bus(BASE+12,123,4'hf,1); read_bus(BASE+12,269); // rd y wr a la vez
        step=6; write_bus(BASE+16'h010c,123,4'hf,0); write_bus(BASE+13,123,4'hf,0); read_bus(BASE+12,269);
        read_bus(BASE+16'h010c,0); read_bus(BASE+13,0);
        step=7; write_bus(BASE+4,32'hFFFFFFFF,4'hf,0); read_bus(BASE+4,1);
        step=8; read_bus(BASE+12,269);
        @(negedge clk); mem_addr=BASE+4; // sin rd, el retorno registrado no cambia
        @(negedge clk); if(i2c_dout !== 269) $fatal(1,"dato no retenido");
        mem_addr=32'h00460004; rd=1;
        @(negedge clk); if(i2c_dout !== 269 || mem_rdata !== 0) $fatal(1,"cs=0 no aislado"); rd=0;
        step=9; command(32'h00005001,4'h7); command(32'h02,4'h5);
        step=10; command(32'h00005701,4'hD);
        step=11; reset=1; repeat(2) @(negedge clk); if(i2c_dout !== 0) $fatal(1,"reset salida registrada"); reset=0; read_bus(BASE+4,1);
        $display("PASS WRAPPER: decoder KUBIX, cs, offsets, wmask, permisos, lectura registrada y ACK/NACK"); $finish;
    end
    initial begin #10000000; $fatal(1,"TIMEOUT WRAPPER step=%0d",step); end
endmodule
