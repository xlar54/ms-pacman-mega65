; Five six-digit BCD scores, each followed by three ASCII initials.
; Disk staging stays below $2000, as required by lib/kfile.asm.
HS_COUNT = 5
HS_BYTES = 34
HS_STAGE = $1700
hs_data: .text "MSH1"
hs_table:
    .rept HS_COUNT
    .byte 0,0,0,$2d,$2d,$2d
    .endrept
hs_filename: .text "HISCORES"
hs_save_failed: .byte 0
hs_rank: .byte 0
hs_record: .byte 0
hs_index: .byte 0
hs_letter: .byte 0
hs_letter_count: .byte 0
hs_repeat: .byte 0
hs_direction: .byte 0
hs_armed: .byte 0
hs_cursor_x: .word 53
hs_cursor_target: .word 53
hs_cursor_clock: .byte 0
hs_entry: .byte 0
hs_col: .byte 0
hs_row: .byte 0
hs_char: .byte 0
hs_digits: .byte 0
attract_page: .byte 0
attract_clock: .byte 0
attract_seconds: .byte 0

hs_disk_config:
    lda #0
    sta kf_bank
    lda #<HS_STAGE
    sta kf_start
    lda #>HS_STAGE
    sta kf_start+1
    lda #<(HS_STAGE+HS_BYTES)
    sta kf_end
    lda #>(HS_STAGE+HS_BYTES)
    sta kf_end+1
    lda #8
    ldx #<hs_filename
    ldy #>hs_filename
    rts
hs_load_disk:
    jsr hs_disk_config
    jsr kfile_load
    bcs hs_disk_done
    lda kf_end
    cmp #<(HS_STAGE+HS_BYTES)
    bne hs_disk_done
    lda kf_end+1
    cmp #>(HS_STAGE+HS_BYTES)
    bne hs_disk_done
    jsr hs_validate
    bcc hs_disk_done
    jsr hs_import
hs_disk_done:
    rts
hs_import:
    #dma_run hs_import_job
    rts
hs_export:
    #dma_run hs_export_job
    rts
hs_save_disk:
    jsr hs_export
    jsr hs_disk_config
    jsr kfile_save
    lda #0
    bcc +
    lda #1
+   sta hs_save_failed
    rts
hs_import_job: #dma_copy HS_STAGE,hs_data,HS_BYTES
hs_export_job: #dma_copy hs_data,HS_STAGE,HS_BYTES

; Reject malformed files before changing the live table.
hs_validate:
    ldx #3
-   lda HS_STAGE,x
    cmp hs_data,x
    bne hs_invalid
    dex
    bpl -
    ldx #0
hs_validate_record:
    ldy #3
hs_validate_bcd:
    lda HS_STAGE+4,x
    and #15
    cmp #10
    bcs hs_invalid
    lda HS_STAGE+4,x
    cmp #$a0
    bcs hs_invalid
    inx
    dey
    bne hs_validate_bcd
    ldy #3
hs_validate_letter:
    lda HS_STAGE+4,x
    cmp #$2d
    beq +
    cmp #$41
    bcc hs_invalid
    cmp #$5b
    bcs hs_invalid
+   inx
    dey
    bne hs_validate_letter
    cpx #30
    bne hs_validate_record
    sec
    rts
hs_invalid:
    clc
    rts

; Strictly greater scores win ties; zero never displaces an empty row.
hs_insert:
    lda #0
    sta hs_rank
    sta hs_record
hs_compare:
    ldx hs_record
    lda game_score+2
    cmp hs_table+2,x
    bne hs_compare_result
    lda game_score+1
    cmp hs_table+1,x
    bne hs_compare_result
    lda game_score
    cmp hs_table,x
hs_compare_result:
    beq hs_compare_next
    bcs hs_insert_here
hs_compare_next:
    inc hs_rank
    lda hs_record
    clc
    adc #6
    sta hs_record
    lda hs_rank
    cmp #HS_COUNT
    bne hs_compare
    clc
    rts
hs_insert_here:
    ldx #23
hs_shift:
    cpx hs_record
    bcc hs_write
    lda hs_table,x
    sta hs_table+6,x
    dex
    bpl hs_shift
hs_write:
    ldx hs_record
    lda game_score
    sta hs_table,x
    lda game_score+1
    sta hs_table+1,x
    lda game_score+2
    sta hs_table+2,x
    lda #$41
    sta hs_table+3,x
    sta hs_table+4,x
    sta hs_table+5,x
    sec
    rts

hs_submit:
    jsr sound_mute
    jsr hs_insert
    bcc hs_submit_done
    lda #1
    sta hs_entry
    lda #0
    sta hs_letter
    sta hs_letter_count
    sta hs_repeat
    sta hs_direction
    sta hs_armed
    sta hs_cursor_clock
    lda #53
    sta hs_cursor_x
    sta hs_cursor_target
    lda #0
    sta hs_cursor_x+1
    sta hs_cursor_target+1
    jsr hs_show
    #dma_run copy_game_actors
    jsr hs_draw_entry
    jsr key_flush
hs_entry_loop:
    jsr next_frame
    jsr read_input
    jsr hs_entry_input
    jsr hs_cursor_frame
    lda hs_letter_count
    cmp #3
    bne hs_entry_loop
    lda #0
    sta SPR_ENABLE
    sta hs_entry
    jsr hs_save_disk
    jsr key_flush
hs_submit_done:
    ; Another player may still be alive. Restore game sprite/audio settings
    ; before switch_players redraws their maze.
    jsr hws_init
    lda #$1e
    sta SPR_MC
    lda #6
    sta SPR_MC1
    lda #1
    sta SPR_MC2
    jsr sound_init
    rts

hs_entry_input:
    lda joy
    and #JOY_FIRE
    bne +
    lda #1
    sta hs_armed
+   lda joy_new
    and #JOY_FIRE
    beq hs_navigate
    lda hs_armed
    beq hs_input_done
    lda hs_cursor_x
    cmp hs_cursor_target
    bne hs_input_done
    lda hs_cursor_x+1
    cmp hs_cursor_target+1
    bne hs_input_done
    jsr hs_accept_letter
    jsr hs_draw_initials
    rts
hs_navigate:
    lda joy
    and #15
    cmp hs_direction
    bne hs_new_direction
    lda hs_repeat
    beq hs_new_direction
    dec hs_repeat
    rts
hs_new_direction:
    lda joy
    and #15
    sta hs_direction
    beq hs_input_done
    lda #8
    sta hs_repeat
    lda hs_direction
    and #(JOY_LEFT|JOY_UP)
    beq hs_letter_right
    lda hs_letter
    bne +
    lda #26
+   dec a
    sta hs_letter
    bra hs_set_cursor_target
hs_letter_right:
    inc hs_letter
    lda hs_letter
    cmp #26
    bcc hs_set_cursor_target
    lda #0
    sta hs_letter
hs_set_cursor_target:
    lda hs_letter
    asl
    asl
    asl
    clc
    adc #53
    sta hs_cursor_target
    lda #0
    adc #0
    sta hs_cursor_target+1
hs_input_done:
    rts
hs_accept_letter:
    lda hs_record
    clc
    adc hs_letter_count
    tax
    lda hs_letter
    clc
    adc #$41
    sta hs_table+3,x
    inc hs_letter_count
    rts

; A bow/body sprite pair glides two pixels per frame below the alphabet.
hs_cursor_frame:
    ldy #2
hs_cursor_step:
    lda hs_cursor_x+1
    cmp hs_cursor_target+1
    bne hs_cursor_compare
    lda hs_cursor_x
    cmp hs_cursor_target
    beq hs_cursor_place
hs_cursor_compare:
    bcc hs_cursor_increase
    lda hs_cursor_x
    bne +
    dec hs_cursor_x+1
+   dec hs_cursor_x
    bra hs_cursor_next
hs_cursor_increase:
    inc hs_cursor_x
    bne hs_cursor_next
    inc hs_cursor_x+1
hs_cursor_next:
    dey
    bne hs_cursor_step
hs_cursor_place:
    lda hs_cursor_x
    sta hws_x
    lda hs_cursor_x+1
    sta hws_x+1
    lda #166
    sta hws_y
    lda #0
    sta hws_y+1
    ldx #0
    jsr hws_place
    lda #2
    jsr hws_colour
    lda #0
    jsr place_actor_art
    jsr hws_on
    ldx #7
    jsr hws_place
    lda #7
    jsr hws_colour
    inc hs_cursor_clock
    lda hs_cursor_clock
    lsr
    lsr
    lsr
    and #1
    clc
    adc #1
    jsr place_actor_art
    jmp hws_on

hs_screen_init:
    #dma_run hs_copy_font
    jsr hws_init
    lda #0
    sta SPR_MC
    sta hs_row
    sta hs_col
    sta $d100
    sta $d200
    sta $d300
    lda #$ff
    sta $d101
    sta $d201
    sta $d301
hs_clear_row:
    lda #$20
    jsr hs_putc
    lda hs_col
    cmp #40
    bne hs_clear_row
    lda #0
    sta hs_col
    inc hs_row
    lda hs_row
    cmp #25
    bne hs_clear_row
    rts
hs_copy_font: #dma_copy ACT_BANK+ACT_SCORE_FONT_OFFSET,$44000,ACT_SCORE_FONT_BYTES

; Print ASCII at hs_col/hs_row in the 40-column map. Preserve X/Y.
hs_putc:
    phx
    phy
    sec
    sbc #32
    sta hs_char
    ldy hs_row
    jsr screen_row
    lda hs_col
    asl
    taz
    lda hs_char
    sta [ptr2],z
    inz
    lda #$11
    sta [ptr2],z
    inc hs_col
    ply
    plx
    rts
hs_print:
    sta txt_ptr
    sty txt_ptr+1
    ldy #0
-   lda (txt_ptr),y
    beq +
    jsr hs_putc
    iny
    bra -
+   rts

hs_show:
    jsr hs_screen_init
    lda #3
    sta hs_row
    lda #14
    sta hs_col
    lda #<hs_heading
    ldy #>hs_heading
    jsr hs_print
    lda #5
    sta hs_row
    lda #9
    sta hs_col
    lda #<hs_columns
    ldy #>hs_columns
    jsr hs_print
    lda #0
    sta hs_index
hs_show_record:
    lda hs_index
    asl
    clc
    adc #7
    sta hs_row
    lda #9
    sta hs_col
    lda hs_index
    clc
    adc #$31
    jsr hs_putc
    lda #13
    sta hs_col
    lda hs_index
    asl
    clc
    adc hs_index
    asl
    tax
    lda hs_table+3,x
    jsr hs_putc
    lda hs_table+4,x
    jsr hs_putc
    lda hs_table+5,x
    jsr hs_putc
    lda #20
    sta hs_col
    inx
    inx
    ldy #3
hs_show_digits:
    lda hs_table,x
    pha
    lsr
    lsr
    lsr
    lsr
    clc
    adc #$30
    jsr hs_putc
    pla
    and #15
    clc
    adc #$30
    jsr hs_putc
    dex
    dey
    bne hs_show_digits
    inc hs_index
    lda hs_index
    cmp #HS_COUNT
    bne hs_show_record
    lda hs_entry
    bne hs_show_done
    lda #19
    sta hs_row
    lda #8
    sta hs_col
    lda #<hs_start_text
    ldy #>hs_start_text
    jsr hs_print
    jsr hs_options
    lda hs_save_failed
    beq hs_show_done
    lda #24
    sta hs_row
    lda #8
    sta hs_col
    lda #<hs_save_warning
    ldy #>hs_save_warning
    jsr hs_print
hs_show_done:
    rts
hs_options:
    lda #21
    sta hs_row
    lda #6
    sta hs_col
    lda #<hs_options_text
    ldy #>hs_options_text
    jsr hs_print
    lda #22
    sta hs_row
    lda #12
    sta hs_col
    lda #<hs_level_text
    ldy #>hs_level_text
    jsr hs_print
    lda title_level
    clc
    adc #$31
    jsr hs_putc
    lda #24
    sta hs_col
    lda title_players
    clc
    adc #$30
    jmp hs_putc

hs_draw_entry:
    lda #1
    sta hs_row
    lda #9
    sta hs_col
    lda #<hs_entry_text
    ldy #>hs_entry_text
    jsr hs_print
    lda #2
    sta hs_row
    lda #16
    sta hs_col
    lda #<hs_player_text
    ldy #>hs_player_text
    jsr hs_print
    lda player_index
    clc
    adc #$31
    jsr hs_putc
    jsr hs_draw_initials
    lda #19
    sta hs_row
    lda #7
    sta hs_col
    lda #$41
-   pha
    jsr hs_putc
    pla
    inc a
    cmp #$5b
    bne -
    lda #23
    sta hs_row
    lda #4
    sta hs_col
    lda #<hs_entry_help
    ldy #>hs_entry_help
    jmp hs_print
hs_draw_initials:
    lda #17
    sta hs_row
    lda #12
    sta hs_col
    lda #<hs_initials_text
    ldy #>hs_initials_text
    jsr hs_print
    ldx hs_record
    lda hs_table+3,x
    jsr hs_putc
    lda hs_table+4,x
    jsr hs_putc
    lda hs_table+5,x
    jsr hs_putc
    ; Mark the next initial to be entered.
    lda #18
    sta hs_row
    lda #21
    sta hs_col
    ldx #3
-   lda #$20
    jsr hs_putc
    dex
    bne -
    lda hs_letter_count
    cmp #3
    bcs hs_show_done
    clc
    adc #21
    sta hs_col
    lda #$5e
    jmp hs_putc

attract_frame:
    inc attract_clock
    lda attract_clock
    cmp title_marquee_refresh
    bcc hs_show_done
    lda #0
    sta attract_clock
    inc attract_seconds
    lda attract_seconds
    cmp #8
    bcc hs_show_done
    lda #0
    sta attract_seconds
    lda attract_page
    eor #1
    sta attract_page
    beq attract_title
    jmp hs_show
attract_title:
    jmp title_show

hs_heading: .text "HIGH SCORES",0
hs_columns: .text "RANK NAME   SCORE",0
hs_start_text: .text "PRESS FIRE OR F1 TO START",0
hs_options_text: .text "F5 LEVEL    F3 1/2 PLAYERS",0
hs_level_text: .text "LEVEL ",0
hs_entry_text: .text "ENTER YOUR HIGH SCORE",0
hs_player_text: .text "PLAYER ",0
hs_initials_text: .text "INITIALS ",0
hs_entry_help: .text "LEFT/RIGHT TO MOVE  FIRE TO PICK",0
hs_save_warning: .text "SCORES KEPT IN MEMORY ONLY",0
