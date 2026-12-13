ENTRY(boot)
SECTIONS {
 . = 0x80000400;
 .text : { *(.boot) *(.text*) }
 .rodata : { *(.rodata*) }
 .data : { *(.data*) *(.sdata*) }
 _gp = . + 0x7ff0;
 .bss : { *(.bss*) *(.sbss*) *(COMMON) }
 /DISCARD/ : { *(.MIPS.abiflags) *(.reginfo) *(.comment) *(.eh_frame*) }
}
