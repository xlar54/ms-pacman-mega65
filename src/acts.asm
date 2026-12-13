; Native playback of the three original Atarisoft act sequences.
; The D81 asset contains display commands and SID register events, not C64 code.
ACT_BANK = $50000
ACT_SPRITE_RAM = $16000
ACT_TILE_RAM = $42000
ACT_TILE_ID = ACT_TILE_RAM/64

act_load_asset:
    lda #0
    sta act_loaded
    sta ld_dest
    sta ld_dest+1
    lda #5
    sta ld_dest+2
    lda #4
    ldx #<act_file
    ldy #>act_file
    jsr load_file
    bcs +
    lda ld_end
    cmp #<ACT_ASSET_BYTES
    bne +
    lda ld_end+1
    cmp #>ACT_ASSET_BYTES
    bne +
    inc act_loaded
+   rts
act_file: .byte $41,$43,$54,$53 ; ACTS

act_after_clear:
    lda act_loaded
    beq act_skip
    ldx game_stage
    cpx #stage_count
    bcs act_skip
    lda act_stage_index,x
    bmi act_skip
    pha
    lda act_stage_bit,x
    ldy player_index
    tax
    and act_seen,y
    bne act_skip_saved
    txa
    ora act_seen,y
    sta act_seen,y
    pla
    jmp act_play
act_skip_saved:
    pla
act_skip:
    rts

act_play:
    sta act_number
    jsr sound_mute
    jsr fruit_hide
    jsr hws_init
    jsr clear_board_screen
    lda #6
    sta SPR_MC1
    lda #1
    sta SPR_MC2
    #dma_run copy_act_sprites
    #dma_run copy_act_tiles
    lda #0
    sta act_ptr
    sta act_ptr+1
    sta act_ptr+3
    sta act_phase
    lda #5
    sta act_ptr+2
    ldz #0
    lda [act_ptr],z
    cmp #$41
    bne act_stop
    lda act_number
    asl
    asl
    clc
    adc #4
    taz
    lda [act_ptr],z
    tax
    inz
    lda [act_ptr],z
    tay
    inz
    lda [act_ptr],z
    sta act_left
    inz
    lda [act_ptr],z
    sta act_left+1
    stx act_ptr
    sty act_ptr+1
    lda #$ff
    sta act_label_state
act_tick:
    jsr next_frame
    jsr key_get
    cmp #K_STOP
    beq act_stop
    cmp #K_ESC
    beq act_stop
    bit $d06f
    bpl +
    inc act_phase
    lda act_phase
    cmp #6
    bcc +
    lda #0
    sta act_phase
    bra act_tick
+   jsr act_frame
    lda act_left
    bne +
    dec act_left+1
+   dec act_left
    lda act_left
    ora act_left+1
    bne act_tick
act_stop:
    jsr sound_mute
    jsr hws_init
    lda #$1e
    sta SPR_MC
    lda #6
    sta SPR_MC1
    lda #1
    sta SPR_MC2
    lda #15
    sta SID1+$18
    rts

act_read:
    ldz #0
    lda [act_ptr],z
    inc act_ptr
    bne +
    inc act_ptr+1
+   rts

act_frame:
    jsr act_read
    sta act_changes
    jsr act_read
    cmp act_label_state
    beq +
    sta act_label_state
    jsr act_draw_labels
+   jsr act_read
    sta act_sound_count
    ldx #0
act_slot_loop:
    stx act_slot
    lsr act_changes
    bcc act_next_slot
    jsr act_read
    sec
    sbc #24
    sta hws_x
    lda #0
    sbc #0
    sta hws_x+1
    jsr act_read
    sec
    sbc #50
    sta hws_y
    lda #0
    sbc #0
    sta hws_y+1
    jsr act_read
    pha
    and #127
    sta act_shape
    pla
    bpl +
    inc hws_x+1
+   jsr act_read
    sta act_attributes
    lda act_shape
    cmp #127
    beq act_hide_slot
    jsr hws_place
    ldx act_slot
    lda act_attributes
    and #15
    jsr hws_colour

    lda l_hws_bit,x
    sta act_bit
    eor #$ff
    sta act_inv
    ldy #3
act_attr_loop:
    asl act_attributes
    ldx act_registers,y
    lda $d000,x
    bcc +
    ora act_bit
    bra ++
+   and act_inv
+   sta $d000,x
    dey
    bpl act_attr_loop

    lda act_shape
    lsr
    lsr
    clc
    adc #$60
    tay
    lda act_shape
    asl
    asl
    asl
    asl
    asl
    asl
    ldz #1
    ldx act_slot
    jsr hws_shape_far
    ldx act_slot
    jsr hws_on
    bra act_next_slot
act_hide_slot:
    jsr hws_off
act_next_slot:
    ldx act_slot
    inx
    cpx #8
    beq act_audio
    jmp act_slot_loop
act_audio:
    lda act_sound_count
    beq +
    jsr act_read
    tax
    jsr act_read
    sta SID1,x
    dec act_sound_count
    bra act_audio
+   rts

act_draw_labels:
    ldy #10
    jsr screen_row
    ldx act_number
    lda act_label_offset,x
    tax
    ldz #26
    lda act_label_state
    and #1
    beq +
    lda act_labels,x
+   clc
    adc #<ACT_TILE_ID
    sta [ptr2],z
    inz
    lda #>ACT_TILE_ID
    sta [ptr2],z
    ldz #36
    inx
    ldy #9
-   lda act_label_state
    and #2
    beq +
    lda act_labels,x
+   clc
    adc #<ACT_TILE_ID
    sta [ptr2],z
    inz
    lda #>ACT_TILE_ID
    sta [ptr2],z
    inz
    inx
    dey
    bne -
    rts

act_label_offset: .byte 0,10,20
act_registers: .byte $1c,$1d,$17,$1b
; Acts are shown after boards 2, 5, 9, 13 and 17.
act_stage_index: .byte $ff,0,$ff,$ff,1,$ff,$ff,$ff,2,$ff,$ff,$ff,2,$ff,$ff,$ff,2,$ff,$ff,$ff,$ff
act_stage_bit: .byte 0,1,0,0,2,0,0,0,4,0,0,0,8,0,0,0,16,0,0,0,0
act_seen: .byte 0,0
act_loaded: .byte 0
act_number: .byte 0
act_left: .word 0
act_phase: .byte 0
act_changes: .byte 0
act_slot: .byte 0
act_shape: .byte 0
act_bit: .byte 0
act_inv: .byte 0
act_attributes: .byte 0
act_sound_count: .byte 0
act_label_state: .byte 0
.include "gen/game/acts-meta.asm"
copy_act_sprites: #dma_copy ACT_BANK+16,ACT_SPRITE_RAM,ACT_SPRITE_BYTES
copy_act_tiles: #dma_copy ACT_BANK+16+ACT_SPRITE_BYTES,ACT_TILE_RAM,ACT_TILE_BYTES
