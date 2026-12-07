`timescale 1ns/1ps
// Se reutiliza i2c_slave_model de i2c_master_TB.v, sin cambiarlo.
module perip_i2c_TB;
    reg clk=0;
    always #20 clk=~clk;
    reg reset=1, rd=0;
    reg [31:0] addr=0, d_in=0;
    reg [3:0] wmask=0;
    wire cs = (addr[31:16] == 16'h0046);
    wire wr = |wmask;
    wire [31:0] d_out;
    tri1 scl, sda;
    localparam [31:0] BASE=32'h00460000, CTRL=BASE, STATUS=BASE+4,
                      DATA=BASE+8, PRESC=BASE+12;
    perip_i2c dut(.clk(clk), .reset(reset), .cs(cs), .addr(addr[15:0]),
        .d_in(d_in), .rd(rd), .wr(wr), .wmask(wmask), .d_out(d_out),
        .scl(scl), .sda(sda));
    i2c_slave_model #(.SLAVE_ADDR(7'h68)) slave(.scl(scl), .sda(sda));
    task write_word(input [31:0] a, input [31:0] v, input [3:0] m);
        begin
            @(negedge clk); addr=a; d_in=v; wmask=m; rd=0;
            @(negedge clk); wmask=0; addr=0; d_in=0;
        end
    endtask
    task read_word(input [31:0] a, output [31:0] v);
        begin
            @(negedge clk); addr=a; rd=1; wmask=0;
            @(posedge clk); #1; v=d_out;
            @(negedge clk); rd=0;
            // El CPU ya no solicita lectura; d_out debe conservarse.
            @(posedge clk); #1;
            if (d_out !== v) $fatal(1,"Lectura no retenida: addr=%h",a);
            @(negedge clk); addr=0;
        end
    endtask
    task expect_reg(input [31:0] a,input [31:0] expected);
        reg [31:0] v;
        begin
            read_word(a,v);
            if (v !== expected) $fatal(1,"addr=%h obtenido=%h esperado=%h",a,v,expected);
        end
    endtask
    task command(input [31:0] cmd,input [31:0] expected);
        reg [31:0] st;
        integer n;
        begin
            write_word(CTRL,cmd,4'hf);
            // El CSR registra cmd_strobe y el core lo consume al ciclo siguiente.
            repeat(5) @(posedge clk);
            read_word(STATUS,st);
            if (st[0] !== 1'b0) $fatal(1,"No se observo BUSY cmd=%h st=%h",cmd,st);
            n=0;
            while (st[0] !== 1'b1 && n<20000) begin
                read_word(STATUS,st); n=n+1;
            end
            if (st !== expected) $fatal(1,"cmd=%h status=%h esperado=%h",cmd,st,expected);
            // DONE debe seguir disponible en una segunda lectura.
            expect_reg(STATUS,expected);
        end
    endtask
    initial begin
        repeat(8) @(negedge clk);
        reset=0;
        expect_reg(CTRL,0); expect_reg(STATUS,1); expect_reg(DATA,0); expect_reg(PRESC,62);
        write_word(PRESC,249,4'hf); expect_reg(PRESC,249);
        write_word(PRESC,17,4'h1); expect_reg(PRESC,249);
        write_word(32'h0047000c,17,4'hf); expect_reg(PRESC,249);
        write_word(BASE+32'h1c,17,4'hf); expect_reg(PRESC,249);
        write_word(BASE+32'h100c,17,4'hf); expect_reg(PRESC,249);
        write_word(BASE+32'h0d,17,4'hf); expect_reg(PRESC,249);
        expect_reg(BASE+32'h100c,0); expect_reg(BASE+32'h0d,0);
        write_word(STATUS,32'hffffffff,4'hf); expect_reg(STATUS,1);
        // Comprobar que DATA escritura no altera RX y CTRL no cambia sin cs.
        write_word(DATA,32'ha5,4'hf); expect_reg(DATA,0);
        write_word(32'h00470000,32'h6801,4'hf); expect_reg(CTRL,0); expect_reg(STATUS,1);
        $display("PASS I1: reset, mapa, cs, mascara, offsets y lectura registrada");
        command(32'h5001,32'h0d);
        command(32'h6801,32'h07);
        write_word(DATA,7,4'hf); command(4,7);
        write_word(DATA,32'h25,4'hf); command(4,7);
        command(2,5);
        command(32'h6801,7);
        write_word(DATA,7,4'hf); command(4,7);
        command(32'h6811,7);
        command(32'ha,5); expect_reg(DATA,32'h25);
        if ({sda,scl} !== 2'b11) $fatal(1,"Bus no liberado");
        $display("PASS I1: NACK, ACK, escritura, repeated START, lectura 0x25 y STOP");
        $finish;
    end
    initial begin #20000000; $fatal(1,"Timeout global I1"); end
endmodule
