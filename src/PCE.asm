

	IFND	LogEnabled	; default, or set with -DLogEnabled=x
LogEnabled=0
	ENDC



PCE_Init:
	LEA	Regs,A3
;	-=-=-=-=-=-=-=-=-=-=-=-		; Borra tabla base de datos.
	MOVE.L	A3,A0
	MOVE.W	#($400/4)-1,D0
	BSR	BorraMem
;	-=-=-=-=-=-=-=-=-=-=-=-

	BSR	IO_Init
	IFEQ	NO_PSGWAVE
	JSR	PSGReset	; PSG registers and wave RAM of the last game
	ENDC

	BSR	CPU_Init


	RTS


;	A0.L : Cardtridge Address
PCE_SetCardtridge:
	BSR	IO_SetCardtridge
	IFEQ	NO_CD
	JSR	CdPowerOn		; a disc in: CD RAM banks, the unit reset
	ENDC

	MOVEM.L	InitReg(PC),D0-D7/A0-A6


	MOVE.W	([PagRead+(7*4).W,A3],$FFFE.L),D1
	ROR.W	#8,D1

	MOVE.L	D1,A5
	LSR.W	#8,D1
	LSR.B	#5,D1
	ADD.L	PagRead(A3,D1.W*4),A5
	LEA	Restas(A3,D1.W*8),A2

	ST	IFF(A3)

	RTS


; LOOPBSR routine,x<loop>: BSR; from the SuperGrafx's loop (S), which is too far away for that, JSR
LOOPBSR:	MACRO
	IFC	"\2","xS"
	JSR	\1
	ELSE
	BSR	\1
	ENDC
	ENDM

; VDCLINE loop,vdc: a VDC's raster IRQ, vblank and SAT DMA end at the start of a line (vdc = 2: the SuperGrafx's
; second one). PCELOOP: the frame loop; PCELOOP S (Sgx.asm) is the SuperGrafx's, with both VDCs.
VDCLINE:	MACRO
; RasterInt check
	BTST	#2,VDP_Regs\2+1+(5*2)	; (Están invertidos)
	BEQ.S	noRasterInt\@
	MOVE.W	VDP_Regs\2+(6*2),D2
	sub.W	#64,D2
	AND.W	#$03FF,D2
	CMP.W	D0,D2
	BNE.S	noRasterInt\@
	OR.B	#STATUS_RASTER_INT,Status\2(A3)
	OR.B	#IRQ1_INT,IRQ_Pending(A3)
	IFEQ	NO_VDLATE|NO_VDCDMA
	MOVE.W	D0,RrLine\2
	ENDC
noRasterInt\@:


; vBlankInt check
	IFEQ	NO_VDCDMA
	MOVE.W	VDP_Regs\2+($0D*2),D2	; vblank after the last display line: VDW + 1
	AND.W	#$01FF,D2
	ADDQ.W	#1,D2
	CMP.W	#128,D2			; R0D not set yet or past the frame: line 251
	BCS.S	.vdOld
	CMP.W	#263,D2
	BCS.S	.vdCmp
.vdOld:	MOVE.W	#(240+11),D2
.vdCmp:	MOVE.W	D2,VblLine\2
	CMP.W	D2,D0
	IFEQ	NO_VDLATE
; RCR on the vblank line: the raster IRQ comes first, the vblank later in that line, as two IRQs
; (fumobinning's handler looks at RR and, only without it, at VD). One line on: the next PCE line.
	BEQ.S	.vdNow
	CMP.W	VdLate\2,D0
	BNE.S	.vdNo
	MOVE.W	#-1,VdLate\2
	BRA.S	.vdRun
.vdNow:	CMP.W	RrLine\2,D0
	BNE.S	.vdRun
	MOVE.W	#-1,RrLine\2
	IFEQ	NO_VDMID
	ST	VdMid\2			; VD part way into this line, after the RR's IRQ (below)
	ELSE
	ADDQ.W	#1,D2
	MOVE.W	D2,VdLate\2
	ENDC
	BRA.S	.vdNo
.vdRun:
	ELSE
	BNE.S	.vdNo
	ENDC
	LOOPBSR	VdcVblank\2,x\1
.vdNo:	TST.B	SatbWait\2		; the SAT DMA ends a few lines into the vblank
	BEQ.S	noVblankInt\@
	SUBQ.B	#1,SatbWait\2
	BNE.S	noVblankInt\@
	BTST	#0,VDP_Regs\2+1+($0F*2)
	BEQ.S	noVblankInt\@
	OR.B	#$08,Status\2(A3)
	OR.B	#IRQ1_INT,IRQ_Pending(A3)
	ELSE
	BTST	#3,VDP_Regs\2+1+(5*2)	; (Están invertidos)
	BEQ.S	noVblankInt\@
	IFEQ	NO_VBLLINE
	MOVE.W	VDP_Regs\2+($0D*2),D2	; vblank after the last display line: VDW + 1
	AND.W	#$01FF,D2		; (as Mesen: R-Type 240, HuCNoid/Atlantean 224)
	ADDQ.W	#1,D2
	CMP.W	#128,D2			; R0D not set yet or past the frame: line 251 as before
	BCS.S	.vbOld
	CMP.W	#263,D2
	BCS.S	.vbCmp
.vbOld:	MOVE.W	#(240+11),D2
.vbCmp:	CMP.W	D2,D0			; vBlank Interrupt?
	BNE	noVblankInt\@
	ELSE
	CMP.W	#(240+11),D0		; vBlank Interrupt?
	BNE.S	noVblankInt\@
	ENDC
	OR.B	#STATUS_VBLANK_INT,Status\2(A3)
	OR.B	#IRQ1_INT,IRQ_Pending(A3)

	IFEQ	NO_SATBWRAP
	MOVEM.L	D0/D1/A0/A1,-(SP)	; SAT from VRAM word SATB on, wrapping at
	lea	VRAM\2,A0			; the end of VRAM as the VDC does
	move.w	VDP_Regs\2+($13*2),d1
	lea	SpriteCoor\2,A1
	move.w	#(256)-1,D0
.loopw:
	and.w	#$7FFF,d1
	move.w	(a0,d1.w*2),(a1)+
	addq.w	#1,d1
	dbf	d0,.loopw
	MOVEM.L	(SP)+,D0/D1/A0/A1
	ELSE
	MOVEM.L	D0/A0/A1,-(SP)

	lea	VRAM\2,A0
	add.w	VDP_Regs\2+($13*2),A0
	add.w	VDP_Regs\2+($13*2),A0
	lea	SpriteCoor\2,A1
	move.w	#(64)-1,D0
.loop:
	move.l	(A0)+,(A1)+
	move.l	(A0)+,(A1)+
	dbf	d0,.loop

	MOVEM.L	(SP)+,D0/A0/A1
	ENDC
	ENDC
noVblankInt\@:
	ENDM

PCELOOP:	MACRO
	IFEQ	NO_VBLUNIT|NO_VDCDMA
; PCE_FrameTop: line 0 of a PCE frame, in the middle of an emulated frame that
; began at the last vblank line. What the vblank lines wrote before this is the
; state the frame starts with, so the line logs start again here. D0/D1 kept.
PCE_FrameTop\1:
	IFEQ	NO_SATLAG
	MOVEM.L	D2/A0/A1,-(SP)		; the SAT this frame shows: the one DMA'd at the last vblank
	LEA	SpriteCoor,A0
	LEA	SatShown,A1
	MOVEQ	#(64*8)/16-1,D2
.sat:	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	DBF	D2,.sat
	MOVEM.L	(SP)+,D2/A0/A1
	ENDC
	clr.w	ScanLine(A3)
	ST	UnitWrapped
	MOVEM.L	D0-D4/A0,-(SP)
	move.l	ScrollChangesNow(A3),a0
	move.l	a0,ScrollChangesIndex(A3)
	move.w	#-1,(a0)
	IFEQ	NO_RTG
	IFEQ	NO_RTGPAL
	CLR.W	RtgPLN			; RtgFrame undoes only the colour writes after line 0
	ENDC
	MOVE.B	VDP_Regs+(5*2)+1,RtgCRStart
	CLR.W	RtgCRN
	IFEQ	NO_DOTMIX
	JSR	RtgHTTop
	ENDC
	ENDC
	IFEQ	NO_BGLINE|NO_BGMASK
	JSR	BgLogTop
	ENDC
	IFEQ	NO_SIX
	JSR	SixFrame		; two-button or six-button reads this frame
	ENDC
	IFNE	AutoPress
	IFEQ	AutoPressHost
	JSR	AutoPressBits		; pad bits for this PCE frame
	MOVE.B	D1,AutoPressCur
	MOVE.B	D1,JoyX(A3)
	IFNE	SixTest
	JSR	AutoSix
	ENDC
	ENDC
	ENDC
	MOVEQ	#0,D1			; (not 7: a full entry)
	LOOPBSR	logScrollXY,x\1
	IFC	"\1","S"
	JSR	SgxFrameTop
	ENDC
	MOVEM.L	(SP)+,D0-D4/A0
	RTS
	IFC	"\1",""
UnitStart:	DC.W	0		; first line of the next emulated frame
UnitLine:	DC.W	0		; lines run in this one (DDA samples by line)
UnitWrapped:	DC.B	0		; line 0 passed in this one
	EVEN
	ENDC
	ENDC

PCE_Start\1:
	IFEQ	NO_VBLUNIT|NO_VDCDMA
	MOVE.W	UnitStart,D0		; on from the line after the last frame's (the PCE vblank line)
	MOVE.L	#263+64-1,D1		; at most: the frame ends at the vblank line after line 0
	SF	UnitWrapped
	CLR.W	UnitLine
	TST.W	D0
	BNE.S	PCE_StaBuc\1
	BSR	PCE_FrameTop\1
	ELSE

	MOVEQ.L	#0,D0
	MOVE.L	#263-1,D1	; Total number of vertical scan-lines (0 to 223 = Screen, 224 to end = border)

	IFEQ	NO_SATLAG
	MOVEM.L	D2/A0/A1,-(SP)		; the SAT this frame shows: the one DMA'd at the last vblank
	LEA	SpriteCoor,A0
	LEA	SatShown,A1
	MOVEQ	#(64*8)/16-1,D2
.sat:	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	DBF	D2,.sat
	MOVEM.L	(SP)+,D2/A0/A1
	ENDC
	clr.w	ScanLine(A3)
	bsr	logScrollXY

	ENDC
PCE_StaBuc\1:
	IFEQ	NO_VBLUNIT|NO_VDCDMA
	CMP.W	#263,D0
	BCS.S	.vuIn
	MOVEQ	#0,D0
	BSR	PCE_FrameTop\1		; line 0 of the next PCE frame
.vuIn:
	ENDC
	MOVEM.W	D0/D1,-(SP)

	move.w	d0,ScanLine(A3)


	IFC	"\1","S"
	VDCLINE	S
	ELSE
	VDCLINE	P
	ENDC
	IFC	"\1","S"
	VDCLINE	S,2
	JSR	SgxLine			; sprite overflow, and IRQ1 as long as either VDC asks
	ENDC



	IFEQ	NO_CYC455
	MOVE.W	#455,D0		; 7.16 MHz / 15.73 kHz = 455 CPU cycles per scan-line
	IFEQ	NO_CSL
	TST.B	CpuSlow
	BEQ.S	.fast
	MOVE.W	#114,D0		; CSL: 1.79 MHz, 455 / 4
.fast:
	ENDC
	ELSE
	MOVE.W	#340,D0		; CPU Cycles to process in one vertial scan-line
	ENDC
	IFNE	LogPCs
	MOVE.W	2(SP),D1		; the line (MOVEM.W D0/D1 above)
	AND.W	#31,D1
	BNE.S	.nopc
	MOVE.W	2(SP),D1
	LSR.W	#5,D1
	MOVE.L	D0,-(SP)
	MOVE.L	A5,D0
	SUB.W	(A2),D0
	MOVE.W	D0,(LogPCbuf,D1.W*2)
	MOVE.L	(SP)+,D0
.nopc:
	ENDC
	IFEQ	NO_BLKTIME
	TST.L	BlkDebt			; a block transfer still running?
	BEQ.S	.nodebt
	JSR	BlkPay
	TST.W	D0
	BEQ	.blkLine
.nodebt:
	ENDC
	IFEQ	NO_VDMID|NO_VDLATE|NO_VDCDMA
; RR and VD on one line: Mesen raises VD about 190 CPU cycles after the RR (raster IRQ at hclock
; ~1190, VD at ~396 of the next line), so the RR's handler runs first and VD is an IRQ of its own
; (Power Tennis: RR on every line, the handler takes the RR path whenever RR is set).
	IFC	"\1","S"
	MOVE.B	VdMid,D1
	OR.B	VdMid2,D1
	ELSE
	TST.B	VdMid
	ENDC
	BEQ.S	.noMid
	SUB.W	#455-190,D0		; the cycles before VD (fewer after a block transfer)
	BLS.S	.midNow
	LOOPBSR	CPU_Loop,x\1
	IFEQ	NO_CLIDELAY
.midCli:
	MOVE.W	CliRest,D0
	BEQ.S	.midNow
	CLR.W	CliRest
	LOOPBSR	CPU_Loop,x\1
	BRA.S	.midCli
	ENDC
.midNow:
	IFC	"\1","S"
	JSR	SgxMidVbl
	ELSE
	CLR.B	VdMid
	BSR	VdcVblank
	ENDC
	MOVE.W	#455-190,D0
.noMid:
	ENDC
	LOOPBSR	CPU_Loop,x\1
	IFEQ	NO_CLIDELAY
.cliRest:
	MOVE.W	CliRest,D0		; a CLI with an IRQ waiting cut the line
	BEQ.S	.cliNo
	CLR.W	CliRest
	LOOPBSR	CPU_Loop,x\1
	BRA.S	.cliRest
.cliNo:
	ENDC
	IFEQ	NO_BLKTIME
.blkLine:
	IFEQ	NO_VDMID|NO_VDLATE|NO_VDCDMA
	IFC	"\1","S"
	JSR	SgxMidVbl		; the whole line went to a block transfer
	ELSE
	TST.B	VdMid			; the whole line went to a block transfer
	BEQ.S	.noMid2
	CLR.B	VdMid
	BSR	VdcVblank
	ENDC
.noMid2:
	ENDC
	ENDC
	IFEQ	NO_TIMER
	LOOPBSR	TimerLine,x\1
	ENDC
	IFEQ	NO_CD
	JSR	CdLine
	ENDC


	MOVEM.W	(SP)+,D0/D1
	ADDQ.W	#1,D0
	IFEQ	NO_VBLUNIT|NO_VDCDMA
	CMP.W	#262,UnitLine		; (a longer one, VDW changed: its last lines share slot 262)
	BCC.S	.vuCap
	ADDQ.W	#1,UnitLine
.vuCap:	TST.B	UnitWrapped
	BEQ.S	.vuGo
	CMP.W	VblLine,D0		; the vblank line: the next frame starts here
	BCC.S	.vuEnd
.vuGo:	DBF	D1,PCE_StaBuc\1
.vuEnd:	MOVE.W	D0,UnitStart
	ELSE
	DBF	D1,PCE_StaBuc\1
	ENDC



	IFEQ	NO_CRVIS|NO_RTG
	MOVEM.L	D0/D2/A0,-(SP)		; CrVis: the CR at line 0 OR every CR write made above line 224
	MOVE.B	RtgCRStart,D2
	MOVE.W	RtgCRN,D0
	LEA	RtgCRList,A0
	BRA.S	.cv2
.cv1:	CMP.W	#224,(A0)
	BCC.S	.cv3
	OR.B	3(A0),D2
	ADDQ.L	#4,A0
.cv2:	DBF	D0,.cv1
.cv3:	AND.B	#$C0,D2
	MOVE.B	D2,CrVis
	MOVEM.L	(SP)+,D0/D2/A0
	ENDC
	lea	Regs,A3
	IFEQ	NO_BGLINE|NO_BGMASK
	JSR	BgLogSwap		; before the scroll list is offered to the vblank
	ENDC
	movem.l	ScrollChangesNow(a3),d0/d1
	exg.l	d0,d1
	movem.l	d0/d1,ScrollChangesNow(a3)


	move.l	d1,ScrollChangesToRender(a3)
	move.l	d0,ScrollChangesIndex(a3)
	move.w	#-1,(d0.l)
	IFC	"\1","S"
	JSR	SgxFrameEnd
	ENDC


	moveq	#0,d0
	moveq	#0,d1

	RTS



	ENDM
	PCELOOP

; ------------------------------------> Borra memoria. (A0=Dir.MEM) D0.w=(x/4)-1
	CNOP	0,8
BorraMem:
	CLR.L	(A0)+
	DBF	D0,BorraMem
	RTS
; ------------------------------------<



	CNOP	0,8
InitReg:
	IFEQ	NO_SPINIT
	DC.L	0,0,$0100,0,0,0,$0100,0	; D0-D7 (D6: SP = 0)
	ELSE
	DC.L	0,0,$0100,0,0,0,$01FF,0	; D0-D7
	ENDC
	DC.L	0			; A0
	DC.L	0			; A1
	DC.L	Regs+Restas+(4*8)	; A2
	DC.L	Regs			; A3
	DC.L	0			; A4
	DC.L	0			; A5
	IFEQ	NO_SPINIT
	DC.L	IRAM+$0101		; A6 = $2100 + SP + 1
	ELSE
	DC.L	IRAM+$01FF		; A6
	ENDC




;	-=========-
;	 Variables
;	-=========-

PagRead = -$40
PagWrite = -$20
Restas = -$80
Desbor = -$C0-Restas

Status = $7
TipoIntOr = $11

DirVRAM = $4
DirSRAM = $6

VFF = $50
BFF = $51
DFF = $52
IFF = $53

LeeVROMSkip = $9

JoyCnt = $A
JoyX = $B
KeyX = $10

CoorS = $C
CoorX = $D
CoorY = $E

SalirMenu = $F

MapROMBase = $14
MaskROM = $18
MaskROM2 = $1A
MaskVROM = $1C

ScanLine = $1E

TabMap = $20
ArcSlot = $58		; 8 bytes, a slot each: 1 = slot 0 (the I/O page check), $80 = an Arcade Card bank, else 0

Cycles = $0;

IRQ_Enabled = $2A
IRQ_Pending = $2B

VDP_Index = $2C

PAL_Index = $2E
PAL_Data = $30

TnnCyclesCount = $32

ScrollChangesNow = $40
ScrollChangesNext = $44
ScrollChangesIndex= $48
ScrollChangesToRender = $4C
	IFEQ	NO_SGX
Status2 = $60			; the SuperGrafx's second VDC
VDP_Index2 = $61
ScrollChangesNow2 = $64
ScrollChangesNext2 = $68
ScrollChangesIndex2 = $6C
	ENDC



	CNOP	0,8

	DS.L	2		; -$C0(A3)	Desbor  [-$40(Restas)]
	DS.L	2		; -$B8(A3)
	DS.L	2		; -$B0(A3)
	DS.L	2		; -$A8(A3)
	DS.L	2		; -$A0(A3)
	DS.L	2		; -$98(A3)
	DS.L	2		; -$90(A3)
	DS.L	2		; -$88(A3)

	DS.L	2		; -$80(A3)	Restas
	DS.L	2		; -$78(A3)
	DS.L	2		; -$70(A3)
	DS.L	2		; -$68(A3)
	DS.L	2		; -$60(A3)
	DS.L	2		; -$58(A3)
	DS.L	2		; -$50(A3)
	DS.L	2		; -$48(A3)


	DC.L	0		; -$40(A3)	PagRead
	DC.L	0		; -$3C(A3)
	DC.L	0		; -$38(A3)
	DC.L	0		; -$34(A3)
	DC.L	0		; -$30(A3)
	DC.L	0		; -$2C(A3)
	DC.L	0		; -$28(A3)
	DC.L	0		; -$24(A3)

	DC.L	0		; -$20(A3)	PagWrite
	DC.L	0		; -$1C(A3)
	DC.L	0		; -$18(A3)
	DC.L	0		; -$14(A3)
	DC.L	0		; -$10(A3)
	DC.L	0		; -$0C(A3)
	DC.L	0		; -$08(A3)
	DC.L	0		; -$04(A3)
Regs:
	DC.W	0	;     (A3)	Cycles
	DC.B	0	;   $2(A3)
	DC.B	0	;   $3(A3)
	DC.W	0	;   $4(A3)	DirVRAM
	DC.B	0	;   $6(A3)	DirSRAM
	DC.B	0	;   $7(A3)	Status
	DC.B	0	;   $8(A3)
	DC.B	0	;   $9(A3)	LeeVROMSkip
	DC.B	0	;   $A(A3)	JoyCnt
	DC.B	0	;   $B(A3)	JoyX
	DC.B	0	;   $C(A3)	CoorS
	DC.B	0	;   $D(A3)	CoorX
	DC.B	0	;   $E(A3)	CoorY
	DC.B	0	;   $F(A3)	SalirMenu
	DC.B	0	;  $10(A3)	KeyX
	DC.B	0	;  $11(A3)	TipoIntOr
	DC.B	0	;  $12(A3)
	DC.B	0	;  $13(A3)
	DC.L	0	;  $14(A3)	MapROMBase
	DC.W	0	;  $18(A3)	MaskROM
	DC.W	0	;  $1A(A3)	MaskROM2
	DC.W	0	;  $1C(A3)	MaskVROM
	DC.W	0	;  $1E(A3)	ScanLine

	DS.B	8	;  $20(A3)	TabMap

	DC.W	0	;  $28(A3)
	DC.B	0	;  $2A(A3)	IRQ_Enabled
	DC.B	0	;  $2B(A3)	IRQ_Pending

	DC.B	0	;  $2C(A3)	VDP_Index
	DC.B	0	;  $2D(A3)

	DC.W	0	;  $2E(A3)	PAL_Index
	DC.W	0	;  $30(A3)	PAL_Data

	DC.W	0	;  $32(A3)	TnnCyclesCount
	DC.L	0	;  $34(A3)
	DC.L	0	;  $38(A3)
	DC.L	0	;  $3C(A3)

	DC.L	0	;  $40(A3)	ScrollChangesNow
	DC.L	0	;  $44(A3)	ScrollChangesNext
	DC.L	0	;  $48(A3)	ScrollChangesIndex
	DC.L	0	;  $4C(A3)	ScrollChangesToRender

	DC.B	0	;  $50(A3)	VFF
	DC.B	0	;  $51(A3)	BFF
	DC.B	0	;  $52(A3)	DFF
	DC.B	0	;  $53(A3)	IFF
	IFEQ	NO_ARCADE
	DS.B	4	;  $54(A3)
	DC.B	1,0,0,0,0,0,0,0	;  $58(A3)	ArcSlot
	ENDC


FRegs:	DS.B	$400-(FRegs-Regs)
;	 -----------------------------------------------------------
;	**  Tablas de instrucciones del 6510 Simulado por MC68020  **
;	 -----------------------------------------------------------
Instr:
	DC.L	BRKnn,ORAix,SXYnn,ST0nn,TSBzp,ORAzp,ASLzp,RMB0	; 00
	DC.L	PHPnn,ORAin,ASLra,JAMnn,TSBab,ORAab,ASLab,BBR0	; 08
	DC.L	BPLnn,ORAiy,ORAim,ST1nn,TRBzp,ORAzx,ASLzx,RMB1	; 10
	DC.L	CLCnn,ORAay,INCra,JAMnn,TRBab,ORAax,ASLax,BBR1	; 18
	DC.L	JSRnn,ANDix,SAXnn,ST2nn,BITzp,ANDzp,ROLzp,RMB2	; 20
	DC.L	PLPnn,ANDin,ROLra,JAMnn,BITab,ANDab,ROLab,BBR2	; 28
	DC.L	BMInn,ANDiy,ANDim,JAMnn,BITzx,ANDzx,ROLzx,RMB3	; 30
	DC.L	SECnn,ANDay,DECra,JAMnn,BITax,ANDax,ROLax,BBR3	; 38
	DC.L	RTInn,EORix,SAYnn,TMAnn,BSRnn,EORzp,LSRzp,RMB4	; 40
	DC.L	PHAnn,EORin,LSRra,JAMnn,JMPab,EORab,LSRab,BBR4	; 48
	DC.L	BVCnn,EORiy,EORim,TAMnn,CSLnn,EORzx,LSRzx,RMB5	; 50
	DC.L	CLInn,EORay,PHYnn,JAMnn,JAMnn,EORax,LSRax,BBR5	; 58
	DC.L	RTSnn,ADCix,CLAnn,JAMnn,STZzp,ADCzp,RORzp,RMB6	; 60
	DC.L	PLAnn,ADCin,RORra,JAMnn,JMPid,ADCab,RORab,BBR6	; 68
	DC.L	BVSnn,ADCiy,ADCim,TIInn,STZzx,ADCzx,RORzx,RMB7	; 70
	DC.L	SEInn,ADCay,PLYnn,JAMnn,JMPax,ADCax,RORax,BBR7	; 78
	DC.L	BRAnn,STAix,CLXnn,TSTzp,STYzp,STAzp,STXzp,SMB0	; 80
	DC.L	DEYnn,BITin,TXAnn,JAMnn,STYab,STAab,STXab,BBS0	; 88
	DC.L	BCCnn,STAiy,STAim,TSTab,STYzx,STAzx,STXzy,SMB1	; 90
	DC.L	TYAnn,STAay,TXSnn,JAMnn,STZab,STAax,STZax,BBS1	; 98	(9C,9E)
	DC.L	LDYin,LDAix,LDXin,TSTzx,LDYzp,LDAzp,LDXzp,SMB2	; A0
	DC.L	TAYnn,LDAin,TAXnn,JAMnn,LDYab,LDAab,LDXab,BBS2	; A8
	DC.L	BCSnn,LDAiy,LDAim,TSTax,LDYzx,LDAzx,LDXzy,SMB3	; B0
	DC.L	CLVnn,LDAay,TSXnn,JAMnn,LDYax,LDAax,LDXay,BBS3	; B8
	DC.L	CPYin,CMPix,CLYnn,TDDnn,CPYzp,CMPzp,DECzp,SMB4	; C0
	DC.L	INYnn,CMPin,DEXnn,JAMnn,CPYab,CMPab,DECab,BBS4	; C8
	DC.L	BNEnn,CMPiy,CMPim,TINnn,CSHnn,CMPzx,DECzx,SMB5	; D0
	DC.L	CLDnn,CMPay,PHXnn,JAMnn,JAMnn,CMPax,DECax,BBS5	; D8
	DC.L	CPXin,SBCix,JAMnn,TIAnn,CPXzp,SBCzp,INCzp,SMB6	; E0
	DC.L	INXnn,SBCin,NOPnn,JAMnn,CPXab,SBCab,INCab,BBS6	; E8
	DC.L	BEQnn,SBCiy,SBCim,TAInn,SETnn,SBCzx,INCzx,SMB7	; F0
	DC.L	SEDnn,SBCay,PLXnn,JAMnn,JAMnn,SBCax,INCax,BBS7	; F8


;   ---------------------------------------------------------------------
	DS.L	20
;   ---------------------------------------------------------------------

	CNOP	0,8

SpriteCoor:	DS.B	(64*8)
	IFEQ	NO_SATLAG
SatShown:	DS.B	(64*8)		; SpriteCoor as the frame began (PCE_Start): what its picture shows
	ENDC

	CNOP	0,8

	INCLUDE "CPU.asm"


	INCLUDE	"IO.asm"
	IFEQ	NO_SGX
	INCLUDE	"Sgx.asm"		; the SuperGrafx
	ENDC
	IFEQ	NO_CD
	INCLUDE	"CD.asm"
	ENDC


	CNOP	0,8
