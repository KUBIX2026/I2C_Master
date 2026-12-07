`timescale 1ns / 1ps

// ============================================================================
// Modelo Conductual de Esclavo I2C (simula DS3231SN en dirección 0x68)
// ============================================================================
module i2c_slave_model #(
    parameter [6:0] SLAVE_ADDR = 7'h68
)(
    inout wire scl,
    inout wire sda
);
    localparam [2:0]
        S_IDLE     = 3'd0,
        S_ADDR     = 3'd1,
        S_ADDR_ACK = 3'd2,
        S_RX_DATA  = 3'd3,
        S_RX_ACK   = 3'd4,
        S_TX_DATA  = 3'd5,
        S_TX_ACK   = 3'd6;

    reg [2:0] state;
    reg [2:0] bit_idx;
    reg [7:0] shift_in;
    reg [7:0] shift_out;
    reg [7:0] reg_ptr;
    reg [7:0] mem [0:255];
    reg       rw_mode;
    reg       got_reg_ptr;
    reg       byte_sampled;
    reg       sda_drive_low;
    integer   i;

    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    initial begin
        state         = S_IDLE;
        bit_idx       = 3'd7;
        sda_drive_low = 1'b0;
        byte_sampled  = 1'b0;
        got_reg_ptr   = 1'b0;
        reg_ptr       = 8'h00;
        for (i = 0; i < 256; i = i + 1) mem[i] = 8'h00;
        mem[8'h00] = 8'h45; // Segundos simulados: 45s
        mem[8'h11] = 8'h19; // Temperatura simulada: 25°C
    end

    // Detección de START y Repeated START (SDA cae con SCL=1)
    always @(negedge sda) begin
        if (scl === 1'b1) begin
            bit_idx      = 3'd7;
            byte_sampled = 1'b0;
            state        = S_ADDR;
        end
    end

    // Detección de STOP (SDA sube con SCL=1)
    always @(posedge sda) begin
        if (scl === 1'b1) begin
            sda_drive_low = 1'b0;
            byte_sampled  = 1'b0;
            got_reg_ptr   = 1'b0;
            state         = S_IDLE;
        end
    end

    // Muestreo en flanco de subida de SCL
    always @(posedge scl) begin
        case (state)
            S_ADDR, S_RX_DATA: begin
                shift_in = {shift_in[6:0], sda};
                if (bit_idx == 3'd0)
                    byte_sampled = 1'b1;
                else
                    bit_idx = bit_idx - 3'd1;
            end
            S_TX_ACK: begin
                if (sda === 1'b1) // Master envió NACK
                    state = S_IDLE;
            end
            default: ;
        endcase
    end

    // Conmutación de salidas en flanco de bajada de SCL
    always @(negedge scl) begin
        case (state)
            S_ADDR: begin
                if (byte_sampled) begin
                    byte_sampled = 1'b0;
                    if (shift_in[7:1] == SLAVE_ADDR) begin
                        rw_mode = shift_in[0];
                        #100 sda_drive_low = 1'b1; // Envía ACK (0)
                        state = S_ADDR_ACK;
                    end else begin
                        #100 sda_drive_low = 1'b0; // Dirección no coincide -> NACK
                        state = S_IDLE;
                    end
                end
            end

            S_ADDR_ACK: begin
                if (rw_mode == 1'b0) begin
                    #100 sda_drive_low = 1'b0; // Suelta SDA para recibir byte
                    bit_idx = 3'd7;
                    state   = S_RX_DATA;
                end else begin
                    shift_out = mem[reg_ptr];
                    bit_idx   = 3'd7;
                    #100 sda_drive_low = ~shift_out[7];
                    state     = S_TX_DATA;
                end
            end

            S_RX_DATA: begin
                if (byte_sampled) begin
                    byte_sampled = 1'b0;
                    if (!got_reg_ptr) begin
                        reg_ptr     = shift_in;
                        got_reg_ptr = 1'b1;
                    end else begin
                        mem[reg_ptr] = shift_in;
                        reg_ptr      = reg_ptr + 8'd1;
                    end
                    #100 sda_drive_low = 1'b1; // Envía ACK (0)
                    state = S_RX_ACK;
                end
            end

            S_RX_ACK: begin
                #100 sda_drive_low = 1'b0;
                bit_idx = 3'd7;
                state   = S_RX_DATA;
            end

            S_TX_DATA: begin
                if (bit_idx == 3'd0) begin
                    #100 sda_drive_low = 1'b0; // Libera SDA para ACK/NACK del Maestro
                    state = S_TX_ACK;
                end else begin
                    shift_out = {shift_out[6:0], 1'b0};
                    bit_idx   = bit_idx - 3'd1;
                    #100 sda_drive_low = ~shift_out[7];
                end
            end

            S_TX_ACK: begin
                if (state == S_TX_ACK) begin // Master envió ACK (0): continúa lectura
                    reg_ptr   = reg_ptr + 8'd1;
                    shift_out = mem[reg_ptr];
                    bit_idx   = 3'd7;
                    #100 sda_drive_low = ~shift_out[7];
                    state     = S_TX_DATA;
                end
            end

            default: ;
        endcase
    end
endmodule

// ============================================================================
// Testbench Principal del Maestro I2C
// ============================================================================
module i2c_master_TB;

    reg         clk;
    reg         rst;
    reg         cs;
    reg  [31:0] addr;
    reg  [31:0] d_in;
    reg  [3:0]  wmask;
    reg         rd;
    wire [31:0] d_out;

    // tri1 modela las resistencias físicas pull-up a 3.3V del bus I2C
    tri1 scl;
    tri1 sda;

    reg [31:0] rdata_tmp;

    // Reloj de 25 MHz (período = 40 ns)
    initial clk = 1'b0;
    always #20 clk = ~clk;

    peripheral_i2c dut (
        .clk  (clk),
        .rst  (rst),
        .cs   (cs),
        .addr (addr),
        .d_in (d_in),
        .wmask(wmask),
        .rd   (rd),
        .d_out(d_out),
        .scl  (scl),
        .sda  (sda)
    );

    i2c_slave_model #(.SLAVE_ADDR(7'h68)) u_slave (
        .scl(scl),
        .sda(sda)
    );

    // Tareas auxiliares de bus CPU
    task bus_write(input [31:0] a, input [31:0] data);
        begin
            @(posedge clk);
            cs <= 1'b1; addr <= a; d_in <= data; wmask <= 4'hF; rd <= 1'b0;
            @(posedge clk);
            cs <= 1'b0; wmask <= 4'h0;
        end
    endtask

    task bus_read(input [31:0] a, output [31:0] data);
        begin
            @(posedge clk);
            cs <= 1'b1; addr <= a; wmask <= 4'h0; rd <= 1'b1;
            #1 data = d_out;
            @(posedge clk);
            cs <= 1'b0; rd <= 1'b0;
        end
    endtask

    task wait_i2c_ready(output [31:0] st);
        begin
            repeat (5) @(posedge clk);
            bus_read(32'h04, st);
            while (st[0] == 1'b0) begin
                repeat (10) @(posedge clk);
                bus_read(32'h04, st);
            end
        end
    endtask

    initial begin
        $dumpfile("i2c_master_TB.vcd");
        $dumpvars(0, i2c_master_TB);

        rst = 1'b1; cs = 1'b0; addr = 32'd0; d_in = 32'd0; wmask = 4'd0; rd = 1'b0;
        repeat (10) @(posedge clk);
        rst = 1'b0;

        // 1. Configurar prescaler = 62 (~100 kHz @ 25 MHz)
        bus_write(32'h0C, 32'd62);

        // 2. Prueba 1: Sondear esclavo existente (0x68) -> debe responder ACK (STATUS = 0x05)
        $display("=== TEST 1: Probe esclavo 0x68 (esperado ACK -> STATUS 0x05) ===");
        bus_write(32'h00, (32'h68 << 8) | 32'h01); // START + 0x68 + W
        wait_i2c_ready(rdata_tmp);
        $display("STATUS tras START 0x68 = 0x%02h", rdata_tmp[7:0]);
        bus_write(32'h00, 32'h02); // STOP
        wait_i2c_ready(rdata_tmp);

        // 3. Prueba 2: Sondear esclavo inexistente (0x50) -> debe responder NACK (STATUS = 0x0D)
        $display("=== TEST 2: Probe esclavo inexistente 0x50 (esperado NACK -> STATUS 0x0D) ===");
        bus_write(32'h00, (32'h50 << 8) | 32'h01); // START + 0x50 + W
        wait_i2c_ready(rdata_tmp);
        $display("STATUS tras START 0x50 = 0x%02h", rdata_tmp[7:0]);

        // 4. Prueba 3: Escribir 0x25 en registro 0x07 y leerlo con Repeated START
        $display("=== TEST 3: Escritura 0x25 en reg 0x07 y Lectura Combinada ===");
        bus_write(32'h00, (32'h68 << 8) | 32'h01); // START + 0x68 + W
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h08, 32'h07);                 // Reg ptr = 0x07
        bus_write(32'h00, 32'h04);                 // WRITE
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h08, 32'h25);                 // Dato = 0x25
        bus_write(32'h00, 32'h04);                 // WRITE
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h00, 32'h02);                 // STOP
        wait_i2c_ready(rdata_tmp);

        // Lectura combinada: START + 0x68(W) + 0x07 + Repeated START + 0x68(R) + READ|STOP
        bus_write(32'h00, (32'h68 << 8) | 32'h01); // START + 0x68 + W
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h08, 32'h07);                 // Reg ptr = 0x07
        bus_write(32'h00, 32'h04);                 // WRITE
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h00, (32'h68 << 8) | 32'h11); // Repeated START + 0x68 + R (bit 4=1, bit 0=1)
        wait_i2c_ready(rdata_tmp);
        bus_write(32'h00, 32'h0A);                 // READ (bit 3) | STOP (bit 1)
        wait_i2c_ready(rdata_tmp);
        bus_read(32'h08, rdata_tmp);
        $display("Dato leido de reg 0x07 = 0x%02h (esperado 0x25)", rdata_tmp[7:0]);

        if (rdata_tmp[7:0] == 8'h25)
            $display(">>> SIMULACION EXITOSA: Protocolo I2C Master verificado! <<<");
        else
            $display(">>> ERROR en lectura de registro <<<");

        #5000;
        $finish;
    end

endmodule