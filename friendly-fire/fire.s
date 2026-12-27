; Friendly Fire / Apple IIe. Boot sector count followed by entry at $0801.
.byte 0
entry:
 cld
 bit $c082
 sta $c00c
 sta $c000
 bit $c054
 bit $c0e8
menu:
 bit $c051
 jsr $fb36
 jsr $fc58
 ldx #39
banner:
 lda mast,x
 sta $480,x
 lda choice,x
 sta $428,x
 lda buttons,x
 sta $5a8,x
 lda padhelp,x
 sta $6a8,x
 lda mission,x
 sta $4d0,x
 lda shields,x
 sta $550,x
 lda brand,x
 sta $7d0,x
 dex
 bpl banner
 ldx #25
logo:
 lda title,x
 and #63
 sta $687,x
 lda #$a0
 sta $607,x
 sta $707,x
 dex
 bpl logo
select:
 bit $c010
poll:
 lda $c000
 bpl poll
 and #$1f
 cmp #$10
 beq paddles
 lda $c000
 cmp #$a0
 bne select
 lda #0
paddles:
 sta mode
restart:
 bit $c010
 jsr init
 jsr $fc58
 ldx #39
hud:
 lda stats,x
 sta $650,x
 lda guide,x
 sta $750,x
 lda footer,x
 sta $7d0,x
 dex
 bpl hud
 jsr $f3e2
 bit $c053
 bit $c054
 bit $c057
 bit $c050
 ; stars and sector separators
 ldx #167
sky:
 jsr address
 txa
 and #7
 bne star
 lda #8
 ldy #10
 sta ($06),y
 ldy #20
 sta ($06),y
 ldy #29
 sta ($06),y
star:
 txa
 and #3
 cmp #1
 bne skyNext
 txa
 lsr
 lsr
 sta row
 asl
 asl
 eor row
 eor #$ab
 and #31
 tay
 lda #2
 sta ($06),y
skyNext:
 dex
 cpx #0
 bne sky
 jsr score
 jsr draw
loop:
 jsr sync
 jsr read
 jsr sync
 jsr read
 jsr draw
 jsr tick
 jsr draw
 jsr score
 jsr sound
 lda lives
 bne loop
 ldx #39
lost:
 lda ending,x
 and #63
 sta $750,x
 dex
 bpl lost
waitkey:
 jsr read
 jmp waitkey
sync:
 bit $c019
 bpl sync
blank:
 bit $c019
 bmi blank
 rts
; Keyboard moves last 10 frames. Repeat for longer, S/K brake.
read:
 lda $c000
 bpl noKey
 bit $c010
 and #$1f
 cmp #$12
 bne checkQ
 pla
 pla
 jmp restart
checkQ:
 cmp #$11
 bne key
 pla
 pla
 jmp menu
key:
 ldx #7
search:
 cmp keys,x
 beq found
 dex
 bpl search
 bmi noKey
found:
 lda actions,x
 pha
 txa
 and #1
 tax
 pla
 cmp #4
 bne move
 lda auto,x
 eor #4
 sta auto,x
 jmp noKey
move:
 sta dir,x
 lda #10
 sta ttl,x
noKey:
 lda mode
 bne analog
 ldx #1
both:
 lda auto,x
 ldy ttl,x
 beq stay
 dec ttl,x
 ora dir,x
stay:
 sta input,x
 dex
 bpl both
 rts
analog:
 ldx #1
axis:
 jsr $fb1e
 lda #1
 cpy #80
 bcc push
 lda #0
 cpy #176
 bcc push
 lda #2
push:
 cpx #0
 beq buttonA
 bit $c062
 jmp test
buttonA:
 bit $c061
test:
 bpl store
 ora #4
store:
 sta input,x
 dex
 bpl axis
 rts
; Mixed-mode score panel
score:
 ldx #3
 lda hundreds
 jsr digits
 lda points
 jsr digits
 ldx #34
 lda hundreds+1
 jsr digits
 lda points+1
 jsr digits
 ldx #14
 lda number
 jsr digits
 ldx #2
bars:
 lda #$ae
 cpx lives
 bcs dash
 lda #$ab
dash:
 sta $669,x
 dex
 bpl bars
 rts
digits:
 ldy #$b0
tens:
 cmp #10
 bcc emit
 sbc #10
 iny
 bne tens
emit:
 pha
 tya
 sta $650,x
 pla
 inx
 ora #$b0
 sta $650,x
 inx
 rts
; XOR nine scanlines. Shapes include all seven HGR alignments.
address:
 lda rowlo,x
 sta $06
 lda rowhi,x
 sta $07
 rts
draw:
 ldx #7
object:
 lda ypos,x
 beq skip
 sec
 sbc #62
 sta row
 stx index
 ldy xpos,x
 lda column,y
 sta offset
 lda shifts,y
 clc
 adc baseLo,x
 sta $08
 lda baseHi,x
 adc #0
 sta $09
 cpx #4
 bcc static
 lda ticks
 and #8
 beq static
 clc
 lda $08
 adc #126
 sta $08
 bcc static
 inc $09
static:
 ldx row
 jsr blit
 ldx index
skip:
 dex
 bpl object
 rts
sound:
 lda noise
 beq silent
 tay
 ldx #6
tone:
 bit $c030
delay:
 dey
 bne delay
 ldy noise
 dex
 bne tone
silent:
 rts
; Shared C64 simulation with speaker event substitution.
init:
 lda #0
 sta noise
 ldx #38
local4: sta state,x
 dex
 bpl local4
 lda #$b7
 sta seed
 lda #3
 sta lives
 lda #32
 sta xpos
 lda #116
 sta xpos+1
 lda #202
 sta ypos
 lda #219
 sta ypos+1
wave:
 inc number
 lda number
 cmp #100
 bcc local26
 lda #1
 sta number
local26: lda #4
 sta remaining
 ldx #3
local29: lda seed
 asl
 bcc local33
 eor #$1d
local33: sta seed
 and #31
 clc
 adc low,x
 adc #1
 sta xpos+4,x
 lda depths,x
 sta ypos+4,x
 lda dirs,x
 sta drift,x
 dex
 bpl local29
 rts
tick:
 inc ticks
 lda #0
 sta noise
 ldx #1
pilot:
 lda input,x
 and #3
 cmp #1
 bne right
 lda xpos,x
 cmp #2
 bcc fire
 dec xpos,x
 dec xpos,x
 jmp fire
right:
 cmp #2
 bne fire
 lda xpos,x
 cmp #147
 bcs fire
 inc xpos,x
 inc xpos,x
fire:
 lda ypos+2,x
 bne fly
 lda input,x
 and #4
 beq next
 lda xpos,x
 sta xpos+2,x
 lda ypos,x
 sta ypos+2,x
 lda #28
 sta noise
fly:
 lda ypos+2,x
 sec
 sbc #7
 cmp #63
 bcs local89
 lda #0
local89: sta ypos+2,x
next:
 dex
 bpl pilot
; Each drone moves within its band. Alternate first collision test.
 ldx #3
drone:
 lda ypos+4,x
 bne alive
 jmp advance
alive:
 lda ticks
 and #1
 bne descend
 lda xpos+4,x
 clc
 adc drift,x
 sta xpos+4,x
 cmp low,x
 beq flip
 cmp high,x
 bne descend
flip:
 lda drift,x
 eor #255
 clc
 adc #1
 sta drift,x
descend:
; Each wave adds 1/8 pixel per tick until the speed cap.
 lda number
 cmp #17
 bcc local123
 lda #17
local123: clc
 adc #7
 sta speed
 lda frac,x
 clc
 adc speed
 pha
 and #7
 sta frac,x
 pla
 lsr
 lsr
 lsr
 clc
 adc ypos+4,x
 sta ypos+4,x
 cmp #222
 bcs breach
 lda ticks
 and #1
 tay
 jsr contact
 bcs hit
 tya
 eor #1
 tay
 jsr contact
 bcc advance
hit:
 lda #0
 sta ypos+2,y
 lda points,y
 clc
 adc #1
 sta points,y
 cmp #100
 bne local171
 lda #0
 sta points,y
 lda hundreds,y
 cmp #99
 bcc addhundred
 lda #99
 sta points,y
 bne local171
addhundred:
 adc #1
 sta hundreds,y
local171: lda #47
 sta noise
 bne effect
breach:
 dec lives
 lda #90
effect:
 sta noise
 lda #0
 sta ypos+4,x
 dec remaining
 lda lives
 beq done
advance:
 dex
 bmi local188
 jmp drone
local188: lda remaining
 bne done
 jmp wave
done:
 rts
contact:
 lda ypos+2,y
 sec
 sbc ypos+4,x
 clc
 adc #6
 cmp #18
 bcs miss
 lda xpos+2,y
 sec
 sbc xpos+4,x
 clc
 adc #5
 cmp #11
 bcs miss
 sec
 rts
miss:
 clc
 rts
depths: .byte 77,101,89,72
low: .byte 0,38,76,114
high: .byte 34,72,110,148
dirs: .byte 1,255,1,255
keys: .byte 1,10,4,12,19,11,23,9
actions: .byte 1,1,2,2,0,0,4,4
mode: .zero 1
noise: .zero 1
speed: .zero 1

index: .zero 1
row: .zero 1
offset: .zero 1
input: .zero 2
state: .zero 0
xpos: .zero 8
ypos: .zero 8
frac: .zero 4
drift: .zero 4
lives: .zero 1
seed: .zero 1
ticks: .zero 1
number: .zero 1
remaining: .zero 1
points: .zero 2
hundreds: .zero 2
auto: .zero 2
ttl: .zero 2
dir: .zero 2
mast: .text "  +    ORBITAL DEFENCE   /   IIE    +   "
title: .text "F R I E N D L Y   F I R E "
mission: .text " FOUR DRONES  /  TWO RIVALS  /  ONE SKY "
shields: .text "ONE POINT PER KILL. THREE LEAKS END IT. "
choice: .text "  SPACE  KEYBOARD     P  DUAL PADDLES   "
buttons: .text "  1  A S D / W           2  J K L / I   "
padhelp: .text "  LEFT  BRAKE  RIGHT   /   TOGGLE FIRE  "
brand: .text "  K0ADH   +   APPLE II LAB    /    01   "
guide: .text " A S D  W       R RESET       J K L  I  "
footer: .text " S/K BRAKE    W/I AUTO FIRE    Q TITLE  "
ending: .text "   ORBIT LOST    R RESTART    Q TITLE   "
stats: .text "P1 0000  WAVE 00  SHIELD +++   P2 0000  "
rowlo: .table lo
rowhi: .table hi
column: .table col
shifts: .table shift
baseLo: .byte <one,<two,<bolt,<bolt,<bug,<bug,<bug,<bug
baseHi: .byte >one,>two,>bolt,>bolt,>bug,>bug,>bug,>bug
one: .shape 081c1c2a6b7f362241
two: .shape 0849496b7f3e1c2241
bolt: .shape 080808080000000000
bug: .shape 22411c3e6b7f221400
flap: .shape 14083e7f557f224100
; Inline the inner loop to stay near the NTSC frame budget.
blit:
 .blit
 rts
