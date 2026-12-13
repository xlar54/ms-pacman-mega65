; Enhanced F018B copy list for full 28-bit address space. Must run from bank 0.
; Sources: MEGA65 register map and mega65-libc dmagic public interface.
dma_copy .macro src, dst, count
    .byte $0b,$80,((\src >> 20) & $ff),$81,((\dst >> 20) & $ff),$85,$01,$00
    .byte $00
    .word \count, (\src & $ffff)
    .byte ((\src >> 16) & $0f)
    .word (\dst & $ffff)
    .byte ((\dst >> 16) & $0f), $00
    .word 0
.endmacro

dma_run .macro job
    jsr dma_init
    #DMA_RUN \job
.endmacro
