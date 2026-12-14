`timescale 1ns/1ps
// P2: contrato interno de peripheral_i2c. El wrapper externo NO interviene.
module i2c_csr_tb;
    reg clk=0; always #18.519 clk=~clk;
    reg rst=1,cs=0,rd=0;
    reg [31:0] addr=0,d_in=0;
    reg [3:0] wmask=0;
    wire [31:0] d_out;
    tri1 scl,sda;
    integer step=0;
    peripheral_i2c dut(.clk(clk),.rst(rst),.cs(cs),.addr(addr),.d_in(d_in),.wmask(wmask),.rd(rd),.d_out(d_out),.scl(scl),.sda(sda));
    eeprom_model slave(.scl(scl),.sda(sda));
    task write_reg(input [31:0] a,input [31:0] v,input [3:0] mask,input select);
        begin
            @(negedge clk); addr=a; d_in=v; wmask=mask; cs=select; rd=0;
            @(negedge clk); wmask=0; cs=0;
        end
    endtask
    task read_reg(input [31:0] a,input [31:0] expected);
        begin
            @(negedge clk); addr=a; cs=1; rd=1; wmask=0;
            #1; if(d_out !== expected) $fatal(1,"step %0d CSR %h=%h esperado=%h",step,a,d_out,expected);
            @(negedge clk); rd=0; cs=0;
            #1; if(d_out !== 0) $fatal(1,"lectura no seleccionada");
        end
    endtask
    task command(input [31:0] v,input [3:0] expected);
        begin
            write_reg(0,v,4'hf,1);
            if(dut.cmd_strobe !== 1) $fatal(1,"falta strobe");
            @(negedge clk);
            if(dut.cmd_strobe !== 0 || dut.status[0] !== 0) $fatal(1,"pulso o aceptacion incorrecta");
            wait(dut.status[0] === 1 && dut.status[2] === 1);
            read_reg(4,{28'b0,expected});
        end
    endtask
    initial begin
        $dumpfile("build/i2c_csr.vcd");
        $dumpvars(0,clk,rst,cs,rd,addr,d_in,wmask,d_out,scl,sda,step,dut);
        repeat(5) @(negedge clk); rst=0;
        step=1; read_reg(0,0); read_reg(4,1); read_reg(8,0); read_reg(12,62);
        step=2; write_reg(12,32'hABCD010D,4'hf,1); read_reg(12,269);
        step=3; write_reg(12,0,4'hf,0); write_reg(12,0,0,1); read_reg(12,269);
        step=4; write_reg(8,32'h123456A5,4'hf,1);
        if(dut.tx_data !== 8'hA5) $fatal(1,"TX truncado incorrectamente");
        read_reg(8,0); // DATA lee RX, no TX
        step=5; write_reg(4,32'hFFFFFFFF,4'hf,1); read_reg(4,1);
        step=6; command(32'h00005001,4'h7); read_reg(0,32'h00005001);
        step=7; command(32'h00005702,4'h5); read_reg(0,32'h00005002); // direccion se conserva si START=0
        step=8; command(32'h00005701,4'hD); read_reg(4,13); // lectura no borra DONE/ACK_ERR
        step=9; write_reg(0,32'h20,4'hf,1); repeat(2) @(negedge clk); read_reg(4,1); read_reg(12,269);
        step=10; rst=1; repeat(2) @(negedge clk); rst=0; read_reg(0,0); read_reg(12,62); read_reg(4,1);
        $display("PASS CSR: reset, mapa, permisos, TX/RX, strobe, direccion, STATUS y SW_RST"); $finish;
    end
    initial begin #10000000; $fatal(1,"TIMEOUT CSR step=%0d",step); end
endmodule
