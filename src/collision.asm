; Rendered sprite origins include movement phase and each actor's visual offset.
; A compact 15x15 contact region (seven pixels either side) allows slight
; visible overlap before contact, without waiting until bodies pass each other.
actor_screen_lo: .fill 5,0
actor_screen_hi: .fill 5,0
actor_screen_y: .fill 5,0
collision_x: .word 0
collision_y: .byte 0

; Target collision_x (word) / collision_y versus the rendered player position.
; Returns carry set on contact. X and Y are preserved. Full-width X subtraction
; prevents both missed contacts at X=255/256 and false contacts 256 pixels apart.
sprite_overlap:
    lda collision_x
    sec
    sbc pac_screen_x
    sta tmp0
    lda collision_x+1
    sbc pac_screen_hi
    sta tmp1
    lda tmp0
    clc
    adc #7
    sta tmp0
    lda tmp1
    adc #0
    bne sprite_separate
    lda tmp0
    cmp #15
    bcs sprite_separate
    lda collision_y
    sec
    sbc pac_screen_y
    clc
    adc #7
    cmp #15
    bcs sprite_separate
    sec
    rts
sprite_separate:
    clc
    rts
