`timescale 1ns / 1ps

// ============================================================================
// Modelo conductual AT24C256, adaptado del banco I9; dirección 0x50.
// ============================================================================
module eeprom_model #(
    parameter [6:0] SLAVE_ADDR = 7'h50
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
    reg [15:0] reg_ptr;
    reg [7:0] mem [0:32767];
    reg       rw_mode;
    reg [1:0] got_reg_ptr;
    reg       byte_sampled;
    reg       sda_drive_low;
    integer   i;
    integer payload_writes=0;
    integer last_commit=0;
    integer slave_nacks=0;
    integer master_acks=0;
    integer master_nacks=0;
    integer starts=0;
    integer stops=0;
    time busy_until=0;
    // Modelo simplificado de ciclo de escritura, 300 us, no certifica tWR real.
    parameter integer WRITE_BUSY_NS=300000;

    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    initial begin
        state         = S_IDLE;
        bit_idx       = 3'd7;
        sda_drive_low = 1'b0;
        byte_sampled  = 1'b0;
        got_reg_ptr   = 0;
        reg_ptr       = 8'h00;
        for (i = 0; i < 32768; i = i + 1) mem[i] = 8'h00;

    end

    // Detección de START y Repeated START (SDA cae con SCL=1)
    always @(negedge sda) begin
        if (scl === 1'b1) begin
            starts = starts + 1;
            bit_idx      = 3'd7;
            byte_sampled = 1'b0;
            state        = S_ADDR;
        end
    end

    // Detección de STOP (SDA sube con SCL=1)
    always @(posedge sda) begin
        if (scl === 1'b1) begin
            stops = stops + 1;
            if (payload_writes != last_commit) begin
                busy_until = $time + WRITE_BUSY_NS;
                last_commit = payload_writes;
            end
            sda_drive_low = 1'b0;
            byte_sampled  = 1'b0;
            got_reg_ptr   = 0;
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
                if (sda === 1'b1) begin
                    master_nacks = master_nacks + 1;
                    state = S_IDLE;
                end else if (sda === 1'b0) master_acks = master_acks + 1;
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
                    if (shift_in[7:1] == SLAVE_ADDR && $time >= busy_until) begin
                        rw_mode = shift_in[0];
                        #100 sda_drive_low = 1'b1; // Envía ACK (0)
                        state = S_ADDR_ACK;
                    end else begin
                        slave_nacks = slave_nacks + 1;
                        #100 sda_drive_low = 1'b0; // Ausente u ocupado -> NACK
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
                    if (got_reg_ptr==0) begin
                        reg_ptr[15:8] = shift_in;
                        got_reg_ptr = 1;
                    end else if(got_reg_ptr==1) begin
                        reg_ptr[7:0] = shift_in;
                        got_reg_ptr = 2;
                    end else begin
                        mem[reg_ptr] = shift_in;
                        payload_writes=payload_writes+1;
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

