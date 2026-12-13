; Original title art in native VIC-IV FCM. No C64 executable in the disk.
title_start:
    lda #0
    sta attract_page
    sta attract_clock
    sta attract_seconds
    jsr title_show
    jsr read_input             ; require a fresh fire press after initials entry
    jsr key_flush
    jmp title_loop
title_show:
    jsr sound_mute
    lda #0
    sta SPR_ENABLE
    sta dbg_klen
    sta dbg_kpos
    sta dbg_joy
    lda #$ff
    sta CIA1_DDRA
    sta CIA1_PRA
    lda #0
    sta CIA1_DDRB
    #dma_run copy_title_tiles
    #dma_run copy_title_map
    #dma_run copy_title_digits
    ldx #0
title_palette_loop:
    lda title_palette,x
    sta $d100,x
    lda title_palette+$100,x
    sta $d200,x
    lda title_palette+$200,x
    sta $d300,x
    inx
    bne title_palette_loop
    jsr title_marquee_init
    lda #$a5
    sta $3fe0
    jsr title_draw_options
    rts
title_loop:
    jsr next_frame
    jsr read_input
    lda joy_new
    and #JOY_FIRE
    bne launch_game
    jsr attract_frame
    jsr title_marquee_frame
    jsr key_get
    cmp #K_F1
    beq launch_game
    cmp #K_F5
    beq title_next_level
    cmp #K_F3
    beq title_toggle_players
    bra title_loop
launch_game:
    jmp game_start


title_next_level:
    inc title_level
    lda title_level
    cmp #7
    bcc title_update
    lda #0
    sta title_level
    bra title_update
title_toggle_players:
    lda title_players
    eor #3
    sta title_players
title_update:
    lda attract_page
    beq +
    jsr hs_options
    bra title_loop
+
    jsr title_draw_options
    bra title_loop

title_draw_options:
    ; Small digit overlays are a separate atlas, rendered in the original menu palette.
    ldy #18
    jsr screen_row
    ldz #12
    ; $43000 / 64 = $10c0.
    lda title_players
    clc
    adc #$c0
    sta [ptr2],z
    inz
    lda #$10
    sta [ptr2],z
    ldy #20
    jsr screen_row
    ldz #30
    lda title_level
    clc
    adc #$c1
    sta [ptr2],z
    inz
    lda #$10
    sta [ptr2],z
    rts

copy_title_digits: #dma_copy title_digits,$43000,title_digits_end-title_digits
title_digits: .binary "gen/game/title-digits.bin"
title_digits_end:
title_level: .byte 0
title_players: .byte 1
