`timescale 1ns / 1ps

// Adaptador Wishbone clásico de 32 bits. wb_adr se expresa en palabras.
// LiteX decodifica la región; estos 14 bits son el offset dentro de 64 KiB.
module i2c_wishbone (
    input  wire        clk,
    input  wire        reset,
    input  wire [13:0] wb_adr,
    input  wire [31:0] wb_dat_w,
    output wire [31:0] wb_dat_r,
    input  wire [3:0]  wb_sel,
    input  wire        wb_cyc,
    input  wire        wb_stb,
    input  wire        wb_we,
    output wire        wb_ack,
    inout  wire        scl,
    inout  wire        sda
);
    reg ack;
    wire request = wb_cyc && wb_stb;
    wire accept = request && !ack && !reset;

    // perip_i2c registra d_out en el mismo flanco en el que se registra ACK.
    // Al ciclo siguiente ACK termina la transferencia sin repetir el strobe.
    always @(posedge clk) begin
        if (reset)
            ack <= 1'b0;
        else
            ack <= accept;
    end
    assign wb_ack = request && ack;

    perip_i2c u_i2c (
        .clk(clk), .reset(reset), .cs(accept),
        .addr({wb_adr, 2'b00}), .d_in(wb_dat_w),
        .rd(!wb_we), .wr(wb_we), .wmask(wb_sel), .d_out(wb_dat_r),
        .scl(scl), .sda(sda)
    );
endmodule
