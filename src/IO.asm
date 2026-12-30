




;	-=-=-=-=-=-=-=-=-=-=-=-		; Inicializa Sistema de Paginación
IO_Init;
	LEA	Regs,A3


; -=-=-=-=-=-=-=-=-=-=-=> Cargamos MemoryMapper apuntando a la memoria del Amiga
; Iniciamos MemoryMapper apuntando a memoria "vacia"
	LEA	DirMappers,A1
	MOVE.W	#($100)-1,D0
InitMapBuc:
	MOVE.L	#LROM,(A1)+
	MOVE.L	#EROM,(A1)+
	DBF	D0,InitMapBuc

; Colocamos punteros de la RAM en MemoryMapper
	MOVE.L	#SRAM,DirMappers+($F7*8)
	MOVE.L	#SRAM,DirMappers+($F7*8)+4

	MOVE.L	#IRAM,DirMappers+($F8*8)
	MOVE.L	#IRAM,DirMappers+($F8*8)+4

	MOVE.L	#IRAM,DirMappers+($F9*8)
	MOVE.L	#IRAM,DirMappers+($F9*8)+4

	MOVE.L	#IRAM,DirMappers+($FA*8)
	MOVE.L	#IRAM,DirMappers+($FA*8)+4

	MOVE.L	#IRAM,DirMappers+($FB*8)
	MOVE.L	#IRAM,DirMappers+($FB*8)+4

	MOVE.L	#IOAM,DirMappers+($FF*8)
	MOVE.L	#IOAM,DirMappers+($FF*8)+4
; -=-=-=-=-=-=-=-=-=-=-=<

	MOVE.L	#$ff000000,TabMap+0(A3)
	MOVE.L	#$00000000,TabMap+4(A3)

; -=-=-=-=-=-=-=-=-=-=-=> Cargamos MemoryPages segun la paginacion actual
	MOVEQ	#8-1,D1
MemPagBuc:
	MOVEQ	#0,D7
	MOVE.B	TabMap(A3,D1.W),D7
	BSR	SetMapper
	DBF	D1,MemPagBuc
; -=-=-=-=-=-=-=-=-=-=-=<

;	-=-=-=-=-=-=-=-=-=-=-=-
	BSR	CreaTabPag
;	-=-=-=-=-=-=-=-=-=-=-=-		; Inicializa Mascaras de ROM y RAM.


;	-=-=-=-=-=-=-=-=-=-=-=-		; Borra Todas las RAMs.
	LEA	IOAM,A0
	MOVEQ.L	#$FFFFFFFF,D1
	MOVE.W	#((8*1024)/4)-1,D0
IOAM_Buc:
	MOVE.L	D1,(A0)+
	DBF	D0,IOAM_Buc

	LEA	IRAM,A0
	MOVE.W	#((8*1024)/4)-1,D0
	BSR	BorraMem

	LEA	SRAM,A0
	MOVE.W	#((8*1024)/4)-1,D0
	BSR	BorraMem
	IFEQ	NO_BRAMFMT
	MOVE.L	#$4855424D,SRAM		; 'HUBM': backup RAM formatted, as Mesen's new
	MOVE.L	#$00A01080,SRAM+4	; 8 KB BRAM (end $A000, first free $8010)
	ENDC
	IFEQ	NO_BRAMSAVE
	LEA	SRAM,A0			; BramDisk: the game's saved BRAM (BramLoad), else the blank one above
	LEA	BramDisk,A1
	TST.B	BramGot
	BEQ.S	.bramCopy
	EXG	A0,A1
.bramCopy:
	MOVE.W	#((8*1024)/4)-1,D0
.bramLoop:
	MOVE.L	(A0)+,(A1)+
	DBF	D0,.bramLoop
	ENDC

	LEA	VRAM,A0
	MOVE.W	#((32*1024)/4)-1,D0
	BSR	BorraMem
;	-=-=-=-=-=-=-=-=-=-=-=-
	IFEQ	NO_IOBUF
	CLR.B	IoBuf
	CLR.B	PadLatch
	ENDC
	IFEQ	NO_SIX
	CLR.B	SixTog			; the six-button pads start on their first page
	CLR.L	SixEdges		; (SixEdges, SixCnt, SixSum, SixAuto) two-button until a game reads six
	ENDC

	RTS

	IFEQ	NO_SIX
; SixFrame, at line 0 of each PCE frame. The Avenue Pad 6 turns its page on every CLR pulse, so a
; game that reads the pads once a frame (one pulse) would get III-VI and the page ID (all four
; directions held) every other frame. Games written for the pad read it twice a frame (two
; pulses, one pass per page); measured in Mesen, 23 Nov 2026: SF2', Ryuuko no Ken, Garou Densetsu
; Special and World Heroes 2 do so for thousands of frames in a row, ordinary games (Gate of
; Thunder, Valis II, Bomberman '93, Bonk, R-Type, Soldier Blade) for at most two. The pulses are
; counted over SIX_WIN frames with pad reads (frames without, as when loading, don't count), so
; it doesn't matter where in the frame a game reads: SIX_ON or more shows the second page,
; SIX_OFF or fewer hides it, anything between keeps the last choice.
SIX_WIN=8
SIX_ON=14
SIX_OFF=10
SixFrame:
	MOVE.B	SixEdges,D0
	BEQ.S	.x
	CLR.B	SixEdges
	ADD.B	D0,SixSum
	BCC.S	.n
	ST	SixSum			; (saturates)
.n:	ADDQ.B	#1,SixCnt
	CMP.B	#SIX_WIN,SixCnt
	BCS.S	.x
	MOVE.B	SixSum,D0
	CLR.B	SixCnt
	CLR.B	SixSum
	CMP.B	#SIX_ON,D0
	BCS.S	.off
	ST	SixAuto
.x:	RTS
.off:	CMP.B	#SIX_OFF+1,D0
	BCC.S	.x
	SF	SixAuto
	RTS
	ENDC

; -------------------------------------------------------------------

;	A0.L : Cardtridge Address
;	D0.W : Number of pages (Cardtridge Size = D0 x 8Kb blocks)
IO_SetCardtridge:
	MOVE.L	A0,MapROMBase(A3)

; Colocamos punteros al Cartucho ROM en MemoryMapper
	MOVE.L	MapROMBase(A3),A0
	LEA	DirMappers,A1
	IFEQ	NO_ROMMAP
	MOVE.W	D0,D2
	ENDC
	IFEQ	NO_SF2
	CMP.W	#128,D0			; banks $00-$7F: DirMappers has no room for more
	BLS.S	.pg
	MOVE.W	#128,D0
.pg:
	ENDC
	SUBQ.W	#1,D0
CreaMapBuc:
	MOVE.L	A0,(A1)
	ADD.W	#$2000,A0
	ADDQ.W	#8,A1
	DBF	D0,CreaMapBuc
	IFEQ	NO_ROMMAP
	BSR	RomMirror
	ENDC
	IFEQ	NO_SF2
	BSR	Sf2Setup
	ENDC
	IFEQ	NO_POPRAM
	BSR	PopSetup
	ENDC

; -=-=-=-=-=-=-=-=-=-=-=> Cargamos MemoryPages segun la paginacion actual
	MOVEQ	#8-1,D1
MemPagBuc2:
	MOVEQ	#0,D7
	MOVE.B	TabMap(A3,D1.W),D7
	BSR	SetMapper
	DBF	D1,MemPagBuc2
; -=-=-=-=-=-=-=-=-=-=-=<

	RTS

; -------------------------------------------------------------------

	IFEQ	NO_POPRAM
; Populous has 32 KB of RAM on the card at banks $40-$43; read and write both
; go there. No header for it: the title in the ROM at $1F26, as Mednafen does.
PopSetup:
	MOVE.L	MapROMBase(A3),A0
	CMP.L	#'POPU',$1F26(A0)
	BNE.S	.x
	CMP.L	#'LOUS',$1F2A(A0)
	BNE.S	.x
	LEA	PopRAM,A0
	LEA	DirMappers+($40*8),A1
	MOVEQ	#4-1,D0
.bk:	MOVE.L	A0,(A1)+
	MOVE.L	A0,(A1)+
	MOVE.W	#$800-1,D1
.cl:	CLR.L	(A0)+
	DBF	D1,.cl
	DBF	D0,.bk
.x:	RTS
	ENDC

;	D2.W : pages in the card. Banks $00-$7F as on a HuCard: past the end they
; mirror the card, and a 384 KB card (48 pages: 8 of the 30 originals) answers
; with its first 256 KB at $00-$3F and its last 128 KB at $40-$7F (Mesen:
; Parasol Stars uses banks $40-$4F for ROM offsets $40000-$5FFFF). A 512 KB card
; answers with its last 256 KB at $40-$7F (Mesen, probe card).
	IFEQ	NO_ROMMAP
RomMirror:
	TST.W	D2
	BEQ.S	.x
	CMP.W	#128,D2
	BCC.S	.x
	LEA	DirMappers,A1
	MOVEQ	#0,D1
.l:	MOVEQ	#0,D3
	MOVE.W	D1,D3
	CMP.W	#48,D2
	BNE.S	.m
	CMP.W	#$40,D3
	BCC.S	.hi
	AND.W	#$1F,D3
	BRA.S	.s
.hi:	AND.W	#$0F,D3
	ADD.W	#$20,D3
	BRA.S	.s
.m:	CMP.W	#64,D2
	BNE.S	.d
	CMP.W	#$40,D3
	BCS.S	.s
	AND.W	#$1F,D3
	ADD.W	#$20,D3
	BRA.S	.s
.d:	DIVU.W	D2,D3
	CLR.W	D3
	SWAP	D3
.s:	MOVEQ	#13,D4
	LSL.L	D4,D3
	ADD.L	MapROMBase(A3),D3
	MOVE.L	D3,(A1,D1.W*8)
	ADDQ.W	#1,D1
	CMP.W	#128,D1
	BNE.S	.l
.x:	RTS
	ENDC

; Street Fighter II' (2.5 MB, 320 pages, the one card of that size): banks $00-$3F are
; the first 512 KB; $40-$7F the 512 KB picked by writing to $1FF0-$1FF3 of bank $00
; (Mesen: only STZ abs and STZ abs,X, to $FFF0-$FFF3 with MPR7 = 0; the same addresses
; in RAM are RAM: the game tests them at reset). Ordinary writes have no test, so
; for this card alone the two STZ opcodes go through Sf2STZab / Sf2STZax; the table
; entries are put back for any other card.
; NO_SF2ANY=0: newer 2.5 MB homebrew games pick the 512 KB with STA,
; and the card doesn't see which instruction wrote. So STA, STX and STY abs go through a test too; Street Fighter II' (known by its
; vectors) keeps the two it uses, and its speed. A store that switches is over then: its operand may be gone with the old bank.
	IFEQ	NO_SF2
Sf2Setup:
	CLR.W	Sf2Sel
	MOVE.L	#STZab,Instr+($9C*4)
	MOVE.L	#STZax,Instr+($9E*4)
	IFEQ	NO_SF2ANY
	MOVE.L	#STYab,Instr+($8C*4)
	MOVE.L	#STAab,Instr+($8D*4)
	MOVE.L	#STXab,Instr+($8E*4)
	MOVE.L	#STAay,Instr+($99*4)
	MOVE.L	#STAax,Instr+($9D*4)
	ENDC
	CMP.W	#320,D2
	BNE.S	.x
	MOVE.L	#Sf2STZab,Instr+($9C*4)
	MOVE.L	#Sf2STZax,Instr+($9E*4)
	IFEQ	NO_SF2ANY
	MOVE.L	MapROMBase(A3),A0
	CMP.L	#$BCE1C1E1,$1FF6(A0)	; Street Fighter II'
	BEQ.S	.x
	MOVE.L	#Sf2STYab,Instr+($8C*4)
	MOVE.L	#Sf2STAab,Instr+($8D*4)
	MOVE.L	#Sf2STXab,Instr+($8E*4)
	MOVE.L	#Sf2STAay,Instr+($99*4)
	MOVE.L	#Sf2STAax,Instr+($9D*4)
	ENDC
.x:	RTS

	IFEQ	NO_SF2ANY
; SF2ST name,index (nn = none): the opcode's handler with the card's test before it
SF2ST:	MACRO
	CNOP	0,4
Sf2\1:
	MOVE.W	(A5),D1
	ROR.W	#8,D1
	IFNC	"nn","\2"
	ADD.W	\2,D1
	ENDC
	MOVE.W	D1,D0
	AND.W	#$1FFC,D0
	CMP.W	#$1FF0,D0
	BNE.S	.no\@
	BSR	Sf2Hit
	TST.W	D0
	BNE	Sf2Done
.no\@:	JMP	\1
	ENDM
	SF2ST	STAab,nn
	SF2ST	STAax,D4
	SF2ST	STAay,D5
	SF2ST	STXab,nn
	SF2ST	STYab,nn
	SF2ST	STZab,nn
	SF2ST	STZax,D4
Sf2Done:
	ADDQ.L	#2,A5			; switched: the store is done (nothing to write in ROM)
	NextOP	5
	ELSE

	CNOP	0,4
Sf2STZab:
	MOVE.W	(A5),D1
	ROR.W	#8,D1
	BSR.S	Sf2Hit
	JMP	STZab
	CNOP	0,4
Sf2STZax:
	MOVE.W	(A5),D1
	ROR.W	#8,D1
	ADD.W	D4,D1
	BSR.S	Sf2Hit
	JMP	STZax
	ENDC

Sf2Hit:	MOVE.W	D1,D0			; D1 = logical address; D0, D1 are free here
	AND.W	#$1FFC,D0
	CMP.W	#$1FF0,D0
	BNE.S	.x
	MOVE.W	D1,D0
	ROL.W	#3,D0
	AND.W	#7,D0
	TST.B	TabMap(A3,D0.W)		; bank $00 only
	BNE.S	.x
	AND.W	#3,D1
	CMP.W	Sf2Sel,D1
	BEQ.S	.x
	IFEQ	NO_SF2ANY
	BRA.S	.sw
.x:	MOVEQ	#0,D0			; not a switch
	RTS
.sw:
	ENDC
	MOVE.W	D1,Sf2Sel
	MOVEM.L	D3/D7/A0-A1,-(SP)
	SUB.W	(A2),A5			; the PC as a logical address, as TAM
	MOVEQ	#0,D0
	MOVE.W	D1,D0
	ADDQ.W	#1,D0
	MOVEQ	#19,D3
	LSL.L	D3,D0			; $80000 x (selected + 1)
	ADD.L	MapROMBase(A3),D0
	MOVE.L	D0,A0
	LEA	DirMappers+($40*8),A1
	MOVE.W	#64-1,D3
.m:	MOVE.L	A0,(A1)
	ADD.W	#$2000,A0
	ADDQ.W	#8,A1
	DBF	D3,.m
	MOVEQ	#8-1,D3
.p:	MOVEQ	#0,D7
	MOVE.B	TabMap(A3,D3.W),D7
	BMI.S	.n
	CMP.B	#$40,D7
	BCS.S	.n
	MOVE.W	D3,D1
	BSR	SetMapper
.n:	DBF	D3,.p
	MOVEQ	#0,D1
	MOVE.W	A5,D1
	MOVE.L	D1,A5
	LSR.W	#8,D1
	LSR.B	#5,D1
	ADD.L	PagRead(A3,D1.W*4),A5
	LEA	Restas(A3,D1.W*8),A2
	MOVEM.L	(SP)+,D3/D7/A0-A1
	IFEQ	NO_SF2ANY
	MOVEQ	#1,D0			; switched
	RTS
	ELSE
.x:	RTS
	ENDC
Sf2Sel:	DC.W	0
	ENDC

;	D1.w : Page number (0-7)
;	D7.w : Mapper to be used
;	D0.l = Trash!
SetMapper:
	MOVE.B	D7,TabMap(A3,D1.W)
	IFEQ	NO_ARCADE
	MOVEQ	#$40,D0			; banks $40-$43 with the card: trapped in any slot
	EOR.B	D7,D0
	AND.B	#$FC,D0
	BNE.S	.nar
	TST.B	ArcOn
	BEQ.S	.nar
	MOVE.B	#$80,ArcSlot(A3,D1.W)
	BRA.S	.sl
.nar:	TST.W	D1			; slot 0: the I/O page check
	SEQ	D0
	AND.B	#1,D0
	MOVE.B	D0,ArcSlot(A3,D1.W)
.sl:
	ENDC

	IFEQ	NO_MAPSHIFT
	MOVEQ	#0,D0			; D1 = page 0-7: D0 = D1*$2000 as MULU gave it
	MOVE.W	D1,D0
	ROR.W	#3,D0
	ELSE
	MOVE.L	D1,D0
	MULU	#$2000,D0
	ENDC

	MOVE.L	(DirMappers+4.W,PC,D7.W*8),PagWrite(A3,D1.W*4)
	SUB.L	D0,PagWrite(A3,D1.W*4)

	MOVE.L	(DirMappers.W,PC,D7.W*8),PagRead(A3,D1.W*4)
	SUB.L	D0,PagRead(A3,D1.W*4)

	MOVE.W	(DirMappers+2.W,PC,D7.W*8),Restas(A3,D1.W*8)
	SUB.W	D0,Restas(A3,D1.W*8)
	RTS



;	D1.w : Page number (0-7)
;	D7.b = Mapper currently used
GetMapper:
	MOVE.B	TabMap(A3,D1.W),D7
	RTS


; ------------------------------------> Crea Tablas de Paginación.
	CNOP	0,4
CreaTabPag:
	LEA	PagRead(A3),A0
	LEA	Restas(A3),A1
	LEA	Desbor(A1),A2	; (CUIDADO: Según Puntero "Restas")
	MOVEQ	#0,D1
	MOVEQ	#(8-1),D0
CreaTabPagBuc:
	MOVE.L	(A0)+,D2	; Punteros de Restas.
	MOVE.W	D2,(A1)+
	ADDQ	#$6,A1

;;;	MOVE.L	(A0)+,D2	; Punteros de Desbordamiento.
	ADD.L	D1,D2
	ADDQ.L	#$1,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$1FFF,D2
	MOVE.L	D2,(A2)+

	ADD.L	#$2000,D1
	DBF	D0,CreaTabPagBuc
	RTS
; ------------------------------------<


; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-


; -------------------------------------------------------------------

	CNOP	0,8
	IFEQ	NO_ARCADE
TrapRead:				; N (ArcSlot's $80): an Arcade Card bank
	BMI.L	ArcRead
	ENDC
ReadIO:
	MOVE.L	A4,D0
	SUB.L	#IOAM,D0
	BCS.S	ReadIO_RET
	IFEQ	NO_IOSLOT
	CMP.L	#$2000,D0		; slot 0 holds ROM or RAM, not the I/O page (Bikkuriman World
	BCC.S	ReadIO_RET		; runs code at $0C00 with MPR0 = ROM bank 1)
	ENDC
ReadIOtia:
	CMP.W	#$0400,D0
	BCS.S	readIO_0000_03FF

	CMP.W	#$0800,D0
	BCS	readIO_0400_07FF

	CMP.W	#$0C00,D0
	BCS	readIO_0800_0BFF

	CMP.W	#$1000,D0
	BCS	readIO_0C00_0FFF

	CMP.W	#$1400,D0
	BCS	readIO_1000_13FF

	CMP.W	#$1800,D0
	BCS	readIO_1400_17FF

	CMP.W	#$2000,D0
	BCS	readIO_1800_1FFF
ReadIO_RET:
	RTS

; -------------------------------------------------------------------

IRQ1_INT:	EQU $02
IRQ2_INT:	EQU $01

STATUS_RESET_ALL_INT_REQUEST:	EQU $C0
STATUS_VBLANK_INT:		EQU $20
STATUS_RASTER_INT:		EQU $04

;STATUS_BUSY = 0x40;
;STATUS_VRAM2VRAMDMACOMPLETIONINT = 0x10;
;STATUS_VRAM2SATDMACOMPLETTIONINT = 0x08;
;STATUS_SPRITEOVERFLOWINT = 0x02;
;STATUS_SPRITECOLLISIONINT = 0x01;

; reads of a VDC; \1 = 2: the SuperGrafx's second VDC (Sgx.asm)
VDCREAD:	MACRO
readIO_0000_03FF\1:
	AND.W	#$0003,D0
	BEQ.S	read_0000\1
VdcRdIn\1:

	BTST	#1,D0
	BNE.S	read_0002_3\1

	IFEQ	NO_IOREAD
	CLR.B	(A4)			; $0001
	ELSE
	MOVE.B	#$FF,(A4)
	ENDC
	RTS

read_0000\1:
	MOVE.B	Status\1(A3),(A4)
	AND.B	#$7F,(A4)
	AND.B	#STATUS_RESET_ALL_INT_REQUEST,Status\1(A3)
	IFC	"\1",""
	BCLR	#1,IRQ_Pending(A3)
	RTS
	ELSE
	BRA	SgxIrq			; (VDC1 may still ask)
	ENDC

read_0002_3\1:
;	ADD.B	#$35,(A4)
;	BCLR	#5,(A4)
	IFEQ	NO_VDCREAD
; The VDC reads ahead (test ROM against Mesen): a write to MARR's high byte, or a read
; of $0003, loads the buffer from MARR and then steps MARR. A read gives the buffer, always.
	BTST	#0,D0
	BNE.S	.vrHi
	MOVE.B	VdcBuf\1+1,(A4)
	RTS
.vrHi:	MOVE.B	VdcBuf\1,(A4)
	MOVE.B	VDP_Index\1(A3),D1
	AND.B	#$1F,D1
	CMP.B	#2,D1
	BNE.S	VdcRet\1
VdcFetch\1:
	MOVE.W	VDP_Regs\1+(1*2),D1
	AND.L	#$7FFF,D1
	MOVE.W	(VRAM\1,D1.L*2),VdcBuf\1
	MOVE.B	(VDP_Regs\1+(5*2)),D0
	LSR.B	#3,D0
	AND.W	#$0003,D0
	ADD.W	(VDP_Sumas\1.W,PC,D0.W*2),D1
	MOVE.W	D1,VDP_Regs\1+(1*2)
VdcRet\1:	RTS
VdcBuf\1:	DC.W	0
	ENDC

	MOVEQ	#0,D1
	MOVE.B	VDP_Index\1(A3),D1
	AND.W	#$001F,D1

	CMP.W	#2,D1
	BEQ.s	readVDP_02\1
	
	LSL.W	#1,D1
	AND.W	#$0001,D0
	BCHG	#0,D0
	OR.W	D0,D1
	MOVE.B	(VDP_Regs\1.L,D1.W),(A4)
	RTS

readVDP_02\1:
	MOVE.W	VDP_Regs\1+(1*2),D1
	AND.L	#$7FFF,D1

	LSL.L	#1,D1
	AND.W	#$0001,D0
	BCHG	#0,D0
	OR.W	D0,D1
	MOVE.B	(VRAM\1,D1.L),(A4)

	BTST	#0,D0
	BNE.S	readVDP_02_RET\1		; it should be BEQ, but it is BNE due the previous BCHG #0,D0

	MOVE.B	(VDP_Regs\1+(5*2)),D0
	LSR.B	#3,D0
	AND.W	#$0003,D0

	MOVE.W	VDP_Regs\1+(1*2),D1
	AND.W	#$7FFF,D1
	ADD.W	(VDP_Sumas\1.W,PC,D0.W*2),D1
	AND.W	#$7FFF,D1
	MOVE.W	D1,VDP_Regs\1+(1*2)
readVDP_02_RET\1:
	RTS

	ENDM
	VDCREAD
; -------------------------------------------------------------------

readIO_0400_07FF:
	AND.W	#$0007,D0
	CMP.W	#$0004,D0
	BEQ.S	readIO_0404
	CMP.W	#$0005,D0
	BEQ.S	readIO_0405
	RTS
readIO_0404:
	MOVE.W	PAL_Index(A3),D1
	AND.W	#$01FF,D1
	MOVE.B	(VDP_Pal+1.L,D1.W*2),(A4)
	RTS
readIO_0405:
	MOVE.W	PAL_Index(A3),D1
	AND.W	#$01FF,D1
	MOVE.B	(VDP_Pal+0.L,D1.W*2),(A4)
	IFEQ	NO_IOREAD
	OR.B	#$FE,(A4)		; the seven unused bits read 1
	ENDC
	ADDQ.W	#1,D1
	MOVE.W	D1,PAL_Index(A3)
	RTS
; -------------------------------------------------------------------

readIO_0800_0BFF:
	IFEQ	NO_IOBUF
	MOVE.B	IoBuf,(A4)
	ENDC
	RTS

; -------------------------------------------------------------------

readIO_0C00_0FFF:
	IFEQ	NO_TIMER
	IFEQ	NO_IOBUF
	MOVE.B	IoBuf,D1
	AND.B	#$80,D1
	IFEQ	NO_TIMER7F
	BSR	TimerOr
	ELSE
	OR.B	TimerCount,D1
	ENDC
	MOVE.B	D1,IoBuf
	MOVE.B	D1,(A4)
	ELSE
	IFEQ	NO_TIMER7F
	MOVEQ	#0,D1
	BSR	TimerOr
	MOVE.B	D1,(A4)
	ELSE
	MOVE.B	TimerCount,(A4)	; timer counter (7 bits)
	ENDC
	ENDC
	ENDC
	RTS

; -------------------------------------------------------------------

readIO_1000_13FF:
	IFEQ	NO_TAP
	TST.B	TapOn
	BEQ.S	.one
	MOVE.B	TapPort,D1		; the tap: the pad on the selected socket
	BEQ.S	.one
	SUBQ.B	#1,D1
	BEQ.S	.two
	MOVEQ	#$0F,D1			; an empty socket, or none selected: nothing pressed
	BRA.S	TapOut
.two:	MOVE.B	TapJoy2,D1
	IFEQ	NO_SIX
	TST.B	SixTog
	BEQ.S	TapIn
	TST.B	SixAuto
	BEQ.S	TapIn
	TST.B	Six2
	BEQ.S	TapIn
	MOVE.B	TapJoy6,D1		; a six-button pad on its second page
	ENDC
	BRA.S	TapIn
.one:
	ENDC
	MOVE.B	JoyX(A3),D1
	IFEQ	NO_SIX
	TST.B	SixTog
	BEQ.S	.p1
	TST.B	SixAuto
	BEQ.S	.p1
	TST.B	Six1
	BEQ.S	.p1
	MOVE.B	Joy6,D1			; a six-button pad on its second page: III-VI, directions 0000
.p1:
	ENDC
	IFEQ	NO_TAP
TapIn:
	ENDC
	IFEQ	NO_IOBUF
	BTST	#0,PadLatch		; (IOAM+$1000 holds the last read as well)
	ELSE
	BTST	#0,IOAM+$1000
	ENDC
	BNE.S	KeyLow
	LSR.B	#4,D1
KeyLow:
	NOT.B	D1
	AND.B	#$0F,D1
	IFEQ	NO_IOBUF
	BTST	#1,PadLatch		; CLR high: the pad gives 0
	BEQ.S	.noClr
	CLR.B	D1
.noClr:
	ENDC
	IFEQ	NO_TAP
TapOut:
	ENDC
	IFEQ	NO_IOREAD
	OR.B	#$30,D1			; bits 4 and 5 read 1
	ENDC
	IFEQ	NO_IOBUF
	MOVE.B	D1,IoBuf
	ENDC
	MOVE.B	D1,(A4)
	RTS

; -------------------------------------------------------------------

	IFEQ	NO_TAP
; A $1000 write (new value at (A4), PadLatch = the last one) through the tap: a rising SEL
; with CLR low selects the next socket (at most past the fifth), a rising CLR with SEL high
; selects the first. The selected pad sees the write as a pad on its own would.
TapWrite:
	TST.B	TapOn
	BEQ.S	.x
	MOVEM.L	D1-D2,-(SP)
	MOVE.B	(A4),D1
	MOVE.B	PadLatch,D2
	BTST	#1,D1
	BNE.S	.nadv
	BTST	#0,D2
	BNE.S	.nadv
	BTST	#0,D1
	BEQ.S	.nadv
	CMP.B	#5,TapPort
	BCC.S	.nadv
	ADDQ.B	#1,TapPort
.nadv:	BTST	#0,D1
	BEQ.S	.done
	BTST	#1,D2
	BNE.S	.done
	BTST	#1,D1
	BEQ.S	.done
	CLR.B	TapPort
.done:	MOVEM.L	(SP)+,D1-D2
.x:	RTS
	ENDC

readIO_1400_17FF:
	IFEQ	NO_TIMER
	AND.W	#$0003,D0
	IFEQ	NO_IOBUF
; Only the low three bits are driven: the rest is the buffer (Download: STA $1403 with the
; VDC status in A, then LDA $1403 / AND #$20 to see which interrupt it was). Reads load
; the buffer too. $1400/$1401 are not driven at all.
	CMP.W	#$0002,D0
	BCC.S	.drv
	MOVE.B	IoBuf,(A4)
	RTS
.drv:	BNE.S	.pend
	MOVE.B	IOAM+$1402,D1		; the mask stays in the low bits of IOAM+$1402
	BRA.S	.mix
.pend:	MOVE.B	IRQ_Pending(A3),D1	; $1403: bit2 timer, bit1 IRQ1, bit0 IRQ2 pending
.mix:	AND.B	#$07,D1
	MOVE.B	IoBuf,D0
	AND.B	#$F8,D0
	OR.B	D0,D1
	MOVE.B	D1,IoBuf
	MOVE.B	D1,(A4)
	RTS
	ELSE
	CMP.W	#$0003,D0
	BNE.S	.notStatus
	MOVE.B	IRQ_Pending(A3),D1	; $1403: bit2 timer, bit1 IRQ1, bit0 IRQ2 pending
	AND.B	#$07,D1
	MOVE.B	D1,(A4)
.notStatus:
	ENDC
	ENDC
	RTS

; -------------------------------------------------------------------

readIO_1800_1FFF:
	IFEQ	NO_CD
	TST.B	CdOn
	BEQ.S	.noCd
	JMP	CdReadIO
.noCd:
	ENDC
	RTS

; -------------------------------------------------------------------


; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-


; -------------------------------------------------------------------

	IFEQ	NO_ARCADE
TrapWrite:
	BMI.L	ArcWrite
	ENDC
WriteIO:
	MOVE.L	A4,D0
	SUB.L	#IOAM,D0
	BCS.S	WriteIO_RET
	IFEQ	NO_IOSLOT
	CMP.L	#$2000,D0		; not the I/O page
	BCC.S	WriteIO_RET
	ENDC


	CMP.W	#$0400,D0
	BCS.S	writeIO_0000_03FF

	CMP.W	#$0800,D0
	BCS	writeIO_0400_07FF

;	CMP.W	#$0002,D0
;	BEQ	Escr0002
;	CMP.W	#$0003,D0
;	BEQ	Escr0003

;	CMP.W	#$0404,D0
;	BEQ	Escr0404
;	CMP.W	#$0405,D0
;	BEQ	Escr0405

	IFEQ	NO_TIMER
	IFEQ	NO_IOBUF
; $0800-$17FF: the byte stays on the I/O buffer (one MOVE.B on the PSG path).
	CMP.W	#$0C00,D0
	BCS.S	.psgBuf
	CMP.W	#$1800,D0
	BCC.S	.notTimerIrq
	MOVE.B	(A4),IoBuf
	CMP.W	#$1000,D0
	BCS	writeTimer
	CMP.W	#$1400,D0
	BCC	writeIrqPort
	IFEQ	NO_TAP
	BSR	TapWrite
	ENDC
	IFEQ	NO_SIX
	BTST	#1,(A4)			; a rising CLR turns the six-button pads' page (Avenue Pad 6)
	BEQ.S	.ns
	BTST	#1,PadLatch
	BNE.S	.ns
	NOT.B	SixTog
	ADDQ.B	#1,SixEdges
.ns:
	ENDC
	MOVE.B	(A4),PadLatch
	RTS
.psgBuf:
	MOVE.B	(A4),IoBuf
	ELSE
	CMP.W	#$0C00,D0
	BCS.S	.notTimerIrq
	CMP.W	#$1000,D0
	BCS	writeTimer
	CMP.W	#$1400,D0
	BCS.S	.notTimerIrq
	CMP.W	#$1800,D0
	BCS	writeIrqPort
	ENDC
.notTimerIrq:
	ENDC
	IFEQ	NO_CD
	CMP.W	#$1800,D0		; the CD unit
	BCC	writeIO_1800_1FFF
	ENDC
	IFEQ	NO_PSGWAVE
	CMP.W	#$0C00,D0		; D0 >= $0800 here
	BCC.S	WriteIO_RET
	JMP	PSGWrite
	ELSE
	CMP.W	#$0802,D0
	BEQ	Escr080x
	CMP.W	#$0803,D0
	BEQ	Escr080x
	CMP.W	#$0804,D0
	BEQ	Escr080x
	CMP.W	#$0806,D0
	BEQ	Escr0806
	ENDC
WriteIO_RET:
	RTS

; -------------------------------------------------------------------

; writes to a VDC; \1 = 2: the SuperGrafx's second VDC (Sgx.asm)
VDCWRITE:	MACRO
writeIO_0000_03FF\1:
	AND.W	#$0003,D0
	IFEQ	NO_DOTMIX
	BEQ	writeIO_0000\1
	ELSE
	BEQ.S	writeIO_0000\1
	ENDC
VdcWrIn\1:

	BTST	#1,D0
	BEQ.S	WriteIO_RET\1

	AND.W	#$0001,D0
	MOVEQ	#0,D1
	MOVE.B	VDP_Index\1(A3),D1
	AND.W	#$001F,D1
	LSL.W	#1,D1
	BCHG	#0,D0
	OR.W	D0,D1
	MOVE.B	(A4),(VDP_Regs\1.L,D1.W)
	BCHG	#0,D0

	MOVE.B	VDP_Index\1(A3),D1
	AND.W	#$001F,D1
	IFNE	VdcLog
	JSR	VdcLogW
	ENDC
	IFEQ	NO_RTG
	CMP.W	#$0005,D1
	BNE.S	.noCR
	JSR	RtgCRLog\1		; RTG: control register writes per line
.noCR:
	IFEQ	NO_DOTMIX
	CMP.W	#$000A,D1
	BCS.S	.noHT
	CMP.W	#$000B,D1
	BHI.S	.noHT
	JSR	RtgHTLog\1		; RTG: horizontal timing writes per line
.noHT:
	ENDC
	ENDC
	CMP.W	#$0002,D1
	BEQ.S	writeVDP_02\1
	IFEQ	NO_VDCREAD
	CMP.W	#$0001,D1
	BNE.S	.noR1
	TST.W	D0
	BNE	VdcFetch\1		; MARR high byte: the buffer loads
	RTS
.noR1:
	ENDC
	CMP.W	#$0007,D1
	IFEQ	NO_VDCDMA&NO_VDCREAD
	BEQ	writeVDP_07\1
	ELSE
	BEQ.S	writeVDP_07\1
	ENDC
	CMP.W	#$0008,D1
	IFEQ	NO_VDCDMA&NO_VDCREAD
	BEQ	writeVDP_08\1
	ELSE
	BEQ.S	writeVDP_08\1
	ENDC
	IFEQ	NO_VDCDMA
	CMP.W	#$0012,D1
	BEQ	writeVDP_12\1
	CMP.W	#$0013,D1
	BEQ	writeVDP_13\1
	ENDC
	RTS

writeIO_0000\1:
	MOVE.B	(A4),D0
	AND.B	#$1F,D0
	MOVE.B	D0,VDP_Index\1(A3)
	RTS

writeVDP_02\1:
	TST.W	D0
	IFEQ	NO_VDCREAD
	BEQ	WriteIO_RET\1
	ELSE
	BEQ.S	WriteIO_RET\1
	ENDC
	IFEQ	NO_VRAMEND
	TST.B	VDP_Regs\1		; MAWR $8000+: no VRAM, the write is lost, MAWR steps
	BMI.S	writeVDP_02x\1
	ENDC

	MOVE.W	VDP_Regs\1,D1
	AND.W	#$7FFF,D1

	MOVE.W	VDP_Regs\1+(2*2),D0
;	ROR.W	#8,D0
	IFNE	DbgProbe
	ADDQ.W	#1,PrbCpu
	CMP.W	(VRAM\1,D1.W*2),D0
	BEQ.S	.prw
	ADDQ.W	#2,PrbChg
.prw:
	ENDC
	IFEQ	NO_VRAMSAME
	CMP.W	(VRAM\1,D1.W*2),D0	; the same value: the tile need not be drawn again
	BEQ.S	.vsame
	ENDC
	MOVE.W	D0,(VRAM\1,D1.W*2)

	MOVE.W	D1,D0
	LSR.W	#4,D0
	ST	(TabRedef\1,D0.W)
.vsame:

	MOVE.B	(VDP_Regs\1+(5*2)),D0
	LSR.B	#3,D0
	AND.W	#$0003,D0

	ADD.W	(VDP_Sumas\1.W,PC,D0.W*2),D1

	MOVE.W	D1,VDP_Regs\1
	RTS
	IFEQ	NO_VRAMEND
writeVDP_02x\1:
	MOVE.B	(VDP_Regs\1+(5*2)),D0
	LSR.B	#3,D0
	AND.W	#$0003,D0
	MOVE.W	VDP_Regs\1,D1
	ADD.W	(VDP_Sumas\1.W,PC,D0.W*2),D1
	MOVE.W	D1,VDP_Regs\1
	RTS
	ENDC


writeVDP_07\1:
	IFNE	NO_SCRLO
	TST.W	D0
	BEQ	WriteIO_RET\1
	ENDC

	bsr	logScrollXY\1

	RTS


writeVDP_08\1:
	IFNE	NO_SCRLO
	TST.W	D0
	BEQ	WriteIO_RET\1
	ENDC

	bsr	logScrollXY\1

	RTS


logScrollXY\1:
	IFEQ	NO_SCRLO
; Either byte of R7/R8 counts (HuZERO writes only BXR's low byte, every line).
; D1.W = 7: a BXR write; the entry's BYR is set so the BG row runs on from the
; entry before (only a BYR write reloads the row counter). Else BXR and BYR as
; they are (R8 write, frame start).
	movem.l	d0/d2/a0,-(sp)
	move.l	ScrollChangesIndex\1(A3),a0
	move.w	ScanLine(A3),d0
	bne.s	.sl1
	cmp.l	ScrollChangesNow\1(A3),a0	; line 0: first entry of the frame?
	beq.s	.full
	bra.s	.upd			; no: entries on line 0 replace each other
.sl1:
	IFEQ	NO_RCRLATE
; Our line starts where the VDC raises the raster IRQ, about 56 cycles before its line
; ends (Mesen: IRQ at hclock 1190-1200 of 1365). A write that soon still takes effect
; on this line (Dungeon Explorer's status panel: R8 at hclock 1353).
	cmp.l	#(455-56)<<16,d2	; (upper word of D2: cycles left in the line)
	bcs.s	.sl2
	tst.b	CpuSlow
	bne.s	.sl2
	subq.w	#1,d0
.sl2:
	ENDC
	cmp.w	#(224),d0
	IFEQ	NO_RTG|NO_RTGFIX
	bcc.s	.late
.inPic:
	ELSE
	bcc.s	.skip
	ENDC
	addq.w	#1,d0
	cmp.w	-6(a0),d0
	beq.s	.upd
	cmp.w	#7,d1
	bne.s	.full
	move.w	-6(a0),d2		; BXR only: row = B0 + y - L0 (+1 if L0 > 0)
	bne.s	.bx1			; = B' + 1 + y - L  ->  B' = B0 + L - max(L0,1)
	moveq	#1,d2
.bx1:	neg.w	d2
	add.w	d0,d2
	add.w	-2(a0),d2
	move.w	d0,(a0)+
	move.w	VDP_Regs\1+(7*2),(a0)+
	move.w	d2,(a0)+
	bra.s	.done
.full:	move.w	d0,(a0)+
	move.l	VDP_Regs\1+(7*2),(a0)+	; regs 7 + 8
.done:	move.l	a0,ScrollChangesIndex\1(A3)
	move.w	#-1,(a0)
.skip:	movem.l	(sp)+,d0/d2/a0
	rts
.upd:	cmp.w	#7,d1
	bne.s	.updf
	move.w	VDP_Regs\1+(7*2),-4(a0)	; BXR only: the entry's row stays
	bra.s	.skip
.updf:	move.l	VDP_Regs\1+(7*2),-4(a0)
	bra.s	.skip
	IFEQ	NO_RTG|NO_RTGFIX
.late:	tst.b	RtgOn			; RTG shows 240 lines: keep changes up to line 239
	beq.s	.skip
	cmp.w	#(240),d0
	bcs.s	.inPic
	bra.s	.skip
	ENDC
	ELSE

	movem.l	d0/a0,-(sp)

	move.l	ScrollChangesIndex\1(A3),a0

	move.w	ScanLine(A3),d0
	beq.s	.insertScrollChange

	cmp.w	#(224),d0
	IFEQ	NO_RTG|NO_RTGFIX
	bcc.s	.late
.inPic:
	ELSE
	bcc.s	.skipScrollChange
	ENDC

	addq.w	#1,d0

	cmp.w	-6(a0),d0
	beq.s	.updateScrollChange

.insertScrollChange:
	move.w	d0,(a0)+
.update:
	move.l	VDP_Regs\1+(7*2),(a0)+	; store regs 7 + 8

	move.l	a0,ScrollChangesIndex\1(A3)

	move.w	#-1,(a0)
.skipScrollChange:
	movem.l	(sp)+,d0/a0
	rts

.updateScrollChange:
	move.l	VDP_Regs\1+(7*2),-4(a0)	; store regs 7 + 8
	bra.s	.skipScrollChange
	IFEQ	NO_RTG|NO_RTGFIX
.late:	tst.b	RtgOn			; RTG shows 240 lines: keep changes up to line 239
	beq.s	.skipScrollChange	; (AGA: its copper list covers 224)
	cmp.w	#(240),d0
	bcs.s	.inPic
	bra.s	.skipScrollChange
	ENDC
	ENDC	; NO_SCRLO





	ENDM
	VDCWRITE
; -------------------------------------------------------------------

writeIO_0400_07FF:
	AND.W	#$0007,D0
	IFEQ	NO_DOTMIX|NO_RTG
	BEQ.S	writeIO_0400
	ENDC
	CMP.W	#$0002,D0
	BEQ.S	writeIO_0402
	CMP.W	#$0003,D0
	BEQ.S	writeIO_0403
	CMP.W	#$0004,D0
	BEQ.S	writeIO_0404
	CMP.W	#$0005,D0
	BEQ.S	writeIO_0405
	RTS
	IFEQ	NO_DOTMIX|NO_RTG
writeIO_0400:
	MOVE.B	(A4),VceCtl		; the dot clock (bits 0-1): RtgFrame takes it per line
	JMP	RtgHTLog
	ENDC
writeIO_0402:
	MOVE.B	(A4),PAL_Index+1(A3)
	RTS
writeIO_0403:
	MOVE.B	(A4),PAL_Index+0(A3)
	RTS
writeIO_0404:
	MOVE.B	(A4),PAL_Data+1(A3)
	IFEQ	NO_VCELO
	MOVE.W	PAL_Index(A3),D1	; the low byte goes in now, bit 8 stays
	AND.W	#$01FF,D1
	MOVE.B	(VDP_Pal.L,D1.W*2),PAL_Data+0(A3)
	AND.B	#1,PAL_Data+0(A3)
	BRA.S	VcePut
	ENDC
	RTS
writeIO_0405:
	MOVE.B	(A4),PAL_Data+0(A3)

	MOVE.W	PAL_Index(A3),D1
	AND.W	#$01FF,D1
	IFEQ	NO_VCELO
	AND.B	#1,PAL_Data+0(A3)	; bit 8 only, the low byte is the entry's own
	MOVE.B	(VDP_Pal+1.L,D1.W*2),PAL_Data+1(A3)
	BSR.S	VcePut
	ADDQ.W	#1,D1
	MOVE.W	D1,PAL_Index(A3)
	RTS
VcePut:
	ENDC
	IFEQ	NO_RTG|NO_RTGPAL
	TST.B	RtgOn			; RTG: colour writes per line (mid-frame palette)
	BEQ.S	.npl
	JSR	RtgPalLog
.npl:
	ENDC
	IFEQ	NO_BGLINE|NO_BGMASK
	TST.W	D1			; AGA: colour 0 follows the raster
	BNE.S	.nbl
	JSR	BgColLog
.nbl:
	ENDC
	MOVE.W	PAL_Data(A3),(VDP_Pal.L,D1.W*2)
	IFEQ	NO_VCELO
	RTS
	ENDC
	ADDQ.W	#1,D1
	MOVE.W	D1,PAL_Index(A3)
	RTS

; -------------------------------------------------------------------

writeIO_0800_0BFF:
	RTS

; -------------------------------------------------------------------

writeIO_0C00_0FFF:
	RTS

; -------------------------------------------------------------------

writeIO_1000_13FF:
	RTS

; -------------------------------------------------------------------

writeIO_1400_17FF:
	RTS

; -------------------------------------------------------------------

writeIO_1800_1FFF:
	IFEQ	NO_CD
	TST.B	CdOn
	BEQ.S	.noCd
	JMP	CdWriteIO
.noCd:
	ENDC
	RTS

; -------------------------------------------------------------------





Escr080x:
	MOVE.B	IOAM+$800,D1
	AND.W	#$0007,D1
	LSL.W	#3,D1
	AND.W	#$0007,D0
	ADD.B	D0,D1
	MOVE.B	(A4),(PSGBuffer,D1.W)
	RTS

Escr0806:
	RTS

	MOVE.B	IOAM+$800,D1
	AND.W	#$0007,D1
	MOVE.W	(PSGWaveCnt.L,D1.W*2),D0
	ADDQ.B	#1,D0
	AND.W	#$001F,D0
	MOVE.W	D0,(PSGWaveCnt.L,D1.W*2)

	LSL.W	#5,D1
	ADD.W	D0,D1
	MOVE.B	(A4),D2
	LSL.B	#3,D2
;juan;	MOVE.B	D2,(Onda0.L,D1.W)
	RTS

; -------------------------------------------------------------------
; HuC6280 timer (not in Juan's alpha; NO_TIMER=1 removes it).
; $0C00 write: reload value (7 bits). $0C01 write bit0: start/stop.
; Reads of $0C00-$0FFF give the counter. The counter steps every 1024
; CPU cycles at 7.16 MHz; a line is 455 such cycles. On underflow it
; reloads and sets the timer interrupt (bit 2), which stays pending
; until a write to $1403.
	IFEQ	NO_TIMER
writeTimer:
	BTST	#0,D0
	BNE.S	.control
	MOVE.B	(A4),D1
	AND.B	#$7F,D1
	MOVE.B	D1,TimerReload
	RTS
.control:
	BTST	#0,(A4)
	BEQ.S	.stop
	TST.B	TimerOn
	BNE.S	.done
	ST	TimerOn
	MOVE.B	TimerReload,TimerCount
	CLR.W	TimerAcc
	RTS
.stop:
	SF	TimerOn
.done:
	RTS

writeIrqPort:
	AND.W	#$0003,D0
	CMP.W	#$0003,D0		; $1403 write: acknowledge the timer interrupt
	BNE.S	.done
	BCLR	#2,IRQ_Pending(A3)
.done:
	RTS

; Called once per emulated line (PCE_Start). Uses D0/D1 only.
TimerLine:
	TST.B	TimerOn
	BEQ.S	.done
	MOVE.W	TimerAcc,D0
	ADD.W	#455,D0
	CMP.W	#1024,D0
	BCS.S	.store
	SUB.W	#1024,D0
	SUBQ.B	#1,TimerCount
	BPL.S	.store
	MOVE.B	TimerReload,TimerCount
	OR.B	#$04,IRQ_Pending(A3)
	IFEQ	DdaTickOff
	ADDQ.W	#1,TimerTicks		; DDA capture: samples by timer tick (PSG.asm)
	ENDC
.store:
	MOVE.W	D0,TimerAcc
.done:
	RTS

	IFEQ	NO_TIMER7F
; D1.B |= the counter as a read sees it. Counting down from 0 it shows $7F for a moment before the
; reload (Mesen: Battle Royale's LDA $0C00 / BEQ with reload 0 reads $7F once, just before the
; IRQ). Our underflow lands at the end of a line, so: counter 0, timer on, the tick falls at the end
; of this line and 12 cycles or fewer are left in it (a 9-cycle polling loop always sees it).
TimerOr:
	TST.B	TimerCount
	BNE.S	.cnt
	TST.B	TimerOn
	BEQ.S	.x
	CMP.W	#1024-455,TimerAcc
	BCS.S	.x
	IFEQ	NO_CYCREG
	CMP.L	#13<<16,D2		; upper word: cycles left in the line
	ELSE
	CMP.W	#13,(A3)		; Cycles(A3)
	ENDC
	BCC.S	.x
	OR.B	#$7F,D1
.x:	RTS
.cnt:	OR.B	TimerCount,D1
	RTS
	ENDC
TimerReload:	DC.B	0
TimerCount:	DC.B	0
TimerOn:	DC.B	0
	EVEN
TimerAcc:	DC.W	0
	IFEQ	DdaTickOff
TimerTicks:	DC.W	0
	ENDC
IntVector:	DC.W	$FFF8
	ENDC

	IFEQ	NO_IOBUF
IoBuf:	DC.B	0
PadLatch:	DC.B	0
	ENDC
	IFEQ	NO_TAP
TapOn:		DC.B	0		; a pad on each port
TapPort:	DC.B	5		; the selected socket, 5 = none
TapJoy2:	DC.B	0		; player 2's bits, as JoyX
	EVEN
	ENDC
	IFEQ	NO_SIX
SixTog:		DC.B	0		; the six-button pads' page: 0 = I, II, Select, Run; $FF = III-VI
	EVEN
SixEdges:	DC.B	0		; CLR rising edges in this PCE frame
SixCnt:		DC.B	0		; frames with pad reads in this window
SixSum:		DC.B	0		; CLR rising edges in this window
SixAuto:	DC.B	0		; the game reads six-button pads: their second page is shown
Six1:		DC.B	0		; player 1's pad is a six-button one
Six2:		DC.B	0		; player 2's
Joy6:		DC.B	$0F		; player 1's second page, as JoyX: III-VI in bits 4-7
TapJoy6:	DC.B	$0F		; player 2's
	EVEN
	ENDC
PSGWaveCnt:	DS.W	8
PSGBuffer:	DS.B	8*8


Escr0002:
	MOVEQ	#0,D1
	MOVE.B	VDP_Index(A3),D1
	MOVE.B	(A4),(VDP_Regs+1.L,D1.W*2)

	CMP.B	#2,D1
	BEQ.S	EscribeVRAM2

	RTS

Escr0003:
	MOVEQ	#0,D1
	MOVE.B	VDP_Index(A3),D1
	MOVE.B	(A4),(VDP_Regs.L,D1.W*2)

	CMP.B	#2,D1
	BEQ.S	EscribeVRAM3

	RTS

EscribeVRAM2:
	MOVE.W	VDP_Regs,D1
	AND.W	#$7FFF,D1
	IFNE	DbgProbe
	MOVE.B	(A4),D0
	CMP.B	(VRAM+1,D1.W*2),D0
	BEQ.S	.prl
	ADDQ.W	#1,PrbChg
.prl:
	ENDC
	IFEQ	NO_VRAMSAME
	MOVE.B	(A4),D0
	CMP.B	(VRAM+1,D1.W*2),D0	; the same value: the tile need not be drawn again
	BEQ.S	.vsame
	ENDC
	MOVE.B	(A4),(VRAM+1,D1.W*2)

	LSR.W	#4,D1
	ST	(TabRedef,D1.W)
.vsame:
	RTS

EscribeVRAM3:
	MOVE.W	VDP_Regs,D1
	AND.W	#$7FFF,D1
	IFNE	DbgProbe
	ADDQ.W	#1,PrbCpu
	MOVE.B	(A4),D0
	CMP.B	(VRAM,D1.W*2),D0
	BEQ.S	.prh
	ADDQ.W	#1,PrbChg
.prh:
	ENDC
	IFEQ	NO_VRAMSAME
	MOVE.B	(A4),D0
	CMP.B	(VRAM,D1.W*2),D0	; the same value: the tile need not be drawn again
	BEQ.S	.vsame
	ENDC
	MOVE.B	(A4),(VRAM,D1.W*2)

	MOVE.W	D1,D0
	LSR.W	#4,D0
	ST	(TabRedef,D0.W)
.vsame:

	MOVE.B	(VDP_Regs+(5*2)),D0
	LSR.B	#3,D0
	AND.W	#$0003,D0

	ADD.W	(VDP_Sumas.W,PC,D0.W*2),D1

	MOVE.W	D1,VDP_Regs
	RTS

VDP_Sumas:DC.W	1,32,64,128


Escr0404:
	MOVEQ	#0,D1
	MOVE.W	IOAM+$402,D1
	ROR.W	#8,D1
	AND.W	#$01FF,D1
	MOVE.B	(A4),(VDP_Pal+0.L,D1.W*2)
	RTS

Escr0405:
	MOVEQ	#0,D1
	MOVE.W	IOAM+$402,D1
	ROR.W	#8,D1
	AND.W	#$01FF,D1
	MOVE.B	(A4),(VDP_Pal+1.L,D1.W*2)
	ADDQ.W	#1,D1
	ROR.W	#8,D1
	MOVE.W	D1,IOAM+$402
	RTS


	CNOP	0,8
VDP_Regs:	DS.W	256

	CNOP	0,8
VDP_Pal:	DS.W	512


; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-


; the VDC's DMAs and vblank; \1 = 2: the SuperGrafx's second VDC (Sgx.asm)
VDCDMA:	MACRO
	IFEQ	NO_VDCDMA
writeVDP_13\1:				; SATB: one SAT copy at the next vblank
	TST.W	D0
	BEQ	WriteIO_RET\1
	ST	SatbPend\1
	RTS

writeVDP_12\1:				; LENR high byte starts the VRAM-VRAM DMA,
	TST.W	D0			; which runs in the vblank
	BEQ	WriteIO_RET\1
	MOVE.W	ScanLine(A3),D0
	CMP.W	VblLine\1,D0
	BCC.S	VdmaRun\1
	ST	VdmaPend\1
	RTS

; All at once: the words of the copy cost the CPU no time here. Afterwards SOUR and
; DESR have run on and LENR = $FFFF, as on the VDC; DCR bit 2/3: count down.
VdmaRun\1:
	MOVEM.L	D0-D4/A0,-(SP)
	CLR.B	VdmaPend\1
	LEA	VRAM\1,A0
	MOVE.W	VDP_Regs\1+($10*2),D0
	MOVE.W	VDP_Regs\1+($11*2),D1
	MOVE.W	VDP_Regs\1+($12*2),D2
	MOVEQ	#1,D3
	BTST	#2,VDP_Regs\1+1+($0F*2)
	BEQ.S	.s
	MOVEQ	#-1,D3
.s:	MOVEQ	#1,D4
	BTST	#3,VDP_Regs\1+1+($0F*2)
	BEQ.S	.lp
	MOVEQ	#-1,D4
.lp:	TST.W	D1			; DESR $8000+: no VRAM there
	BMI.S	.nx
	AND.W	#$7FFF,D0
	MOVE.W	(A0,D0.W*2),(A0,D1.W*2)
	MOVE.W	D1,-(SP)
	LSR.W	#4,D1
	ST	(TabRedef\1,D1.W)
	MOVE.W	(SP)+,D1
	IFNE	DbgProbe
	ADDQ.W	#1,PrbDma
	ENDC
.nx:	ADD.W	D3,D0
	ADD.W	D4,D1
	DBF	D2,.lp
	MOVE.W	D0,VDP_Regs\1+($10*2)
	MOVE.W	D1,VDP_Regs\1+($11*2)
	MOVE.W	#$FFFF,VDP_Regs\1+($12*2)
	BTST	#1,VDP_Regs\1+1+($0F*2)
	BEQ.S	.q
	OR.B	#$10,Status\1(A3)
	OR.B	#IRQ1_INT,IRQ_Pending(A3)
.q:	MOVEM.L	(SP)+,D0-D4/A0
	RTS

; The line loop, on the vblank line, IRQ or no IRQ: the vblank IRQ if it is on,
; the SAT copy if R13 was written or DCR bit 4 repeats it (its end IRQ comes
; 3 lines later, Mesen: Legendary Axe, line 249 -> 252), the waiting VRAM DMA.
VdcVblank\1:
	MOVEM.L	D0/D1/A0/A1,-(SP)
	BTST	#3,VDP_Regs\1+1+(5*2)
	BEQ.S	.nvi
	OR.B	#STATUS_VBLANK_INT,Status\1(A3)
	OR.B	#IRQ1_INT,IRQ_Pending(A3)
.nvi:	TST.B	SatbPend\1
	BNE.S	.sat
	BTST	#4,VDP_Regs\1+1+($0F*2)
	BEQ.S	.nsat
.sat:	CLR.B	SatbPend\1
	LEA	VRAM\1,A0			; from word SATB on, wrapping at the end of VRAM
	MOVE.W	VDP_Regs\1+($13*2),D1
	LEA	SpriteCoor\1,A1
	MOVE.W	#(256)-1,D0
.sl:	AND.W	#$7FFF,D1
	MOVE.W	(A0,D1.W*2),(A1)+
	ADDQ.W	#1,D1
	DBF	D0,.sl
	MOVE.B	#4,SatbWait\1		; (this line counts)
.nsat:	TST.B	VdmaPend\1
	BEQ.S	.x
	BSR	VdmaRun\1
.x:	MOVEM.L	(SP)+,D0/D1/A0/A1
	RTS

	IFEQ	NO_VDLATE
RrLine\1:	DC.W	-1
VdLate\1:	DC.W	-1
	ENDC
	IFEQ	NO_VDMID|NO_VDLATE
VdMid\1:	DC.W	0		; (byte used)
	ENDC
VblLine\1:	DC.W	251
SatbPend\1:	DC.B	0
VdmaPend\1:	DC.B	0
SatbWait\1:	DC.B	0
	CNOP	0,2
	ENDC

	ENDM
	VDCDMA
; -------------------------------------------------------------------

	CNOP	0,8
DirMappers:	DS.L	256*2	; 00-FF

IOAM:	DS.B	8*1024
IRAM:	DS.B	8*1024
SRAM:	DS.B	8*1024
	IFEQ	NO_BRAMSAVE
BramDisk:	DS.B	8*1024	; the BRAM as it is on disk, to see if the game changed it
	ENDC

EROM:	DS.B	8*1024
LROM:	DS.B	8*1024

VRAM:	DS.B	64*1024		; - VRAM

;CRAM:	DS.B	8*1024		; - VRAM
;DRAM:	DS.B	8*1024		; - VRAM
;ERAM:	DS.B	8*1024		; - VRAM

		CNOP	0,8
TabRedef:	DS.B	2048	; 64Kb = 2048 Tiles GFX (32 bytes each tile)


	CNOP	0,8

; -------------------------------------------------------------------
; -------------------------------------------------------------------
