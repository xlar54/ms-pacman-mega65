; Ms. Pac-Man native MEGA65 development build.
; Native VIC-IV screen, 45GS02 game and renderer.
.cpu "45gs02"
.include "platform.asm"
.include "lib/zp.asm"
.include "zp.asm"
.include "dma_jobs.asm"

*=$2001
.word basic_end,10
.byte $9e,$38,$32,$32,$34,0 ; SYS 8224
basic_end: .word 0
.fill $2020-*,0

entry:
    jsr kfile_capture
    jsr act_load_asset
    jsr hs_load_disk
    sei
    cld
    ldz #0                     ; firmware may leave Z nonzero
    lda #$47
    sta VIC4_KEY
    lda #$53
    sta VIC4_KEY

    ; Set up native VIC-IV: 40-column, 16-bit map, full-color 8x8 cells.
    lda #$80
    sta $d05d
    lda #$60
    sta VIC3_CTRL
    lda #$1b
    sta VIC_CTRL1
    lda #$08
    sta $d016
    lda #0
    sta $d015
    lda #0
    sta BORDERCOL
    lda #0
    sta BACKCOL
    jsr next_frame
    lda $d05d
    and #$7f
    sta $d05d
    lda #80
    sta $d04c
    lda #0
    sta $d04d
    lda #$45
    sta $d054
    lda #40
    sta $d05e
    lda #80
    sta $d058
    lda #0
    sta $d059
    lda #120
    sta $d05a
    lda #1
    sta $d05b
    lda #24
    sta $d07b
    lda #0
    sta $d060
    lda #$20
    sta $d061
    lda #1
    sta $d062
    lda #0
    sta $d063
    lda #0
    sta $d064
    lda #$10
    sta $d065
    lda #0
    sta $d070
    lda #4
    sta VIC3_ROMBANK
    #dma_run zero_colram
    jmp title_start

.include "title.asm"
.include "game.asm"
.include "fruit.asm"

next_frame:
    bit VIC_CTRL1
    bpl next_frame
next_low:
    bit VIC_CTRL1
    bmi next_low
    rts

copy_title_tiles: #dma_copy title_tiles,$40000,title_tiles_end-title_tiles
copy_title_map:   #dma_copy title_screen,$12000,2000
zero_colram:
    .byte $0b,$80,0,$81,$ff,$85,1,0,$03
    .word 2000,0
    .byte 0
    .word $1000
    .byte 8,0
    .word 0

.include "lib/dma.asm"
.include "lib/keyboard.asm"
.include "lib/input.asm"
.include "lib/hwsprite.asm"
.include "lib/loader.asm"
.include "lib/kfile.asm"

; Only converted artwork and semantic tables are embedded, not the disk.
fruit_actors: .binary "gen/game/fruit-actors.bin"
fruit_actors_end:
fruit_paths: .binary "gen/game/fruit-paths.bin"
; Keep fixed diagnostic $3fe0 outside the embedded data.
.cerror * > $3fe0, "bootstrap overlaps the readiness indicator"
.fill $3fe2-*,0
title_palette: .binary "gen/title/palette.bin"
title_screen:  .binary "gen/title/screen.bin"
title_tiles = ACT_BANK+ACT_TITLE_OFFSET
title_tiles_end = title_tiles+ACT_TITLE_BYTES
game_tiles = ACT_BANK+ACT_GAME_TILE_OFFSET
game_tiles_end = game_tiles+ACT_GAME_TILE_BYTES
game_actors = ACT_BANK+ACT_ACTOR_OFFSET
game_actors_end = game_actors+ACT_ACTOR_BYTES
game_colours: .binary "gen/game/colours.bin"
game_palette: .binary "gen/game/palette.bin"
stage_order: .binary "gen/game/stages.bin"
stage_count = *-stage_order
walls0: .binary "gen/game/walls0.bin"
walls1: .binary "gen/game/walls1.bin"
walls2: .binary "gen/game/walls2.bin"
walls3: .binary "gen/game/walls3.bin"
route0: .binary "gen/game/route0.bin"
route1: .binary "gen/game/route1.bin"
route2: .binary "gen/game/route2.bin"
route3: .binary "gen/game/route3.bin"
.include "acts.asm"
.include "ghost-arcade.asm"
.include "ghost-clock.asm"
.include "ghost-plan.asm"
.include "board-animation.asm"
.include "highscores.asm"
.include "bonus-life.asm"
.include "power.asm"
.include "speed.asm"
.include "ghost-score.asm"
.include "ghost-sound.asm"
.include "sound.asm"
.include "ghost-eyes.asm"
.include "fruit-score.asm"
.include "title-marquee.asm"
.include "intro-music.asm"
.include "death-animation.asm"
.include "hud.asm"
.include "pellet-blink.asm"
.include "power-sound.asm"
.include "collision.asm"
fruit_meta: .binary "gen/game/fruit-meta.bin"
fruit_offsets: .binary "gen/game/fruit-offsets.bin"
extra_actors: .binary "gen/game/extras.bin"
extra_actors_end:
.cerror * >= $a000, "assets encroach on bank-0 ROM/I/O space"
