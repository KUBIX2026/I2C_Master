`timescale 1ns/1ps
module kubix_i2c_tb;
    // 27 MHz nominal (redondeo a 1 ps).
    reg clk = 0;
    always #18.519 clk = ~clk;
    reg resetn = 0;
    wire [31:0] mem_addr, mem_wdata;
    reg [31:0] mem_rdata;
    wire [3:0] mem_wmask;
    wire rd;
    wire wr = |mem_wmask;
    reg [10:0] cs;
    wire [31:0] i2c_dout;
    tri1 sda, scl;
    // ROM de arranque en la ventana flash de KUBIX; modelo abstracto de latencia,
    // no es el MappedSPIFlash real ni representa sus ciclos exactos.
    localparam [31:0] ROM_BASE=32'h00820000;
    parameter integer FLASH_WAIT=32;
    reg [31:0] rom[0:16383];
    reg [31:0] ram[0:1023];
    reg [31:0] ram_dout=0, rom_dout=0;
    integer flash_wait_count=0;
    wire flash_sel = (mem_addr >= ROM_BASE && mem_addr < ROM_BASE+65536);
    wire ram_sel = (mem_addr < 4096);
    wire flash_busy = flash_wait_count != 0;
    integer i;
    integer mmio_reads=0, mmio_writes=0;
    reg saw_ack=0, saw_nack=0, saw_stop=0;
    reg [31:0] result_signature=0, test_step=0, result_code=0;
    reg [31:0] result_prescaler=0, result_device=0, result_a5=0, result_5a=0;
    reg [31:0] result_block=0, result_nack=0, result_final=0;

    FemtoRV32 #(.RESET_ADDR(ROM_BASE)) cpu (
        .clk(clk), .reset(resetn), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_rdata(mem_rdata), .mem_wmask(mem_wmask),
        .mem_rstrb(rd), .mem_rbusy(flash_busy), .mem_wbusy(1'b0),
        .interrupt_request(1'b0)
    );
    // Reproduce los puntos de integración I2C del SOC.v grupal, no todo el SoC.
    always @* begin
        case (mem_addr[31:16])
            16'h0045: cs=11'b00000001000;
            16'h0000: cs=11'b00000000001;
            default: cs=0;
        endcase
    end
    always @* begin
        if (flash_sel) mem_rdata=rom_dout;
        else case (cs)
            11'b00000001000: mem_rdata=i2c_dout;
            11'b00000000001: mem_rdata=ram_dout;
            default: mem_rdata=0;
        endcase
    end
    perip_i2c dut(.clk(clk), .reset(!resetn), .cs(cs[3]),
        .addr(mem_addr[15:0]), .d_in(mem_wdata), .rd(rd), .wr(wr),
        .wmask(mem_wmask), .d_out(i2c_dout), .scl(scl), .sda(sda));
    eeprom_model slave(.scl(scl), .sda(sda));

    always @(posedge clk) begin
        if (!resetn) begin
            flash_wait_count <= 0;
            rom_dout <= 0;
        end else if (flash_sel && rd && !flash_busy) begin
            rom_dout <= rom[(mem_addr-ROM_BASE)>>2];
            flash_wait_count <= FLASH_WAIT;
        end else if (flash_busy) flash_wait_count <= flash_wait_count-1;
        if (ram_sel) begin
            if (rd) ram_dout <= ram[mem_addr[11:2]];
            if (mem_wmask[0]) ram[mem_addr[11:2]][7:0] <= mem_wdata[7:0];
            if (mem_wmask[1]) ram[mem_addr[11:2]][15:8] <= mem_wdata[15:8];
            if (mem_wmask[2]) ram[mem_addr[11:2]][23:16] <= mem_wdata[23:16];
            if (mem_wmask[3]) ram[mem_addr[11:2]][31:24] <= mem_wdata[31:24];
        end
        if (resetn && cs[3]) begin
            if (rd) mmio_reads <= mmio_reads+1;
            if (wr) mmio_writes <= mmio_writes+1;
        end
        if (resetn) begin
            if (dut.u_peripheral.status == 4'h7) saw_ack <= 1;
            if (dut.u_peripheral.status == 4'hd) saw_nack <= 1;
            if (dut.u_peripheral.status == 4'h5) saw_stop <= 1;
        end
        // Monitor pasivo de los resultados escritos por el firmware en RAM.
        if (resetn && mem_wmask == 4'hf) case(mem_addr)
            32'hE00: result_signature <= mem_wdata;
            32'hE04: test_step <= mem_wdata;
            32'hE08: result_code <= mem_wdata;
            32'hE0C: result_prescaler <= mem_wdata;
            32'hE10: result_device <= mem_wdata;
            32'hE14: result_a5 <= mem_wdata;
            32'hE18: result_5a <= mem_wdata;
            32'hE1C: result_block <= mem_wdata;
            32'hE20: result_nack <= mem_wdata;
            32'hE24: result_final <= mem_wdata;
            default: ;
        endcase
    end
    initial begin
        for(i=0;i<1024;i=i+1) ram[i]=0;
        $readmemh("build/firmware.hex",rom);
        $dumpfile("build/kubix_i2c.vcd");
        // No volcar las matrices ROM, RAM, EEPROM ni el reloj de 27 MHz completo.
        // El tick y phase permiten inspeccionar la temporización I2C sin un VCD gigante.
        $dumpvars(0,sda,scl,resetn,mem_addr,mem_wdata,mem_wmask,mem_rdata,rd,wr,cs,i2c_dout,flash_busy);
        $dumpvars(0,mmio_reads,mmio_writes,test_step,result_code,result_signature,result_prescaler,result_device,result_a5,result_5a,result_block,result_nack,result_final,saw_ack,saw_nack,saw_stop);
        $dumpvars(0,dut.valid_read,dut.valid_write,dut.u_peripheral.cmd_strobe,dut.u_peripheral.cmd_bits,dut.u_peripheral.slave_addr,dut.u_peripheral.tx_data,dut.u_peripheral.rx_data,dut.u_peripheral.prescaler,dut.u_peripheral.status);
        $dumpvars(0,dut.u_peripheral.u_core.state,dut.u_peripheral.u_core.phase,dut.u_peripheral.u_core.tick_4x,dut.u_peripheral.u_core.bit_cnt,dut.u_peripheral.u_core.shift_reg,dut.u_peripheral.u_core.rx_shift,dut.u_peripheral.u_core.ready,dut.u_peripheral.u_core.done,dut.u_peripheral.u_core.bus_hold,dut.u_peripheral.u_core.ack_err,dut.u_peripheral.u_core.scl_oe_n,dut.u_peripheral.u_core.sda_oe_n,dut.u_peripheral.u_core.waiting_stretch);
        $dumpvars(0,cpu.PC,cpu.state,slave.state,slave.reg_ptr,slave.payload_writes,slave.slave_nacks,slave.master_acks,slave.master_nacks,slave.starts,slave.stops,slave.sda_drive_low);
        repeat(10) @(negedge clk);
        resetn=1;
        wait(result_signature == 32'h600D600D || result_signature[31:20] == 12'hBAD);
        repeat(5) @(negedge clk);
        $display("RESULT signature=%08h step=%0d rc=%0d prescaler=%0d device=%02h A5=%02h 5A=%02h block=%04h NACK=%02h FINAL=%02h",result_signature,test_step,$signed(result_code),result_prescaler,result_device,result_a5,result_5a,result_block,result_nack,result_final);
        $display("MMIO reads=%0d writes=%0d payload_writes=%0d slave_nacks=%0d master_acks=%0d master_nacks=%0d SDA=%b SCL=%b",mmio_reads,mmio_writes,slave.payload_writes,slave.slave_nacks,slave.master_acks,slave.master_nacks,sda,scl);
        if(result_signature !== 32'h600D600D || test_step !== 19 || result_code !== 0 || result_prescaler !== 269 || result_device !== 32'h50 || result_a5 !== 32'hA5 || result_5a !== 32'h5A || result_block !== 32'h484F || result_nack !== 32'hD || result_final !== 32'h5 || !saw_ack || !saw_nack || !saw_stop || slave.mem[16'h0123] !== 8'h5A || slave.mem[16'h023f] !== 8'h48 || slave.mem[16'h0240] !== 8'h4F || slave.payload_writes !== 4 || slave.master_acks < 1 || slave.master_nacks < 3 || sda !== 1'b1 || scl !== 1'b1 || mmio_reads == 0 || mmio_writes == 0)
            $fatal(1,"FAIL KUBIX I2C: revisar firma/paso/RC y ondas");
        $display("PASS KUBIX I2C: CPU + driver original + MMIO + EEPROM + ACK/NACK + lectura consecutiva");
        $finish;
    end
    initial begin
        #100000000; // 100 ms de tiempo simulado
        $fatal(1,"TIMEOUT global; paso=%0d PC=%h signature=%h rc=%0d",test_step,cpu.PC,result_signature,$signed(result_code));
    end
endmodule
