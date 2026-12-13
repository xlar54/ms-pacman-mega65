; Maze model: lower bits are authored directed exits (R L D U); bits 4/5
; store uneaten dots. Rendering and movement use independent tables.
ACTOR_RAM = $14000
TILE_RAM = $40000
BOARD_MAP = $12000
ROUTE_RAM = $15000
DIR_RIGHT = 1
DIR_LEFT  = 2
DIR_DOWN  = 3
DIR_UP    = 4

game_start:
    lda title_level
    sta game_stage
    lda #0
    sta player_index
    sta restore_turn
    sta swap_turn
    sta act_seen
    sta act_seen+1
    sta player_saved
    sta player_saved+1
    sta player_score0
    sta player_score0+1
    sta player_score1
    sta player_score1+1
    sta player_score2
    sta player_score2+1
    sta bonus_awarded
    sta bonus_awarded+1
    sta game_score
    sta game_score+1
    sta game_score+2
    lda #3
    sta game_lives
    sta player_lives
    lda #0
    ldx title_players
    dex
    beq +
    lda #3
+   sta player_lives+1
    lda title_level
    sta player_stage
    sta player_stage+1
    #dma_run copy_game_tiles
    #dma_run copy_game_actors
    #dma_run copy_fruit_actors
    #dma_run copy_extra_actors
    jsr hws_init
    ; Run frightened timing on a virtual 60 Hz clock in either video mode.
    lda #60
    bit $d06f
    bmi +
    lda #50
+   sta power_refresh
    jsr sound_init
    lda #6
    sta SPR_MC1
    lda #1
    sta SPR_MC2
    lda #$1e
    sta SPR_MC
    ldx #15
-   lda game_palette,x
    sta $d100,x
    lda game_palette+16,x
    sta $d200,x
    lda game_palette+32,x
    sta $d300,x
    dex
    bpl -
    jsr load_stage
    jsr intro_start
game_loop:
    jsr next_frame
    jsr read_input
    jsr key_get
    cmp #K_STOP
    beq exit_game
    cmp #K_ESC
    beq exit_game
    lda intro_active
    beq +
    jsr intro_frame
    jsr draw_actors
    jmp game_loop
+
    inc game_frame
    jsr pellet_blink_frame
    jsr sound_frame
    jsr power_update
    lda game_ready
    beq play_frame
    dec game_ready
    bne +
    jsr erase_ready
+   jsr draw_actors
    bra game_loop
exit_game:
    jmp title_start
play_frame:
    jsr player_input
    jsr ghost_ai_frame
    jsr movement_frame
    jsr draw_actors
    lda game_dots
    beq maze_complete
    jsr collision_check
    lda game_lives
    bne +
    jsr hs_submit
+
    lda swap_turn
    beq +
    jsr switch_players
    jmp game_loop
+   jsr fruit_frame
    lda game_lives
    bne +
    jmp title_start
+   lda game_dots
    bne game_loop
maze_complete:
    jsr maze_clear_animation
    jsr act_after_clear
    inc game_stage
    bne +
    dec game_stage
+
    jsr load_stage
    jmp game_loop

clear_board_screen:
    ldx #0
    ldy #0
blank_board:
    jsr screen_row
    ldz #0
blank_row:
    lda #0
    sta [ptr2],z
    inz
    lda #$10
    sta [ptr2],z
    inz
    cpz #80
    bne blank_row
    iny
    cpy #25
    bne blank_board
    rts

load_stage:
    lda restore_turn
    sta ghost_after_death
    ldx game_stage
    cpx #stage_count
    bcc +
    ; Reuse the existing fallback maze without resetting arcade difficulty.
    ldx #13
+   lda stage_order,x
    sta game_layout
    tax
    lda route_lo,x
    sta ptr1
    lda route_hi,x
    sta ptr1+1
    lda #0
    sta ptr1+2
    sta ptr1+3
    sta ptr2
    sta ptr2+3
    sta tmp5
    lda #$50
    sta ptr2+1
    lda #1
    sta ptr2+2
    lda #3
    sta tmp5+1
    jsr dma_copy_far
    lda restore_turn
    beq restore_done
    lda #0
    sta restore_turn
    ldx player_index
    beq restore_first
    #dma_run restore_second_job
    bra restore_done
restore_first:
    #dma_run restore_first_job
restore_done:
    ldx game_layout
    lda wall_lo,x
    sta game_wallptr
    lda wall_hi,x
    sta game_wallptr+1
    txa
    asl
    clc
    adc game_layout
    tay
    ldx game_colours,y
    lda #16
    jsr copy_colour
    iny
    ldx game_colours,y
    lda #17
    jsr copy_colour

    ; Populate the complete 40x25 FCM tile map, never leave title cells behind.
    lda #0
    sta game_dots
    jsr clear_board_screen
    jsr pellet_blink_init
    ldy #0
board_y:
    ldx #0
board_x:
    jsr read_cell
    and #$30
    beq wall_only
    inc game_dots
    cmp #$20
    beq power_tile
    lda #32
    bra board_tile
power_tile:
    lda #33
    bra board_tile
wall_only:
    phy
    txa
    tay
    lda (game_wallptr),y
    ply
board_tile:
    jsr write_cell
    inx
    cpx #32
    bne board_x
    clc
    lda game_wallptr
    adc #32
    sta game_wallptr
    bcc +
    inc game_wallptr+1
+   iny
    cpy #24
    bne board_y
    ; Pen overlay from the original common maze glyph sequence.
    ldx #12
    ldy #9
draw_pen_top:
    lda pen_top-12,x
    jsr write_cell
    inx
    cpx #20
    bne draw_pen_top
    iny
    ldx #12
draw_pen_middle:
    lda pen_middle-12,x
    jsr write_cell
    inx
    cpx #20
    bne draw_pen_middle
    iny
    ldx #12
draw_pen_bottom:
    lda pen_bottom-12,x
    jsr write_cell
    inx
    cpx #20
    bne draw_pen_bottom
    ldy #0
    jsr screen_row
    ldz #6
    ldx #0
-   lda hud_text,x
    sta [ptr2],z
    inz
    inz
    inx
    cpx #4
    bne -
    lda game_stage
    cmp #7
    bcc +
    lda #$ff
+   sta hud_fruit_kind
    jsr draw_score
    jmp reset_actors

copy_colour:
    phx
    tax
    pla
    phx
    tax
    lda game_palette,x
    sta tmp0
    lda game_palette+16,x
    sta tmp1
    lda game_palette+32,x
    plx
    sta $d300,x
    lda tmp1
    sta $d200,x
    lda tmp0
    sta $d100,x
    rts

reset_actors:
    ldx #4
-   lda start_x,x
    sta actor_x,x
    lda start_y,x
    sta actor_y,x
    lda start_dir,x
    sta actor_dir,x
    lda #0
    sta actor_phase,x
    sta ghost_wait,x
    sta ghost_roam,x
    sta ghost_force,x
    sta ghost_planned,x
    sta ghost_eyes,x
    sta ghost_recovered,x
    dex
    bpl -
    lda #0
    sta wanted_dir
    sta game_power
    sta power_clock
    sta power_ticks
    sta power_ticks+1
    sta power_white
    sta power_flash_counter
    sta movement_clock
    sta ghost_speed_phase
    sta player_eat_pause
    sta ghost_period
    sta ghost_reversal
    sta ghost_clock
    sta ghost_clock+1
    sta game_frame
    ; Begin halfway between the two central cells, facing left.
    lda #4
    sta actor_phase
    ; Blinky starts above the centred door, halfway between columns 15/16.
    ; A real leftward phase keeps his first movement continuous.
    sta actor_phase+1
    lda #1
    sta player_start_closed
    jsr ghost_ai_reset
    jsr fruit_hide
    lda #72
    sta game_ready
    ldx #13
    ldy #12
-   lda ready_text-13,x
    jsr write_cell
    inx
    cpx #19
    bne -
    lda #$5a
    sta $3fe1
    jmp draw_actors

erase_ready:
    ldx #13
    ldy #12
-   jsr read_cell
    and #$30
    beq +
    lsr
    lsr
    lsr
    lsr
    clc
    adc #31
+   jsr write_cell
    inx
    cpx #19
    bne -
    rts

; Read/update route at logical position X/Y. Preserve X/Y.
route_addr:
    lda #1
    sta ptr0+2
    lda #0
    sta ptr0+3
    lda route_row_lo,y
    sta ptr0
    lda route_row_hi,y
    sta ptr0+1
    txa
    taz
    rts
read_cell:
    jsr route_addr
    lda [ptr0],z
    rts

; Y is visible row (screen_row) or logical maze row (write_cell).
screen_row:
    lda screen_row_lo,y
    sta ptr2
    lda screen_row_hi,y
    sta ptr2+1
    lda #1
    sta ptr2+2
    lda #0
    sta ptr2+3
    rts
write_cell:
    pha
    iny
    jsr screen_row
    dey
    txa
    asl
    clc
    adc #8
    taz
    pla
    sta [ptr2],z
    rts

player_input:
    lda joy_port1
    and #15
    bne +
    lda joy_keys
    and #15
+   ldx #DIR_UP
-   bit control_bits,x
    bne +
    dex
    bne -
    rts
+   stx wanted_dir
    rts

player_move:
    lda player_eat_pause
    beq +
    dec player_eat_pause
    rts
+
    ldx #0
    lda actor_phase
    bne player_advance
    ldx actor_x
    ldy actor_y
    jsr read_cell
    sta exits
    ldy wanted_dir
    lda dir_bits,y
    and exits
    beq +
    sty actor_dir
+   ldy actor_dir
    lda dir_bits,y
    and exits
    beq player_done
    ldx #0
player_advance:
    lda #0
    sta player_start_closed
    jsr advance_actor
    lda actor_phase
    bne player_done
    ldx actor_x
    ldy actor_y
    jsr read_cell
    pha
    and #$30
    beq player_none
    cmp #32
    beq player_energizer
    lda #$10
    bra player_eat
player_energizer:
    jsr power_activate
    lda #0
    sta ghost_chain
    inc ghost_reversal
    lda #$50
player_eat:
    sta game_award
    ; Arcade pellet stalls: one movement frame for a dot, three for an energizer.
    phy
    lda #1
    ldy game_award
    cpy #$50
    bne +
    lda #3
+   sta player_eat_pause
    ply
    lda #15
    sta sound_dot
    pla
    and #$0f
    sta [ptr0],z
    lda #0
    jsr write_cell
    dec game_dots
    jsr ghost_pellet_eaten
    jsr fruit_check_spawn
    lda game_award
    jmp add_score
player_none:
    pla
player_done:
    rts

player_mouth_frame:
    lda player_start_closed
    beq +
    lda #1
    rts
+   lda actor_phase
    lsr
    tay
    lda mouth_frames,y
    rts

advance_actor:
    inc actor_phase,x
    lda actor_phase,x
    cmp #8
    bcc +
    lda #0
    sta actor_phase,x
    ldy actor_dir,x
    lda actor_x,x
    clc
    adc dir_x,y
    and #31
    sta actor_x,x
    lda actor_y,x
    clc
    adc dir_y,y
    sta actor_y,x
+   rts

; Original maze links and turn decisions with native movement cadence.
ghost_move:
    lda ghost_reversal
    beq +
    jsr ghost_reverse_all
+   jsr ghost_movement_due
    lda #0
    adc #0
    sta ghost_can_move
    lda #1
    sta which_actor
ghost_next:
    lda #0
    sta ghost_extra_step
    ldx which_actor
    lda ghost_eyes,x
    beq +
    jsr eyes_move
    bra ghost_step_done
+   cpx #1
    bne ghost_regular_pace
    lda ghost_elroy
    beq ghost_regular_pace
    lda game_power
    beq ghost_elroy_pace
    lda ghost_recovered,x
    beq ghost_regular_pace
ghost_elroy_pace:
    jsr ghost_elroy_budget
    bra ghost_check_wait
ghost_regular_pace:
    lda ghost_can_move
    beq ghost_step_done
ghost_check_wait:
    lda ghost_wait,x
    bne ghost_step_done
    lda ghost_hold,x
    bne ghost_step_done
ghost_position_step:
    lda actor_phase,x
    bne ghost_advance
    lda ghost_force,x
    beq +
    sta actor_dir,x
    lda #0
    sta ghost_force,x
    jsr ghost_plan_next
    bra ghost_advance
+   ldy actor_y,x
    lda actor_x,x
    tax
    jsr read_cell
    and #15
    beq ghost_step_done
    sta exits
    ldx which_actor
    lda actor_dir,x
    tax
    lda reverse_dir,x
    tax
    lda dir_bits,x
    eor #$ff
    and exits
    beq +
    sta exits
+   jsr ghost_decide
    ldx which_actor
    sta actor_dir,x
    jsr ghost_plan_next
ghost_advance:
    jsr advance_actor
    lda ghost_extra_step
    beq ghost_step_done
    dec ghost_extra_step
    bra ghost_position_step
ghost_step_done:
    inc which_actor
    lda which_actor
    cmp #5
    bcc ghost_next
ghost_done:
    rts

collision_check:
    ldx #4
collision_actor:
    lda ghost_eyes,x
    bne collision_next
    lda ghost_wait,x
    beq +
    dec ghost_wait,x
    bra collision_next
+   lda actor_screen_lo,x
    sta collision_x
    lda actor_screen_hi,x
    sta collision_x+1
    lda actor_screen_y,x
    sta collision_y
    jsr sprite_overlap
    bcc collision_next
    lda ghost_recovered,x
    bne lose_life
    lda game_power
    beq lose_life
    lda #1
    sta ghost_eyes,x
    lda #0
    sta ghost_roam,x
    sta ghost_force,x
    sta ghost_planned,x
    jsr award_ghost
    jsr draw_score
    jsr ghost_eaten_pause
collision_next:
    dex
    bne collision_actor
    rts
award_ghost:
    ; Atarisoft doubles the award for each ghost in one energizer window.
    ldy ghost_chain
    tya
    clc
    adc #28
    sta ghost_popup_art
    cpy #3
    bcs +
    inc ghost_chain
+   sed
    clc
    lda game_score+1
    adc ghost_points,y
    sta game_score+1
    lda game_score+2
    adc #0
    sta game_score+2
    cld
    rts
ghost_points: .byte $02,$04,$08,$16
ghost_chain: .byte 0

lose_life:
    jsr death_animation
    lda #1
    sta ghost_after_death
    dec game_lives
    jsr draw_hud
    lda player_index
    eor #1
    tax
    lda player_lives,x
    beq +
    lda #1
    sta swap_turn
    rts
+   lda game_lives
    beq +
    jsr reset_actors
+   rts

switch_players:
    lda #0
    sta swap_turn
    ldx player_index
    lda game_lives
    sta player_lives,x
    lda game_stage
    sta player_stage,x
    lda game_score
    sta player_score0,x
    lda game_score+1
    sta player_score1,x
    lda game_score+2
    sta player_score2,x
    lda #1
    sta player_saved,x
    cpx #0
    beq save_first
    #dma_run save_second_job
    bra saved_active
save_first:
    #dma_run save_first_job
saved_active:
    lda player_index
    eor #1
    tax
    stx player_index
    lda player_lives,x
    sta game_lives
    lda player_stage,x
    sta game_stage
    lda player_score0,x
    sta game_score
    lda player_score1,x
    sta game_score+1
    lda player_score2,x
    sta game_score+2
    lda player_saved,x
    sta restore_turn
    jmp load_stage

save_first_job: #dma_copy ROUTE_RAM,$15300,768
save_second_job: #dma_copy ROUTE_RAM,$15600,768
restore_first_job: #dma_copy $15300,ROUTE_RAM,768
restore_second_job: #dma_copy $15600,ROUTE_RAM,768
player_index: .byte 0
restore_turn: .byte 0
swap_turn: .byte 0
player_lives: .byte 0,0
player_stage: .byte 0,0
player_score0: .byte 0,0
player_score1: .byte 0,0
player_score2: .byte 0,0
player_saved: .byte 0,0

add_score:
    sed
    clc
    adc game_score
    sta game_score
    lda game_score+1
    adc #0
    sta game_score+1
    lda game_score+2
    adc #0
    sta game_score+2
    cld
draw_score:
    jsr bonus_check
    jmp score_render
score_render:
    phx
    ldy #0
    jsr screen_row
    ldz #14
    ldx #2
score_digit:
    lda game_score,x
    lsr
    lsr
    lsr
    lsr
    clc
    adc #34
    sta [ptr2],z
    inz
    inz
    lda game_score,x
    and #15
    clc
    adc #34
    sta [ptr2],z
    inz
    inz
    dex
    bpl score_digit
    plx
    jmp draw_hud

draw_actors:
    ldx #0
draw_actor:
    stx which_actor
    lda actor_x,x
    asl
    asl
    asl
    clc
    adc #29
    sta hws_x
    lda #0
    adc #0
    sta hws_x+1
    lda actor_y,x
    asl
    asl
    asl
    clc
    adc #6
    sta hws_y
    cpx #0
    beq +
    inc hws_y
+
    lda #0
    sta hws_y+1
    lda actor_phase,x
    ldy actor_dir,x
    cpy #DIR_RIGHT
    beq actor_right
    cpy #DIR_LEFT
    beq actor_left
    cpy #DIR_DOWN
    beq actor_down
    sec
    lda hws_y
    sbc actor_phase,x
    sta hws_y
    bra place_actor
actor_down:
    clc
    adc hws_y
    sta hws_y
    bra place_actor
actor_left:
    sec
    lda hws_x
    sbc actor_phase,x
    sta hws_x
    bcs place_actor
    dec hws_x+1
    bra place_actor
actor_right:
    clc
    adc hws_x
    sta hws_x
    bcc place_actor
    inc hws_x+1
place_actor:
    jsr pen_door_project
    jsr pen_bounce_project
    jsr hws_place
    ldx which_actor
    lda hws_x
    sta actor_screen_lo,x
    lda hws_x+1
    sta actor_screen_hi,x
    lda hws_y
    sta actor_screen_y,x
    cpx #0
    bne +
    lda hws_x
    sta pac_screen_x
    lda hws_x+1
    sta pac_screen_hi
    lda hws_y
    sta pac_screen_y
+   ldx which_actor
    ldy actor_dir,x
    cpx #0
    bne ghost_art
    ; The original Ms. Pac-Man uses two hi-res sprites: bow then body.
    lda #2
    jsr hws_colour
    lda player_art,y
    jsr place_actor_art
    ldx #0
    jsr hws_on
    ldx #7
    jsr hws_place
    lda #7
    jsr hws_colour
    ldy actor_dir
    lda player_art,y
    sta art_base
    jsr player_mouth_frame
    clc
    adc art_base
    jsr place_actor_art
    ldx #7
    jsr hws_on
    ldx #0
    bra draw_next
ghost_art:
    lda ghost_hold,x
    beq +
    ldy pen_direction,x
+
    lda ghost_eyes,x
    beq +
    lda #1
    jsr hws_colour
    lda eyes_art,y
    bra set_art
+
    lda ghost_wait,x
    beq +
    jsr hws_off
    bra draw_next
+   lda game_power
    beq normal_ghost
    lda ghost_recovered,x
    bne normal_ghost
    lda power_white
    beq frightened_blue
    lda #1
    jsr hws_colour
    lda #$9a-$80
    bra ghost_flap
frightened_blue:
    lda #3
    jsr hws_colour
    lda #$98-$80
    bra ghost_flap
normal_ghost:
    lda ghost_colours,x
    jsr hws_colour
    lda ghost_frames,y
ghost_flap:
    sta art_base
    lda actor_phase,x
    lsr
    lsr
    clc
    adc art_base
set_art:
    jsr place_actor_art
    ldx which_actor
    jsr hws_on
draw_next:
    inx
    cpx #5
    bne draw_actor
    rts

place_actor_art:
    sta sprite_index
    asl
    asl
    asl
    asl
    asl
    asl
    sta sprite_lo
    lda sprite_index
    lsr
    lsr
    clc
    adc #$40
    tay
    lda sprite_lo
    ldz #1
    jmp hws_shape_far

copy_game_tiles: #dma_copy game_tiles,TILE_RAM,game_tiles_end-game_tiles
copy_game_actors: #dma_copy game_actors,ACTOR_RAM,game_actors_end-game_actors
route_lo: .byte <route0,<route1,<route2,<route3
route_hi: .byte >route0,>route1,>route2,>route3
wall_lo: .byte <walls0,<walls1,<walls2,<walls3
wall_hi: .byte >walls0,>walls1,>walls2,>walls3
route_row_lo: .for row:=0,row<24,row+=1
    .byte <(ROUTE_RAM+32*row)
.endfor
route_row_hi: .for row:=0,row<24,row+=1
    .byte >(ROUTE_RAM+32*row)
.endfor
screen_row_lo: .for row:=0,row<25,row+=1
    .byte <(BOARD_MAP+80*row)
.endfor
screen_row_hi: .for row:=0,row<25,row+=1
    .byte >(BOARD_MAP+80*row)
.endfor
dir_bits: .byte 0,1,2,4,8
control_bits: .byte 0,JOY_RIGHT,JOY_LEFT,JOY_DOWN,JOY_UP
dir_x: .byte 0,1,$ff,0,0
dir_y: .byte 0,0,0,1,$ff
reverse_dir: .byte 0,2,1,4,3
.include "gen/game/pen-map.asm"
hud_text: .byte 35,56,57,58
ready_text: .byte 61,62,63,64,65,66
start_x: .byte 16,16,15,13,17
start_y: .byte 16,8,10,10,10
start_dir: .byte DIR_LEFT,DIR_LEFT,DIR_UP,DIR_UP,DIR_UP
; Sprite groups: right, left, down, up (bow followed by three mouth frames).
player_art: .byte 0,0,4,8,12
mouth_frames: .byte 1,2,3,2
ghost_frames: .byte 16,$90-$80,$92-$80,$94-$80,$96-$80
ghost_colours: .byte 0,2,4,3,8
game_stage: .byte 0
game_layout: .byte 0
game_frame: .byte 0
game_ready: .byte 0
game_score: .fill 3,0
game_award: .byte 0
game_lives: .byte 0
game_power: .byte 0
power_refresh: .byte 60
power_clock: .byte 0
power_ticks: .word 0
power_white: .byte 0
power_flash_counter: .byte 0
game_dots: .byte 0
which_actor: .byte 0
wanted_dir: .byte 0
player_start_closed: .byte 1
actor_x: .fill 5,0
actor_y: .fill 5,0
actor_phase: .fill 5,0
actor_dir: .fill 5,0
ghost_wait: .fill 5,0
exits: .byte 0
best_dir: .byte 0
best_dist: .byte 0
calc_dist: .byte 0
art_base: .byte 0
sprite_index: .byte 0
sprite_lo: .byte 0
