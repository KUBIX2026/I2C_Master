`timescale 1ns/1ps
// P1: prueba directa del nucleo definitivo. No intervienen CSR ni CPU.
module i2c_core_tb;
    reg clk=0;
    always #18.519 clk=~clk;
    reg rst=1, cmd_strobe=0;
    reg [5:0] cmd_bits=0;
    reg [6:0] slave_addr=7'h50;
    reg [7:0] tx_data=0;
    reg [15:0] prescaler=269;
    wire [7:0] rx_data;
    wire [3:0] status;
    tri1 scl,sda;
    reg stretch_low=0;
    assign scl=stretch_low ? 1'b0 : 1'bz;
    integer step=0;
    reg [15:0] frozen_count;
    reg [1:0] frozen_phase;
    i2c_master_core dut(.clk(clk),.rst(rst),.cmd_strobe(cmd_strobe),
        .cmd_bits(cmd_bits),.slave_addr(slave_addr),.tx_data(tx_data),
        .prescaler(prescaler),.rx_data(rx_data),.status(status),.scl(scl),.sda(sda));
    eeprom_model slave(.scl(scl),.sda(sda));
    task command(input [5:0] cmd,input [6:0] dev,input [7:0] data,input [3:0] expected);
        begin
            if(status[0] !== 1'b1) $fatal(1,"step %0d: controlador no disponible",step);
            @(negedge clk); cmd_bits=cmd; slave_addr=dev; tx_data=data; cmd_strobe=1;
            @(negedge clk); cmd_strobe=0;
            if(status[0] !== 1'b0) $fatal(1,"step %0d: no se acepto comando",step);
            wait(status[0] === 1'b1 && status[2] === 1'b1);
            @(negedge clk);
            if(status !== expected) $fatal(1,"step %0d: STATUS=%h esperado=%h",step,status,expected);
            $display("step=%0d cmd=%02h status=%h rx=%02h",step,cmd,status,rx_data);
        end
    endtask
    task bus_free;
        if(scl !== 1'b1 || sda !== 1'b1) $fatal(1,"bus no liberado");
    endtask
    initial begin
        $dumpfile("build/i2c_core.vcd");
        $dumpvars(0,i2c_core_tb.clk,rst,step,cmd_strobe,cmd_bits,slave_addr,tx_data,rx_data,status,scl,sda,stretch_low);
        $dumpvars(0,dut,slave.state,slave.reg_ptr,slave.payload_writes,slave.master_acks,slave.master_nacks);
        repeat(5) @(negedge clk); rst=0;
        step=1; if(status !== 4'h1 || rx_data !== 0) $fatal(1,"reset"); bus_free;
        // Escritura de dos bytes en la misma pagina.
        step=2; command(6'h01,7'h50,0,4'h7);
        step=3; command(6'h04,7'h50,8'h01,4'h7);
        step=4; command(6'h04,7'h50,8'h23,4'h7);
        step=5; command(6'h04,7'h50,8'hA5,4'h7);
        step=6; command(6'h04,7'h50,8'h5A,4'h7);
        step=7; command(6'h02,7'h50,0,4'h5); bus_free;
        if(slave.mem[16'h0123] !== 8'hA5 || slave.mem[16'h0124] !== 8'h5A || slave.payload_writes !== 2) $fatal(1,"memoria escrita incorrecta");
        #350000; // modelo: ocupado 300 us tras STOP
        // Lectura aleatoria y consecutiva mediante START repetido.
        step=8; command(6'h01,7'h50,0,4'h7);
        step=9; command(6'h04,7'h50,8'h01,4'h7);
        step=10; command(6'h04,7'h50,8'h23,4'h7);
        step=11; command(6'h11,7'h50,0,4'h7);
        step=12; command(6'h08,7'h50,0,4'h7);
        if(rx_data !== 8'hA5) $fatal(1,"primer RX incorrecto");
        step=13; command(6'h0A,7'h50,0,4'h5); bus_free;
        if(rx_data !== 8'h5A || slave.master_acks !== 1 || slave.master_nacks !== 1 || slave.payload_writes !== 2) $fatal(1,"lectura consecutiva/ACK/NACK incorrectos");
        // Esclavo inexistente: NACK y STOP automatico.
        step=14; command(6'h01,7'h57,0,4'hD); bus_free;
        // Retencion externa de SCL durante STOP (Q1): el contador no avanza.
        step=15; command(6'h01,7'h50,0,4'h7);
        step=16;
        fork
            command(6'h02,7'h50,0,4'h5);
            begin
                wait(dut.state == 4'd8 && dut.phase == 2'd0);
                @(negedge clk); stretch_low=1;
                wait(dut.waiting_stretch && dut.phase == 2'd1);
                @(negedge clk); frozen_count=dut.presc_cnt; frozen_phase=dut.phase;
                repeat(400) @(negedge clk);
                if(dut.presc_cnt !== frozen_count || dut.phase !== frozen_phase || scl !== 0 || sda !== 0) $fatal(1,"STOP avanzo durante clock stretching");
                stretch_low=0;
            end
        join
        bus_free;
        step=17;
        @(negedge clk); cmd_bits=6'h20; cmd_strobe=1;
        @(negedge clk); cmd_strobe=0;
        if(status !== 4'h1 || rx_data !== 0) $fatal(1,"SW_RST"); bus_free;
        $display("PASS CORE: escritura, lectura consecutiva, repeated START, ACK/NACK, STOP, stretching y reset");
        $finish;
    end
    initial begin #20000000; $fatal(1,"TIMEOUT CORE step=%0d status=%h",step,status); end
endmodule
