`timescale 1ns / 1ps

module integracion_tb;
    reg clk = 0;
    reg resetn = 0;
`ifdef TEST_LITEX
    always #18.5185 clk = !clk; // 27 MHz
`else
    always #20 clk = !clk;     // 25 MHz
`endif

    wire [31:0] addr, wdata, rdata, ram_data, i2c_data;
    wire [3:0] wmask;
    wire rd;
    wire ram_sel = addr < 4096;
    wire i2c_sel;
    reg [31:0] diag = 0;
    wire diag_sel = addr == 32'h00000e04;
    reg eeprom_present = 0;
    tri1 scl, sda;
    wire read_busy, write_busy;

    assign rdata = i2c_sel ? i2c_data : diag_sel ? diag : ram_data;

    FemtoRV32 #(.ADDR_WIDTH(32)) cpu (
        .clk(clk), .reset(resetn), .mem_addr(addr), .mem_wdata(wdata),
        .mem_wmask(wmask), .mem_rdata(rdata), .mem_rstrb(rd),
        .mem_rbusy(read_busy), .mem_wbusy(write_busy), .interrupt_request(1'b0)
    );
    bram ram (
        .clk(clk), .mem_addr(addr), .mem_rdata(ram_data),
        .mem_rstrb(ram_sel && rd), .mem_wdata(wdata),
        .mem_wmask(wmask & {4{ram_sel}})
    );

`ifdef TEST_LITEX
    // Maestro adaptador de prueba para ejercer el interconector LiteX generado.
    reg wb_active = 0, wb_we = 0;
    reg [29:0] wb_adr = 0;
    reg [31:0] wb_dat_w = 0, held_read = 0;
    reg [3:0] wb_sel = 0;
    wire wb_ack, wb_err;
    wire [31:0] wb_dat_r;
    assign i2c_sel = addr[31:28] == 4'he;
    assign read_busy = wb_active && !wb_we;
    assign write_busy = wb_active && wb_we;
    assign i2c_data = held_read;

    i2c_litex_top u_litex_bus (
        .clk(clk), .reset(!resetn),
        .wb_adr(wb_adr), .wb_dat_w(wb_dat_w), .wb_dat_r(wb_dat_r),
        .wb_sel(wb_sel), .wb_we(wb_we), .wb_cyc(wb_active),
        .wb_stb(wb_active), .wb_ack(wb_ack), .wb_err(wb_err),
        .scl(scl), .sda(sda)
    );

    always @(posedge clk) begin
        if (resetn) begin
            if (wb_active) begin
                if (wb_err)
                    $fatal(1, "Error Wishbone en %h", {wb_adr, 2'b00});
                if (wb_ack) begin
                    if (!wb_we)
                        held_read <= wb_dat_r;
                    wb_active <= 1'b0;
                end
            end else if (i2c_sel && (rd || |wmask)) begin
                wb_adr <= addr[31:2];
                wb_dat_w <= wdata;
                wb_sel <= rd ? 4'hf : wmask;
                wb_we <= !rd;
                wb_active <= 1'b1;
            end
        end
    end
`else
    assign i2c_sel = addr[31:16] == 16'h0046;
    assign read_busy = 1'b0;
    assign write_busy = 1'b0;
    perip_i2c i2c (
        .clk(clk), .reset(!resetn), .cs(i2c_sel), .addr(addr[15:0]),
        .d_in(wdata), .rd(rd), .wr(|wmask), .wmask(wmask),
        .d_out(i2c_data), .scl(scl), .sda(sda)
    );
`endif

    ft24c256a_model eeprom (.present(eeprom_present), .scl(scl), .sda(sda));

    always @(posedge clk) begin
        if (resetn && wmask == 4'hf) begin
            if (diag_sel && wdata == 1) begin
                eeprom_present <= 1'b1;
                diag <= 2;
            end
            if (addr == 32'h00000e00 && wdata != 0) begin
                if (wdata !== 32'h600dc0de)
                    $fatal(1, "Fallo del firmware en línea %0d", wdata[15:0]);
                if ({eeprom.memory[16'h023f], eeprom.memory[16'h0240],
                     eeprom.memory[16'h0241], eeprom.memory[16'h0242]} !== 32'h484f4c41)
                    $fatal(1, "Contenido real del modelo");
                if (eeprom.committed_pages != 4 || eeprom.busy_nacks == 0 ||
                    eeprom.repeated_starts != 2 || eeprom.master_acks != 3 ||
                    eeprom.master_nacks != 2 || scl !== 1'b1 || sda !== 1'b1)
                    $fatal(1, "Protocolo incorrecto: commits=%0d NACK busy=%0d Sr=%0d ACK=%0d NACK final=%0d",
                           eeprom.committed_pages, eeprom.busy_nacks, eeprom.repeated_starts,
                           eeprom.master_acks, eeprom.master_nacks);
                $display("PASS integración: HOLA en 023F–0242, NACK de ausente y durante tWR, lecturas, MMIO y bus libre");
                $finish;
            end
        end
    end

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("integracion.vcd");
            $dumpvars(0, integracion_tb);
        end
        repeat (10) @(negedge clk);
        resetn = 1;
        #100000000;
        $fatal(1, "Tiempo de simulación agotado");
    end
endmodule
