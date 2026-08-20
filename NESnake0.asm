  .inesprg 1   ; 1x 16KB PRG code
  .ineschr 1   ; 1x  8KB CHR data
  .inesmap 0   ; mapper 0 = NROM, no bank swapping
  .inesmir 1   ; background mirroring
  

;;;;;;;;;;;;;;;

    
  .bank 0
  .org $C000 
RESET:
  SEI          ; disable IRQs
  CLD          ; disable decimal mode
  LDX #$40
  STX $4017    ; disable APU frame IRQ
  LDX #$FF
  TXS          ; Set up stack
  INX          ; now X = 0
  STX $2000    ; disable NMI
  STX $2001    ; disable rendering
  STX $4010    ; disable DMC IRQs

vblankwait1:       ; First wait for vblank to make sure PPU is ready
  BIT $2002
  BPL vblankwait1

clrmem: ;$0480
  LDA #$00
  STA $0000, x
  STA $0100, x
  STA $0300, x
  ;STA $0480, x
  
  LDA #$01
  STA $0480, x
  LDA #$00
  
  STA $0500, x
  
  LDA #$03
  STA $0600, x
  LDA #$00
  
  STA $0700, x
  LDA #$FE
  STA $0200, x
  INX
  BNE clrmem

  ;init mem

  
  LDA #$06
  STA $04 ;snake speed
  LDA #$0f
  STA $05 ;snake timer
  LDA #$00
  STA $06 ;frame counter (to draw background)
  
  LDA #$C0 ;snake head
  STA $07
  LDA #$03
  STA $08
  
  LDA #$02
  STA $10 ;snake lenght
  
  LDA #$03 ;snake direction (0 = up 1 = left 2 = down 3 = right)
  STA $09
  
  LDA #$C5 ;snake tail
  STA $17
  LDA #$03
  STA $18
  
  
vblankwait2:      ; Second wait for vblank, PPU is ready after this
  BIT $2002
  BPL vblankwait2

LoadPalettes:
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$3F
  STA $2006             ; write the high byte of $3F00 address
  LDA #$00
  STA $2006             ; write the low byte of $3F00 address
  LDX #$00              ; start out at 0
LoadPalettesLoop:
  LDA palette, x        ; load data from address (palette + the value in x)
  STA $2007             ; write to PPU
  INX                   ; X = X + 1
  CPX #$20              ; Compare X to hex $10, decimal 16 - copying 16 bytes = 4 sprites
  BNE LoadPalettesLoop  ; Branch to LoadPalettesLoop if compare was Not Equal to zero
                        ; if compare was equal to 32, keep going down


;I disabled sprites for now
LoadSprites:
  LDX #$00              ; start at 0
LoadSpritesLoop:
  LDA sprites, x        ; load data from address (sprites +  x)
  STA $0200, x          ; store into RAM address ($0200 + x)
  INX                   ; X = X + 1
  CPX #$0C              ; Compare X to hex $10, decimal 16
  BNE LoadSpritesLoop   ; Branch to LoadSpritesLoop if compare was Not Equal to zero
                        ; if compare was equal to 16, keep going down
              
              
              
LoadBackground:
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$20
  STA $2006             ; write the high byte of $2000 address
  LDA #$00
  STA $2006             ; write the low byte of $2000 address
  
  LDA #$00 				;writes location of bakground at beginning of the zero page
  STA $01				;so that I can use it to loop the background
  LDA #$E0
  STA $02
  
  LDX #$00              
LoadBackgroundLoop:
  LDA [$01,X]     		
  STA $2007             ; write to PPU
  CMP #$ff
  BEQ LoadAttribute		;because I can't directly loop trough all the background I use a defined number that
  INC $01				;indicates when to stop loading the background (this means that tile "ff" can never be used
  LDA $01
  CMP #$00              
  BNE LoadBackgroundLoop 
  INC $02
  LDA $02
  CMP #$E4
  BNE LoadBackgroundLoop
              
			  
			  
              
LoadAttribute:
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$23
  STA $2006             ; write the high byte of $23C0 address
  LDA #$C0
  STA $2006             ; write the low byte of $23C0 address
  
  LDA #$c1 				;writes location of attributes at beginning of the zero page
  STA $01				;so that I can use it to loop the background
  LDA #$e3
  STA $02
  
  LDX #$00              
LoadAttributeLoop:
  LDA [$01,X]     		
  CMP #%00001000		;works just like the background: it reads until it finds the end attribute
  BEQ LoadAttributeEnd		
  STA $2007             
  INC $01				
  LDA $01
  CMP #$00              
  BNE LoadAttributeLoop 
  INC $02
  LDA $02
  CMP #$E6
  BNE LoadAttributeLoop

LoadAttributeEnd:
              
              
              
  LDA #%10010000   ; enable NMI, sprites from Pattern Table 0, background from Pattern Table 1
  STA $2000

  LDA #%00011110   ; enable sprites, enable background, no clipping on left side
  STA $2001


  JSR drawBorders ;draws borders
  
  ;JSR generateFood

Forever:
  JMP Forever     ;jump back to Forever, infinite loop
  
 

NMI:




  ;basically it loads the dynamic part of the background by dividing it in 4 parts
  ;and loading a part every frame
  
  
  LDA $0F
  BNE endDrawing2
  
  LDA $06
  BNE LoadBackground2part2
  BEQ LoadBackground2
  ;re-loads background
LoadBackground2:
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$21
  STA $2006             ; write the high byte of $2000 address
  LDA #$00
  STA $2006             ; write the low byte of $2000 address

  LDA #$04
  STA $06
  
  LDX #$00              
LoadBackgroundLoop2:	
  LDA dynamicBackground,x   
  STA $2007             ; write to PPU
  INX	 
  CPX #$60
  BNE LoadBackgroundLoop2
  
  
  JMP BackgroundLoop2End
  
endDrawing2:
  JMP endDrawing
  
LoadBackground2part2:

  CMP #$01
  BNE LoadBackground2part3

  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$21
  STA $2006             ; write the high byte of $2000 address
  LDA #$60
  STA $2006             ; write the low byte of $2000 address

  LDX #$60              
LoadBackgroundLoop2part2:	
  LDA dynamicBackground,x   
  STA $2007             ; write to PPU
  INX	 
  CPX #$C0
  BNE LoadBackgroundLoop2part2

  JMP BackgroundLoop2End

LoadBackground2part3:

  CMP #$02
  BNE LoadBackground2part4

  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$21
  STA $2006             ; write the high byte of $2000 address
  LDA #$C0
  STA $2006             ; write the low byte of $2000 address

  LDX #$00              
LoadBackgroundLoop2part3:	
  LDA dynamicBackground2,x   
  STA $2007             ; write to PPU
  INX	 
  CPX #$60
  BNE LoadBackgroundLoop2part3
  JMP BackgroundLoop2End
  
LoadBackground2part4:
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$22
  STA $2006             ; write the high byte of $2000 address
  LDA #$20
  STA $2006             ; write the low byte of $2000 address

  LDX #$60              
LoadBackgroundLoop2part4:	
  LDA dynamicBackground2,x   
  STA $2007             ; write to PPU
  INX	 
  CPX #$C0
  BNE LoadBackgroundLoop2part4
  ;writes last tile
  ;LDA $E501
  ;STA $2007  
BackgroundLoop2End:
  DEC $06
  
  LDA #$01
  STA $0f
  
  JMP skipGameLogic
endDrawing:
  LDA #$00
  STA $0f
  
  
  INC $2E ;generator
  LDA $2E
  CMP #$16
  BNE notreset
  LDA #$00
  STA $2E
notreset:

  INC $2F ;generator
  LDA $2F
  CMP #$0C
  BNE notreset2
  LDA #$00
  STA $2F
notreset2:
;backgroundloop ended
  LDA #$00
  STA $2003       ; set the low byte (00) of the RAM address
  LDA #$02
  STA $4014       ; set the high byte (02) of the RAM address, start the transfer

  ldx #$00


LatchController:
  LDA #$01
  STA $4016
  LDA #$00
  STA $4016       ; tell both the controllers to latch buttons


ReadA: 
  LDA $4016   ;unused A     
        
  

ReadB: 
  LDA $4016   ;unused B    
;  AND #$01
;  BEQ notPressedB 
;   
;  LDA $30
;  CMP #$00
;  BNE ReadBDone ;if not 0 skip;
;
;  CLC
;  ADC #$01
;  STA $30
  
  ;;timer check
  ;LDA $05
  ;CMP #$00
  ;BNE ReadBDone
  ;;moves
;  LDA $09
;  CLC
;  ADC #$01
;  CMP #$04
;  BNE skipReset
;  LDA #$00
;skipReset:
;  STA $09

;  JMP ReadDirectionDone
;notPressedB:
                  ; add instructions here to do something when button IS pressed (1)
;  LDA #$00
;  STA $30
  
;ReadBDone:        

  LDA $4016 ; unused select
  
  
  
ReadStart: 
  LDA $4016       
  AND #$01  
  BEQ ReadStartDone2  
                  ; add instructions here to do something when button IS pressed (1)

  LDA $03
  CMP #$01
  BEQ ReadStartDone2
  ;starts game
  
  ;LDA #$02
  ;STA dynamicBackground
  LDA #$0f
  STA $05 ;snake timer
  LDA #$01
  STA $03
  
  ;set up head
  LDA #$CF ;snake head
  STA $07
  LDA #$03
  STA $08
  ;setup tail
  LDA #$CD ;snake head
  STA $17
  LDA #$03
  STA $18
    
  LDA #$02
  STA $10 ;snake lenght
  
  LDA #$03 ;snake direction (0 = up 1 = left 2 = down 3 = right)
  STA $09
 
  JMP clrmem2
ReadStartDone2:
  JMP ReadStartDone 
clrmem2: ;$0480
  LDA #$00
  STA $0300,x
  STA $0380,x
  
  LDA #$01
  STA $0480,x
  
  LDA #$03
  STA $0600, x
  LDA #$00

  INX
  BNE clrmem2
  
  ;init mem
  JSR generateFood
  JSR drawBorders ;redraws borders
  
  ;hides start text ;attributes are
  ldx #$0
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering 
 
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$23
  STA $2006             ; write the high byte of $2000 address
  LDA #$F1
  STA $2006             ; write the low byte of $2000 address
  
  LDX #$00
  LDA #$FF
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  
  ;changes snake pallette
  ldx #$0
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering 
 
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$3F
  STA $2006             ; write the high byte of $2000 address
  LDA #$04
  STA $2006             ; write the low byte of $2000 address
  
  LDX #$00
  LDA #$0F
  STA $2007
  INX
  LDA #$0A
  STA $2007
  INX
  LDA #$1A
  STA $2007
  
  
  ldx #$1
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering
  ;resets score
  LDA #$00
  STA $0201
  LDA #$00
  STA $0205
  LDA #$00
  STA $0209
  
ReadStartDone:    

ReadUp: 
  LDA $4016       
  AND #$01
  BEQ ReadUpDone   
  LDA #$02
  CMP $09
  BEQ ReadUpDone
  
                  ; add instructions here to do something when button IS pressed (1)
  LDA #$00
  STA $09
  JMP ReadDirectionDone
ReadUpDone:
  
ReadDown: 
  LDA $4016       
  AND #$01
  BEQ ReadDownDone 
  LDA #$00
  CMP $09
  BEQ ReadDownDone  

                  ; add instructions here to do something when button IS pressed (1)
  LDA #$02
  STA $09
  JMP ReadDirectionDone
ReadDownDone:
  
ReadLeft: 
  LDA $4016       
  AND #$01
  BEQ ReadLeftDone 
  LDA #$03
  CMP $09
  BEQ ReadLeftDone  

                  ; add instructions here to do something when button IS pressed (1)
  LDA #$01
  STA $09
  JMP ReadDirectionDone
ReadLeftDone:  

ReadRight: 
  LDA $4016       
  AND #$01
  BEQ ReadRightDone   
  LDA #$01
  CMP $09
  BEQ ReadRightDone

                  ; add instructions here to do something when button IS pressed (1)
  LDA #$03
  STA $09
ReadRightDone:  
ReadDirectionDone:
  
gameLogic:


  ;checks if alive
  LDA $03
  CMP #$00
  BEQ endGameLogic
  ;waits for timer
  LDA $05
  CMP #$00
  BNE endGameLogic
  LDA $04
  STA $05
  ;game logic : : : : : :

  
  
  ;draws behind head
  LDA #$28
  STA [$07,x]
  
  ;emptys tail
  LDA #$00
  STA [$17,x]
  
  ;moves snake based on direction
  
  LDA $09
  BNE down
up:

  LDX #$01
  LDY #$20
  JSR incrementHead
  
  JMP endMove
down:
  CMP #$02
  BNE left
  
  LDA #$00
  LDX #$00
  LDY #$20
  JSR incrementHead

  JMP endMove
left:
  CMP #$01
  BNE right

  LDA #$00
  LDX #$01
  LDY #$01
  JSR incrementHead

  JMP endMove
right:
  CMP #$03
  BNE endMove

  LDA #$00
  LDX #$00
  LDY #$01
  JSR incrementHead

  JMP endMove 
endGameLogic:
  JMP endGameLogic2
;;;;;;;;;;;;;;;;;;;;;;;;;;;;
incrementHead: ;increments head by Y , if X = 1 then sub if x = 0 then add , A = 0 means head A = 1 means tail

  CMP #$00
  BEQ headMove
tailMove:
  CPX #$00
  BNE subTail
addTail:
  LDA $17
  STY $0A
  CLC
  ADC $0A
  BCC noOverflow3
  INC $18
noOverflow3:
  STA $17 
  RTS
subTail:
  LDA $17
  STY $0A
  SEC
  SBC $0A
  BCS noOverflow4
  DEC $18
noOverflow4:
  STA $17
  RTS
  
  
headMove:
  CPX #$00
  BNE subHead
addHead:
  LDA $07
  STY $0A
  CLC
  ADC $0A
  BCC noOverflow
  INC $08
noOverflow:
  STA $07 
  RTS
subHead:
  LDA $07
  STY $0A
  SEC
  SBC $0A
  BCS noOverflow2
  DEC $08
noOverflow2:
  STA $07
  RTS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;
endMove:


  ;skip if tail frozen
  LDA $0C
  CMP #$00
  BNE newHead

  JMP skipNewHead
newHead:

  LDX $10
  LDA $09
  STA $0600,x


  JMP endMove2
skipNewHead:

  LDX $10
  ;shift stack
  LDA $0600,x
stackLoop:
  DEX
  LDY $0600,x
  STA $0600,x
  TYA
  CPX #$00
  BNE stackLoop
  
  LDY $0600
  
  ;push head direction to body stack
  LDA $09
  LDX $10
  STA $0600,x
  
  ;moves tail based on direction
tailMoving:
  LDA $0C
  CMP #$00
  BNE endMove2
  

  TYA
  BNE down2
up2:
  LDA #$01
  LDX #$01
  LDY #$20
  JSR incrementHead
  
  JMP endMove2
down2:
  CMP #$02
  BNE left2
  
  LDA #$01
  LDX #$00
  LDY #$20
  JSR incrementHead

  JMP endMove2
left2:
  CMP #$01
  BNE right2

  LDA #$01
  LDX #$01
  LDY #$01
  JSR incrementHead

  JMP endMove2
right2:
  CMP #$03
  BNE endMove2

  LDA #$01
  LDX #$00
  LDY #$01
  JSR incrementHead

  JMP endMove2 
endMove2:
  LDA #$00
  STA $0C
  

  LDX #$00

  LDA [$07,x]
  
  ;checks if food
  CMP #$30
  BNE skipFood
  
  LDX $10
  LDA $09
  INX
  STA $0600,x
  LDX #$00
  
  ;eats
  JSR incrementScore
  JSR generateFood
  LDA #$00
  STA [$07,x]
  INC $10
  LDA #$01
  STA $0C
  LDA [$07,x]
skipFood:
  

  ;checks if dead
  CMP #$00
  BEQ skipDead
  

  ;dies
  LDA #$00
  STA $03
  
  
  ;shows text again
  ;hides start text ;attributes are
  ldx #$0
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering 
 
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$23
  STA $2006             ; write the high byte of $2000 address
  LDA #$F1
  STA $2006             ; write the low byte of $2000 address
  
  LDX #$00
  LDA #$AA
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  INX
  STA $2007
  
  
  ;changes snake pallette
  ldx #$0
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering 
 
  LDA $2002             ; read PPU status to reset the high/low latch
  LDA #$3F
  STA $2006             ; write the high byte of $2000 address
  LDA #$04
  STA $2006             ; write the low byte of $2000 address
  
  LDX #$00
  LDA #$10
  STA $2007
  INX
  STA $2007
  INX
  STA $2007

  
  
  ldx #$1
  stx $2000  ; disables NMI
  stx $2001  ; disables rendering  

   
  
skipDead:
  ;draws head
  LDX #$00
  LDA #$28
  STA [$07,x]
  
  ;draws tail
  LDX #$00
  LDA #$28
  STA [$17,x]

  
  JMP skipGameLogic
endGameLogic2:
  SEC
  SBC #$01
  STA $05
skipGameLogic:
  
  ;;This is the PPU clean up section, so rendering the next frame starts properly.
  LDA #%10010000   ; enable NMI, sprites from Pattern Table 0, background from Pattern Table 1
  STA $2000
  LDA #%00011110   ; enable sprites, enable background, no clipping on left side
  STA $2001
  LDA #$00        ;;tell the ppu there is no background scrolling
  STA $2005
  STA $2005
  
  RTI             ; return from interrupt
  
drawBorders:

  ;redraws borders
  LDX #$00
  LDY #$05
borderLoop:
  LDA #$25
  STA dynamicBackground,x
  INX
  STA dynamicBackground,x
  INX
  STA dynamicBackground,x
  INX
  LDA #$44
  STA dynamicBackground,x
  ;INX
  ;STA dynamicBackground,x
  
  


  TXA
  CLC
  ADC #$18
  TAX
  

  ;INX
  ;STA dynamicBackground,x
  LDA #$44
  INX
  STA dynamicBackground,x
  LDA #$25
  INX
  STA dynamicBackground,x
  INX
  STA dynamicBackground,x
  INX
  STA dynamicBackground,x
  INX
  TXA
  CPY #$00
  BEQ endBorderLoop
  DEY
  TAX
  JMP borderLoop
endBorderLoop:
  
  LDX #$00
  LDY #$05
borderLoop2:
  LDA #$25
  STA dynamicBackground2,x
  INX
  STA dynamicBackground2,x
  INX
  STA dynamicBackground2,x
  INX
  LDA #$44
  STA dynamicBackground2,x
  ;INX
  ;STA dynamicBackground2,x
  
  TXA
  CLC
  ADC #$18
  TAX
  
  ;INX
  ;STA dynamicBackground2,x
  LDA #$44
  INX
  STA dynamicBackground2,x
  LDA #$25
  INX
  STA dynamicBackground2,x
  INX
  STA dynamicBackground2,x
  INX
  STA dynamicBackground2,x
  INX
  TXA
  CPY #$00
  BEQ endBorderLoop2
  DEY
  TAX
  JMP borderLoop2
endBorderLoop2:

  RTS 
  
generateFood:

  ;DEBUG
  ;LDA #$12
  ;STA $2E
  ;LDA #$0B
  ;STA $2F
  
  ;DEBUG


  LDA #$03
  STA $21
  LDA #$00
  STA $20
  ;$20 $21 contains $0003 which is $0300
  
  LDX $2f
  BEQ endfoodloop1
foodloop1:
  LDA $20
  CLC
  ADC #$20
  STA $20
  BCC skipfoodcarry1
foodcarry1:
  INC $21
skipfoodcarry1:

  DEX
  BNE foodloop1
endfoodloop1

  LDA $20
  CLC
  ADC #$05
  STA $20

  LDX $2E
  BEQ endfoodloop2
foodloop2:
  LDA $20
  CLC
  ADC #$01
  STA $20
  BCC skipfoodcarry2
foodcarry2:
  INC $21
skipfoodcarry2:
  DEX
  BNE foodloop2
endfoodloop2
  
  ;check is free space
checkloop:

  LDA $20
  CLC
  ADC #$01
  STA $20
  BCC skipfoodcarry3
foodcarry3:
  INC $21
skipfoodcarry3:
  
  ;check if out of bounds
  LDA [$20,x]
  CMP #$01
  BNE notOutOfBounds
  LDA #$03
  STA $21
  LDA #$00
  STA $20
  JMP checkloop
  
notOutOfBounds:
  LDA [$20,x]
  CMP #$00
  BNE checkloop
  

  
  LDA #$30 ;food

  STA [$20,x]

  RTS

incrementScore:

  LDA $0201
  CLC
  ADC #$01
  CMP #$0A
  BEQ nextChar
  STA $0201
  RTS
nextChar:
  LDA #$00
  STA $0201
  LDA $0205
  CLC
  ADC #$01
  CMP #$0A
  BEQ nextChar2
  STA $0205
  RTS
nextChar2:
  LDA #$00
  STA $0205
  INC $0209


  RTS
  
  ;game vars:
  ; $03 = alive
  ; $04 = snake speed
  ; $05 = snake timer
;alive:
;  .db $00
;  
;snakeHead:
;  .db $00, $E0
;  
;snakeSpeed:
;  .db $10 ;the more , the slower
;snakeTimer:
;;  .db $10
 
;;;;;;;;;;;;;;  
  
  .INCLUDE "NESnake1.asm"
  
;;;;;;;;;;;;;;  
  
  
  .bank 2
  .org $0000
  .incbin "nesnake.chr"   ;includes 8KB graphics file from SMB1