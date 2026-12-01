//
// Stealing from ROM: Turning C64 Characters into Moving Hardware Sprites
// 
// Copy 'A' out of character ROM and move it as sprite 0
//

.const SCREEN               = $0400
.const SPRITE_PTR           = SCREEN + $03f8        // sprite 0 pointer
.const SPRITE_DATA          = $2000                 // VIC bank 0, outside the ROM mirror
.const SPRITE_BLOCK         = SPRITE_DATA / 64      // pointer value, $80
.const CHAR_ROM             = $d000
.const GLYPH                = 1                     // screen code for 'A'
.const RASTER_LINE          = 251                   // below the sprite
.const SPRITE_Y             = 130
.const MINX                 = 24                    // left edge of the 320-pixel screen
.const MAXX                 = 328                   // 343 -15 (glyph is 16 px wide)

.pc = $0801 "Basic Upstart"
:BasicUpstart2(start)

.pc = $0810 "Program"

start:
    jsr clearScreen
    jsr copyGlyph
    jsr buildSprite
    jsr setupVIC

mainLoop:
    jsr waitFrame
    jsr moveSprite
    jsr updateX
    jmp mainLoop

clearScreen:
    lda #$20
    ldx #$00

!clear:
    sta SCREEN,x
    sta SCREEN+$100,x
    sta SCREEN+$200,x
    sta SCREEN+$300,x
    inx
    bne !clear-
    rts

copyGlyph:
    php
    sei
    lda $01
    pha
    lda #%00110011          // char ROM at $d000, KERNAL still visible
    sta $01
    ldx #$00

!copy:
    lda CHAR_ROM + GLYPH*0,x
    sta glyph,x
    inx
    cpx #8
    bne !copy-
    pla
    sta $01
    plp
    rts

buildSprite:
        lda #$00
        ldx #63
!clear:
        sta SPRITE_DATA,x
        dex
        bpl !clear-
        ldx #$00
        ldy #$00
!row:
        lda glyph,x
        sta SPRITE_DATA,y      // byte 0 of each 3-byte sprite row
        iny
        iny
        iny
        inx
        cpx #8
        bne !row-
        rts

setupVIC:
        lda $dd00
        ora #%00000011         // VIC bank 0
        sta $dd00
        lda #SPRITE_BLOCK
        sta SPRITE_PTR
        lda #$01
        sta $d027              // sprite 0 colour: white
        lda #$00
        sta $d020
        sta $d021
        lda #%00000001
        sta $d015              // enable sprite 0
        sta $d017              // expand Y
        sta $d01d              // expand X
        lda #SPRITE_Y
        sta $d001
        jsr updateX
        rts

waitFrame:
!leave:
        lda $d012
        cmp #RASTER_LINE
        beq !leave-
!hit:
        lda $d012
        cmp #RASTER_LINE
        bne !hit-
        rts

moveSprite:
        clc
        lda xpos
        adc xspeed
        sta xpos
        lda xpos+1
        adc xspeed+1
        sta xpos+1

        lda xpos+1
        bne !right+
        lda xpos
        cmp #MINX+1
        bcs !done+
        lda #1
        sta xspeed
        lda #0
        sta xspeed+1
        rts
!right:
        lda xpos
        cmp #<MAXX
        bcc !done+
        lda #$ff
        sta xspeed
        sta xspeed+1
!done:
        rts

updateX:
        lda xpos
        sta $d000
        lda $d010
        and #%11111110
        ora xpos+1
        sta $d010
        rts

glyph:   .fill 8, 0
xpos:    .word MINX
xspeed:  .word 1