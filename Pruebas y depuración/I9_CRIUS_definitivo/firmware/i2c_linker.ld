/* I4: 4 KiB reales, 64 B de diagnostico y pila de 448 B. */
ENTRY(_start)
RESULT = 0x00000e00;
MEMORY { BRAM (rwx) : ORIGIN = 0, LENGTH = 0xe00 }
SECTIONS {
    .text : { KEEP(*(.text.start)) *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) } > BRAM
    .data : { . = ALIGN(4); *(.data .data.* .sdata .sdata.*) } > BRAM
    .bss (NOLOAD) : { . = ALIGN(4); __bss_start = .; *(.bss .bss.* .sbss .sbss.*) *(COMMON) . = ALIGN(4); __bss_end = .; } > BRAM
    ASSERT(__bss_end <= 0xe00, "I4: firmware invade resultados")
    /DISCARD/ : { *(.comment) *(.riscv.attributes) *(.eh_frame*) }
}
