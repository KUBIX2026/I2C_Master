`timescale 1ns / 1ps

// Modelo de simulación: dirección de 15 bits, escritura paginada y NACK durante tWR.
module ft24c256a_model #(
    parameter [6:0] SLAVE_ADDR = 7'h50,
    parameter integer WRITE_NS = 5000000
) (
    input wire present,
    inout wire scl,
    inout wire sda
);
    localparam IDLE = 0, ADDRESS = 1, ADDRESS_ACK = 2, WRITE_DATA = 3,
               WRITE_ACK = 4, READ_DATA = 5, READ_ACK = 6, IGNORE = 7;
    reg [7:0] memory [0:32767];
    reg [7:0] page [0:63];
    reg [63:0] page_mask = 0;
    reg [14:0] pointer = 0;
    reg [7:0] rx_shift, tx_byte;
    reg [6:0] addr_high;
    reg sda_low = 0, byte_ready = 0, rw = 0, master_ack = 0;
    integer state = IDLE, bit_index = 0, addr_bytes = 0;
    integer committed_pages = 0, busy_nacks = 0, repeated_starts = 0;
    integer master_acks = 0, master_nacks = 0;
    integer n;
    time busy_until = 0;

    assign sda = present && sda_low ? 1'b0 : 1'bz;
    initial for (n = 0; n < 32768; n = n + 1) memory[n] = 8'hff;

    always @(negedge sda) begin
        if (scl === 1'b1) begin
            if (state != IDLE)
                repeated_starts = repeated_starts + 1;
            state = ADDRESS;
            bit_index = 0;
            byte_ready = 0;
            addr_bytes = 0;
            page_mask = 0;
        end
    end

    always @(posedge sda) begin
        if (scl === 1'b1) begin
            if (page_mask != 0) begin
                for (integer offset = 0; offset < 64; offset = offset + 1)
                    if (page_mask[offset])
                        memory[{pointer[14:6], offset[5:0]}] = page[offset];
                busy_until = $time + WRITE_NS;
                committed_pages = committed_pages + 1;
            end
            page_mask = 0;
            state = IDLE;
            sda_low <= 1'b0;
        end
    end

    always @(posedge scl) begin
        case (state)
            ADDRESS, WRITE_DATA: begin
                rx_shift = {rx_shift[6:0], sda};
                if (bit_index == 7)
                    byte_ready = 1;
                else
                    bit_index = bit_index + 1;
            end
            READ_ACK: begin
                master_ack = (sda === 1'b0);
                if (master_ack)
                    master_acks = master_acks + 1;
                else
                    master_nacks = master_nacks + 1;
            end
            default: ;
        endcase
    end

    always @(negedge scl) begin
        case (state)
            ADDRESS: if (byte_ready) begin
                byte_ready = 0;
                if (present && rx_shift[7:1] == SLAVE_ADDR && $time >= busy_until) begin
                    rw = rx_shift[0];
                    sda_low <= #100 1'b1;
                    state = ADDRESS_ACK;
                end else begin
                    if (present && rx_shift[7:1] == SLAVE_ADDR)
                        busy_nacks = busy_nacks + 1;
                    state = IGNORE;
                end
            end

            ADDRESS_ACK: begin
                bit_index = 0;
                if (rw) begin
                    tx_byte = memory[pointer];
                    sda_low <= #100 !tx_byte[7];
                    state = READ_DATA;
                end else begin
                    sda_low <= #100 1'b0;
                    state = WRITE_DATA;
                end
            end

            WRITE_DATA: if (byte_ready) begin
                byte_ready = 0;
                if (addr_bytes == 0) begin
                    addr_high = rx_shift[6:0];
                    addr_bytes = 1;
                end else if (addr_bytes == 1) begin
                    pointer = {addr_high, rx_shift};
                    addr_bytes = 2;
                end else begin
                    page[pointer[5:0]] = rx_shift;
                    page_mask[pointer[5:0]] = 1;
                    pointer[5:0] = pointer[5:0] + 6'd1;
                end
                sda_low <= #100 1'b1;
                state = WRITE_ACK;
            end

            WRITE_ACK: begin
                sda_low <= #100 1'b0;
                bit_index = 0;
                state = WRITE_DATA;
            end

            READ_DATA: begin
                if (bit_index == 7) begin
                    sda_low <= #100 1'b0;
                    state = READ_ACK;
                end else begin
                    bit_index = bit_index + 1;
                    sda_low <= #100 !tx_byte[7 - bit_index];
                end
            end

            READ_ACK: begin
                pointer = pointer + 15'd1;
                if (master_ack) begin
                    bit_index = 0;
                    tx_byte = memory[pointer];
                    sda_low <= #100 !tx_byte[7];
                    state = READ_DATA;
                end else begin
                    state = IGNORE;
                end
            end

            default: ;
        endcase
    end
endmodule
