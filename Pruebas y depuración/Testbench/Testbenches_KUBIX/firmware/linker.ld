ENTRY(_start)
MEMORY { ROM (rx) : ORIGIN = 0x00820000, LENGTH = 64K }
SECTIONS {
 .text : { KEEP(*(.text.start)) *(.text*) *(.rodata*) *(.srodata*) } > ROM
 .data : { *(.data*) *(.sdata*) } > ROM
 .bss (NOLOAD) : { *(.bss*) *(.sbss*) *(COMMON) } > ROM
 ASSERT(SIZEOF(.data) == 0, "No se admite .data en esta prueba")
 ASSERT(SIZEOF(.bss) == 0, "No se admite .bss en esta prueba")
 /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }
}
