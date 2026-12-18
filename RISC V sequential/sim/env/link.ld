OUTPUT_ARCH(riscv)
ENTRY(_start)

SECTIONS
{
  . = 0x0;
  .text.init : { *(.text.init) }
  .text      : { *(.text*) }
  .data      : { *(.data*) *(.sdata*) *(.rodata*) *(.srodata*) }
  .bss       : { *(.bss*) *(.sbss*) *(COMMON) }
  _end = .;
  ASSERT(_end <= 0xFFC, "test image overlaps TOHOST (0xFFC)")
}
