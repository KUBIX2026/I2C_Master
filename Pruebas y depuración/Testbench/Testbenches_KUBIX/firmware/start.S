.section .text.start,"ax",@progbits
.global _start
_start:
    li sp, 0x1000
    call test_main
1:  j 1b
