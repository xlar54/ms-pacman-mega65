;=======================================================================================
; Project base-page variables, after the library's (lib/zp.asm). Keep below $90 if the
; program loads files with the KERNAL at boot.
;=======================================================================================
        .virtual LIB_ZP_END
game_wallptr: .word ?
fruit_ptr: .word ?
act_ptr: .dword ?
intro_ptr: .word ?
zp_end:
        .endv
        .cerror zp_end > $90, "base page variables overflow into KERNAL space"
