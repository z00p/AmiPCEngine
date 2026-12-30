; Sgx.asm: the SuperGrafx (NO_SGX=1: none of it). A PC Engine with a second HuC6270 VDC (VDC2: 64 KB of VRAM and a
; sprite table of its own), a HuC6202 VPC that mixes the two finished pictures, and 32 KB of work RAM.
;
; A PC Engine game runs none of this: two flag tests a frame (Main.asm), and SgxPrep leaves the I/O code as it is.
; For a SuperGrafx game SgxPrep turns the first instructions of the VDC's read and write code into jumps here, SgxInit
; gives ST0-ST2 and TAM handlers of their own, the frame runs in PCE_StartS (PCELOOP S) and is drawn by RtgFrameS
; (SgxRtg.asm). The VDC code itself is the PC Engine's, a second time with names ending in 2 (the macros' \1).
;
; Facts: drhelius's turbo-tests (huc6202.md, dual tests) and runs in Mesen.

; ---- the I/O page, $0000-$03FF: address & $1F. $00-$07 VDC1, $08-$0F VPC, $10-$17 VDC2, $18-$1F nothing ($FF)
	CNOP	0,4
SgxRead:				; D0 = offset, value to (A4)
	AND.W	#$1F,D0
	CMP.W	#8,D0
	BCC.S	.hi
	AND.W	#3,D0
	BEQ.S	.st1
	JMP	VdcRdIn			; past the jump SgxPrep put there
.st1:	MOVE.B	Status(A3),(A4)		; VDC1's status; IRQ1 stays while VDC2 asks for it
	AND.B	#$7F,(A4)
	AND.B	#STATUS_RESET_ALL_INT_REQUEST,Status(A3)
	BRA.S	SgxIrq
.hi:	SUB.W	#$10,D0
	BCS.S	.vpc
	CMP.W	#8,D0
	BCS	readIO_0000_03FF2
	MOVE.B	#$FF,(A4)
	RTS
.vpc:	MOVE.B	(VpcReg+8.L,D0.W),(A4)	; D0 = -8..-1
	RTS

; IRQ1 is asked for as long as either VDC's status has a request. D0 used.
SgxIrq:	MOVE.B	Status(A3),D0
	OR.B	Status2(A3),D0
	AND.B	#$3F,D0
	BNE.S	.on
	BCLR	#1,IRQ_Pending(A3)
	RTS
.on:	BSET	#1,IRQ_Pending(A3)
	RTS

	CNOP	0,4
SgxWrite:				; D0 = offset, value at (A4)
	AND.W	#$1F,D0
	CMP.W	#8,D0
	BCC.S	.hi
	AND.W	#3,D0
	BNE.S	.w1
	JMP	writeIO_0000
.w1:	JMP	VdcWrIn
.hi:	SUB.W	#$10,D0
	BCS.S	.vpc
	CMP.W	#8,D0
	BCS	writeIO_0000_03FF2
	RTS
.vpc:	MOVE.B	(VpcMask+8.L,D0.W),D1	; bits that do not exist read 0
	AND.B	(A4),D1
	MOVE.B	D1,(VpcReg+8.L,D0.W)
	CMP.W	#-2,D0
	BCS.S	VpcLog			; $08-$0D: the picture, from the next line
	RTS
VpcMask:	DC.B	$FF,$FF,$FF,$03,$FF,$03,$01,$00
VpcReg:		DC.B	$11,$11,0,0,0,0,0,0	; $08-$0F: window rules (2), widths (2 x 2, low first), ST0-2's VDC, -

; VpcLog: a write to $08-$0D: the line it was made on and the six registers after it. The VPC takes them at the
; horizontal sync, so they show from the next line. A write on the same line replaces the entry. All registers kept.
VPCMAX = 264
VpcLog:	MOVEM.L	D0/A0,-(SP)
	MOVE.W	VpcN,D0
	LEA	VpcList,A0
	LEA	(A0,D0.W*8),A0
	BEQ.S	.new
	MOVE.W	-8(A0),D0
	CMP.W	ScanLine(A3),D0
	BNE.S	.nx
	SUBQ.L	#8,A0
	BRA.S	.put
.nx:	MOVE.W	VpcN,D0
.new:	CMP.W	#VPCMAX,D0
	BCC.S	.x
	ADDQ.W	#1,VpcN
.put:	MOVE.W	ScanLine(A3),(A0)+
	MOVE.L	VpcReg,(A0)+
	MOVE.W	VpcReg+4,(A0)
.x:	MOVEM.L	(SP)+,D0/A0
	RTS
VpcN:		DC.W	0

; ---- ST0, ST1, ST2: to VDC1, or to VDC2 while bit 0 of $0E is set (these three only; ordinary writes go by address)
SGXST:	MACRO
	LEA	IOAM+\1,A4
	TST.B	VpcReg+6
	BEQ.S	.v1
	LEA	IOAM+$10+\1,A4
.v1:	MOVE.B	(A5)+,(A4)
	JSR	WriteIO
	NextOP	4
	ENDM
	CNOP	0,4
SgxST0:	SGXST	0
SgxST1:	SGXST	2
SgxST2:	SGXST	3

	IFEQ	NO_SGXPLP
; ---- PLP, as PLPnn, but an IRQ that waited for I to go clear comes in after the next instruction, as after CLI (CLInn).
; At the next line it is up to a line late: patched games put PHP, SEI .. PLP round their writes to both VDCs, and one with a
; raster IRQ on every line (Out Run's road) then misses the next one, and the rest of the picture with it.
	CNOP	0,4
SgxPLP:	MOVE.B	(A6)+,D3
	MOVE.B	D3,D2
	LSR.B	#3,D2
	SCS	IFF(A3)
	LSR.B	#1,D2
	SCS	DFF(A3)
	LSR.B	#1,D2
	SCS	BFF(A3)
	BFINS	D2,DFF(A3){0:1}
	LSR.B	#2,D2
	SCS	VFF(A3)
	IFEQ	NO_BCD
	JSR	DecPop
	ENDC
	MOVE.B	(Flags_Pop.L,D3.W),D3
	AND.B	#$0D,D3
	ADDQ.B	#1,D6
	BCC.S	.sp
	CalStak	D6,A6
	IFEQ	NO_STKWRAP
	MOVE.B	-1(A6),D3		; (SP was $FF: P is at $2100)
	JSR	RtiWrapP
	AND.B	#$0D,D3
	ENDC
.sp:	TST.B	IFF(A3)
	BNE.S	.n
	MOVE.B	IOAM+$1402,D1
	NOT.B	D1
	AND.B	IRQ_Pending(A3),D1
	AND.B	#$07,D1
	BNE.S	SgxPlpW
.n:	NextOP	3
SgxPlpW:
	IFEQ	NO_CYCREG
	MOVE.L	D2,D1			; the line is cut after the next instruction; PCE_StartS runs its rest
	CLR.W	D1
	SWAP	D1
	AND.L	#$0000FFFF,D2
	ELSE
	MOVE.W	(A3),D1
	CLR.W	(A3)
	ENDC
	SUBQ.W	#3,D1
	BCS.S	.nr
	ADD.W	D1,CliRest
.nr:	NextOP	0
	ENDC

; ---- TAM. The zero page and stack instructions use IRAM directly: it must hold the RAM bank that MPR1 selects. When MPR1
; goes to another of $F8-$FB the two banks change places, contents and pointers (Granzort does it seven times, at its start).
	CNOP	0,4
SgxTAM:	MOVE.B	(A5)+,D2
	SUB.W	(A2),A5
	MOVEQ	#0,D1
.l:	LSR.B	#1,D2
	BCC.S	.n
	JSR	SetMapper
.n:	ADDQ.W	#1,D1
	CMP.W	#8,D1
	BNE.S	.l
	MOVE.B	TabMap+1(A3),D1
	CMP.B	SgxZpBk,D1
	BEQ.S	.same
	MOVE.B	D1,D0
	AND.B	#$FC,D0
	CMP.B	#$F8,D0
	BNE.S	.same			; not RAM: as on a PC Engine
	BSR.S	SgxSwap
.same:	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CalPag	D1,A5
	LEA	Restas(A3,D1.W*8),A2
	NextOP	5

; D1.B = the bank IRAM shall hold ($F8-$FB). D0, D1 used.
SgxSwap:
	MOVEM.L	D2/D7/A0-A1,-(SP)
	MOVEQ	#0,D0
	MOVE.B	D1,D0
	LEA	DirMappers,A0
	LEA	(A0,D0.W*8),A0		; its pointers
	MOVEQ	#0,D0
	MOVE.B	SgxZpBk,D0
	MOVE.B	D1,SgxZpBk
	LEA	DirMappers,A1
	LEA	(A1,D0.W*8),A1		; those of the bank in IRAM
	MOVE.L	(A0),D0
	MOVE.L	(A1),(A0)
	MOVE.L	(A1),4(A0)
	MOVE.L	D0,(A1)
	MOVE.L	D0,4(A1)
	MOVE.L	D0,A0
	LEA	IRAM,A1
	MOVE.W	#(8*1024)/4-1,D2
.c:	MOVE.L	(A0),D0
	MOVE.L	(A1),(A0)+
	MOVE.L	D0,(A1)+
	DBF	D2,.c
	MOVEQ	#8-1,D1			; every slot that holds one of them
.s:	MOVEQ	#0,D7
	MOVE.B	TabMap(A3,D1.W),D7
	CMP.W	#$F8,D7
	BCS.S	.sn
	CMP.W	#$FC,D7
	BCC.S	.sn
	JSR	SetMapper
.sn:	DBF	D1,.s
	MOVEM.L	(SP)+,D2/D7/A0-A1
	RTS
SgxZpBk:	DC.B	$F8,0		; the bank in IRAM

; ---- the second VDC: the first one's code with its own registers and memory
	VDCREAD	2
WriteIO_RET2:	RTS
	VDCWRITE 2
RtgHTLog2:				; (its horizontal timing: read when the picture is drawn)
	RTS
VDP_Sumas2:	DC.W	1,32,64,128
	VDCDMA	2

; ---- the frame, with both VDCs
	PCELOOP	S

; Line 0 of a PCE frame, from PCE_FrameTopS (D0-D4/A0 free): VDC2's sprite table for this frame and its logs.
SgxFrameTop:
	MOVE.L	A1,-(SP)
	LEA	SpriteCoor2,A0
	LEA	SatShown2,A1
	MOVE.W	#(64*8)/4-1,D0
.s:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.s
	MOVE.L	(SP)+,A1
	SF	SgxOvDone
	MOVE.L	VpcReg,VpcStart
	MOVE.W	VpcReg+4,VpcStart+4
	CLR.W	VpcN
	MOVE.B	VDP_Regs2+(5*2)+1,RtgCRStart2
	CLR.W	RtgCRN2
	MOVE.L	ScrollChangesNow2(A3),A0
	MOVE.L	A0,ScrollChangesIndex2(A3)
	MOVE.W	#-1,(A0)
	MOVEQ	#0,D1
	BRA	logScrollXY2

; The end of a frame, from PCE_StartS: VDC2's scroll lists change places. D0 and D1 free.
SgxFrameEnd:
	MOVEM.L	ScrollChangesNow2(A3),D0/D1
	EXG	D0,D1
	MOVEM.L	D0/D1,ScrollChangesNow2(A3)
	MOVE.L	D0,ScrollChangesIndex2(A3)
	MOVE.L	A0,-(SP)
	MOVE.L	D0,A0
	MOVE.W	#-1,(A0)
	MOVE.L	(SP)+,A0
	RTS

; The vertical blank part way into a line (RR and VD on one line), for the VDCs that have it.
SgxMidVbl:
	TST.B	VdMid
	BEQ.S	.n1
	CLR.B	VdMid
	JSR	VdcVblank
.n1:	TST.B	VdMid2
	BEQ.S	.n2
	CLR.B	VdMid2
	BSR	VdcVblank2
.n2:	RTS

; The start of a line, D0 = the line, from PCE_StartS: sprite overflow, then IRQ1 while either VDC asks for it (a handler
; that returns with a request still in a status register is called again).
SgxLine:
	MOVE.B	VDP_Regs+1+(5*2),D2
	OR.B	VDP_Regs2+1+(5*2),D2
	BTST	#1,D2
	BEQ.S	.nov
	BSR.S	SgxOverflow
.nov:	MOVE.B	Status(A3),D2
	OR.B	Status2(A3),D2
	AND.B	#$3F,D2
	BEQ.S	.x
	OR.B	#IRQ1_INT,IRQ_Pending(A3)
.x:	RTS

; Sprite overflow (status bit 1): more than 16 cells of 16 pixels on a display line. A VDC looks for a line's sprites
; during the line before it.
SgxOverflow:
	TST.B	SgxOvDone
	BNE.S	.go
	BSR.S	SgxOvCount
.go:	MOVEM.L	D0/A0,-(SP)
	ADDQ.W	#1,D0
	CMP.W	#OVLINES,D0
	BCC.S	.x
	LEA	SgxOv1,A0
	BTST	#1,VDP_Regs+1+(5*2)
	BEQ.S	.n1
	TST.B	(A0,D0.W)
	BEQ.S	.n1
	CMP.W	VblLine,D0
	BCC.S	.n1
	OR.B	#$02,Status(A3)
.n1:	BTST	#1,VDP_Regs2+1+(5*2)
	BEQ.S	.x
	LEA	SgxOv2,A0
	TST.B	(A0,D0.W)
	BEQ.S	.x
	CMP.W	VblLine2,D0
	BCC.S	.x
	OR.B	#$02,Status2(A3)
.x:	MOVEM.L	(SP)+,D0/A0
	RTS

; SgxOv1, SgxOv2: a byte a display line, not 0 = overflow, from the sprite tables this frame shows. All registers kept.
OVLINES = 264
SgxOvCount:
	MOVEM.L	D0-D5/A0-A2,-(SP)
	ST	SgxOvDone
	LEA	SatShown,A0
	LEA	SgxOv1,A1
	BSR.S	.vdc
	LEA	SatShown2,A0
	LEA	SgxOv2,A1
	BSR.S	.vdc
	MOVEM.L	(SP)+,D0-D5/A0-A2
	RTS
.vdc:	MOVE.L	A1,A2			; the cells that start (+) and end (-) at each line,
	MOVE.W	#OVLINES/4-1,D0
.c:	CLR.L	(A2)+
	DBF	D0,.c
	MOVEQ	#64-1,D5
.s:	MOVE.W	(A0),D0
	AND.W	#$3FF,D0
	SUB.W	#64,D0			; top
	MOVE.W	6(A0),D3
	MOVEQ	#16,D1
	BTST	#13,D3
	BEQ.S	.h1
	MOVEQ	#64,D1
	BRA.S	.h2
.h1:	BTST	#12,D3
	BEQ.S	.h2
	MOVEQ	#32,D1
.h2:	ADD.W	D0,D1			; end
	BLE.S	.n
	MOVEQ	#1,D2
	BTST	#8,D3
	BEQ.S	.w
	MOVEQ	#2,D2
.w:	TST.W	D0
	BPL.S	.t
	MOVEQ	#0,D0
.t:	CMP.W	#OVLINES,D0
	BCC.S	.n
	ADD.B	D2,(A1,D0.W)
	CMP.W	#OVLINES,D1
	BCC.S	.n
	SUB.B	D2,(A1,D1.W)
.n:	ADDQ.L	#8,A0
	DBF	D5,.s
	MOVEQ	#0,D1			; then the sum, line by line (at most 128: 64 sprites of 2 cells)
	MOVE.W	#OVLINES-1,D0
.a:	ADD.B	(A1),D1
	CMP.B	#17,D1
	SCC	(A1)+
	DBF	D0,.a
	RTS

; ---- start-up
; SgxPrep (EmulatorStart, OS alive, before the caches are cleared): is the game in a SuperGrafx one? Then memory for VDC2's
; decoded tiles and sprites, and the I/O code as this machine needs it.
SgxPrep:
	MOVEM.L	D0-D2/A0-A1/A6,-(SP)
	TST.B	isContinue
	BNE.S	.pat
	BSR	SgxDetect
	MOVE.B	D0,SgxOn
.pat:	TST.B	SgxOn
	BEQ.S	.go
	BSR	SgxMem
	BNE.S	.go
	SF	SgxOn			; no memory for it: a PC Engine (a game inside the program only: Power ON has asked)
.go:	LEA	readIO_0000_03FF,A0
	LEA	SgxOrgR,A1
	MOVE.L	#SgxRead,D0
	BSR.S	.p
	LEA	writeIO_0000_03FF,A0
	LEA	SgxOrgW,A1
	MOVE.L	#SgxWrite,D0
	BSR.S	.p
	MOVEM.L	(SP)+,D0-D2/A0-A1/A6
	RTS
.p:	TST.W	(A1)			; the six bytes as assembled, kept once
	BNE.S	.k
	MOVE.W	(A0),(A1)
	MOVE.L	2(A0),2(A1)
.k:	TST.B	SgxOn
	BEQ.S	.o
	MOVE.W	#$4EF9,(A0)+		; JMP
	MOVE.L	D0,(A0)
	RTS
.o:	MOVE.W	(A1)+,(A0)+
	MOVE.L	(A1),(A0)
	RTS
SgxOrgR:	DS.W	3
SgxOrgW:	DS.W	3

; SgxMem: Z set: the game in is to run on a SuperGrafx and there is no memory for VDC2's decoded tiles and sprites. The OS
; alive. All registers kept.
SgxMem:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	BSR.S	SgxDetect
	BEQ.S	.ok
	TST.L	SgxBig
	BNE.S	.ok
	MOVE.L	4.W,A6
	MOVE.L	#RTGTCSZ+RTGSCSZ,D0
	MOVE.L	#$10000,D1		; MEMF_CLEAR
	JSR	-$C6(A6)		; AllocMem
	MOVE.L	D0,SgxBig
	BEQ.S	.x
	MOVE.L	D0,RtgTCache2P
	ADD.L	#RTGTCSZ,D0
	MOVE.L	D0,RtgSCache2P
.ok:	MOVEQ	#1,D0
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6	; (the flags stay)
	RTS

; SgxDetect: D0.B not 0 (Z clear): the game in is to run on a SuperGrafx: what the menu's Console says.
SgxDetect:
	IFNE	SgxForce
	MOVEQ	#-1,D0			; (test builds) any card
	RTS
	ELSE
	IFD	EMBED
	BRA.S	SgxAuto			; no menu
	ELSE
	MOVE.B	SgxAsk,D0
	RTS
	ENDC
	ENDC
SgxAsk:		DC.B	0
	EVEN

; SgxAuto: D0.B not 0 (Z clear): the card is a SuperGrafx game. No card says so itself, so: the word or ToolType SGX (the ROM
; named at start), a name that ends in .sgx, or one of the five by CRC-32. Any other card is a PC Engine one (Space Harrier
; writes to addresses that are the second VDC's here), and so is a disc.
SgxAuto:
	MOVEM.L	D1/A0,-(SP)
	IFEQ	NO_CD
	TST.B	CdOn
	BNE.S	.no
	ENDC
	IFND	EMBED
	IFEQ	NO_LUPA
	TST.B	LupaSgx
	BEQ.S	.nw
	SF	LupaSgx			; (the first Insert only)
	TST.B	LupaRom
	BNE.S	.yes
.nw:
	ENDC
	LEA	FileNom,A0
.e:	TST.B	(A0)+
	BNE.S	.e
	MOVEQ	#0,D1			; the last four characters, small letters
	SUBQ.L	#5,A0
	CMP.L	#FileNom,A0
	BCS.S	.crc
	MOVE.B	(A0)+,D1
	LSL.L	#8,D1
	MOVE.B	(A0)+,D1
	LSL.L	#8,D1
	MOVE.B	(A0)+,D1
	LSL.L	#8,D1
	MOVE.B	(A0),D1
	OR.L	#$00202020,D1
	CMP.L	#".sgx",D1
	BEQ.S	.yes
.crc:
	ENDC
	JSR	StGameId
	MOVE.L	StGameCrc,D0
	LEA	SgxCrcs,A0
.l:	MOVE.L	(A0)+,D1
	BEQ.S	.no
	CMP.L	D1,D0
	BNE.S	.l
.yes:	MOVEQ	#-1,D0
	BRA.S	.x
.no:	MOVEQ	#0,D0
.x:	MOVEM.L	(SP)+,D1/A0
	TST.B	D0
	RTS
SgxCrcs:	DC.L	$8C4588E2,$CD854B38			; 1941 Counter Attack
		DC.L	$4C2126B0,$FF30DC62,$33A92136		; Aldynes
		DC.L	$3B13AF61,$6D97373E,$130A2E77		; Battle Ace
		DC.L	$B486A8ED,$3334202A,$B9F758E4,$B5BEE732	; Daimakaimura
		DC.L	$0E81080A,$7E4D6CAF,$D6722C04
		DC.L	$1F041166,$6B0C982E			; Madou King Granzort
		DC.L	0
	IFEQ	NO_MENU2

; ---- the menu's Console: PC Engine / SuperGrafx, for the game in from its next Power ON. Insert sets it; not in the prefs.
; SgxInserted (InsertLoad, the card or disc in). All registers kept.
SgxInserted:
	MOVE.L	D0,-(SP)
	BSR	SgxAuto
	MOVE.B	D0,SgxAsk
	MOVE.L	(SP)+,D0
; SgxShow: the gadget as SgxAsk says, ghosted without a game and with a disc. All registers kept.
SgxShow:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	TST.L	MainMenuWnd
	BEQ.S	.x
	TST.L	BucCart
	BNE.S	.in
	SF	SgxAsk
.in:	MOVEQ	#0,D0
	TST.B	SgxAsk
	BEQ.S	.s
	MOVEQ	#1,D0
.s:	MOVE.W	#GD_Console,D1
	JSR	SetCycle
	MOVEQ	#1,D0			; ghosted
	TST.L	BucCart
	BEQ.S	.g
	IFEQ	NO_CD
	TST.B	CdOn
	BNE.S	.g
	ENDC
	MOVEQ	#0,D0
.g:	LEA	MainMenuGadgets+(GD_Console*4),A0
	MOVE.L	MainMenuWnd,A1
	JSR	GadsOnOff
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; SgxSel: the gadget picked. The game starts afresh on the other console: no Continue, no loaded state that waits.
SgxSel:	LEA	MainMenuPunts,A0
	MOVE.W	#GD_Console,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	TST.W	D0
	SNE	D0
	CMP.B	SgxAsk,D0
	BEQ.S	.x			; the same one again
	MOVE.B	D0,SgxAsk
	IFEQ	StOff
	TST.L	StPend
	BEQ.S	.np
	JSR	StDrop
	IFEQ	NO_BRAMSAVE
	JSR	BramFind		; the Backup RAM row says "State .. loaded"
	JSR	PrintCartTexts
	ENDC
.np:
	ENDC
	LEA	MainMenuGadgets+(GD_Continue*4),A0
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#1,D0
	JMP	GadsOnOff
.x:	RTS
tErSgxMem:	DC.B	"Not enough memory: SuperGrafx!",0
	EVEN
	ENDC

; SgxFree (RtgQuit): the memory back. A6 = exec.
SgxFree:
	MOVE.L	SgxBig,D0
	BEQ.S	.x
	CLR.L	SgxBig
	MOVE.L	D0,A1
	MOVE.L	#RTGTCSZ+RTGSCSZ,D0
	JSR	-$D2(A6)		; FreeMem
.x:	RTS

; SgxInit (a new game, after PCE_Init; A3 = Regs): VDC2, the VPC and the RAM as at power on; the opcodes for this machine.
SgxInit:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	MOVE.L	#ST0nn,Instr+($03*4)
	MOVE.L	#ST1nn,Instr+($13*4)
	MOVE.L	#ST2nn,Instr+($23*4)
	MOVE.L	#TAMnn,Instr+($53*4)
	IFEQ	NO_SGXPLP
	MOVE.L	#PLPnn,Instr+($28*4)
	ENDC
	TST.B	SgxOn
	BEQ	.x
	MOVE.L	#SgxST0,Instr+($03*4)
	MOVE.L	#SgxST1,Instr+($13*4)
	MOVE.L	#SgxST2,Instr+($23*4)
	MOVE.L	#SgxTAM,Instr+($53*4)
	IFEQ	NO_SGXPLP
	MOVE.L	#SgxPLP,Instr+($28*4)
	ENDC
	LEA	SgxBssTop,A0
	MOVE.L	#(SgxBssEnd-SgxBssTop)/4,D0
.z:	CLR.L	(A0)+
	SUBQ.L	#1,D0
	BNE.S	.z
	LEA	VRAM,A0			; (IO_Init clears its first half only)
	MOVE.W	#(64*1024)/4-1,D0
.v:	CLR.L	(A0)+
	DBF	D0,.v
	LEA	TabRedef2,A0		; every tile and pattern of VDC2 is new
	MOVEQ	#-1,D1
	MOVE.W	#2048/4-1,D0
.t:	MOVE.L	D1,(A0)+
	DBF	D0,.t
	MOVE.L	#$11110000,VpcReg	; VDC1 alone everywhere
	CLR.L	VpcReg+4
	CLR.W	VdcBuf2
	CLR.B	SatbPend2
	CLR.B	VdmaPend2
	CLR.B	SatbWait2
	CLR.W	VdMid2
	MOVE.W	#-1,RrLine2
	MOVE.W	#-1,VdLate2
	MOVE.W	#251,VblLine2
	SF	SgxOvDone
	LEA	ScrollBufA2,A0
	MOVE.L	A0,ScrollChangesNow2(A3)
	MOVE.L	A0,ScrollChangesIndex2(A3)
	MOVE.W	#-1,(A0)
	LEA	ScrollBufB2,A0
	MOVE.L	A0,ScrollChangesNext2(A3)
	MOVE.W	#-1,(A0)
	MOVE.B	#$F8,SgxZpBk
	LEA	DirMappers+($F9*8),A1	; $F9-$FB: 24 KB more
	LEA	SgxRam,A0
	MOVEQ	#3-1,D0
.r:	MOVE.L	A0,(A1)+
	MOVE.L	A0,(A1)+
	LEA	$2000(A0),A0
	DBF	D0,.r
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

SgxOn:		DC.B	0		; the game in is a SuperGrafx one
SgxOvDone:	DC.B	0		; SgxOv1/2 are this frame's
	EVEN
SgxBig:		DC.L	0		; AllocMem block: VDC2's decoded tiles and sprite patterns
