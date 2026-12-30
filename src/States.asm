; =====================================================================
; Save states, stage 1: HuCards, from the menu (NO_STATES=0). Stage 2: CD
; games (CD unit, CD / Super / ADPCM RAM) and the Arcade Card (its ports, and
; its 2 MB PackBits-packed).
;
; A state is the machine at a frame boundary: the end of the main loop,
; where Esc leaves it with the CPU registers in Debug (Main.asm:Salir).
; The menu's States items save the paused game to PROGDIR:States/<name>.st1
; to .st4 (<name> as the backup RAM file's, BramMkName), or load one: Power
; ON with the state applied in RestartGame (StApply), then play.
;
; File (big-endian, written start to end, no Seek):
;   header: 'PCES', version.W, revision.W, flags.L (1 CD, 2 Arcade Card,
;     4 SF2 mapper, 8 Populous RAM, 16 backup RAM chunk, 32 SuperGrafx), frame.L (since
;     Power ON), game CRC-32.L (the ROM without its header), game size.L,
;     System Card CRC-32.L (0: a HuCard), build.L, name length.W, the name,
;     padded even
;   chunks: tag.L, length.L, version.W, flags.W (bit 0 packed, bit 15 may
;     be skipped), the data, padded even
;   END chunk: length 4, the CRC-32 of every byte before its CRC field.
; A file is read whole and checked (identity, CRC, every chunk, every value
; used as an index) before anything changes; a refused one leaves the paused
; game as it was. Nothing in the file is a host address: the PC is logical,
; bank tables, the dispatch table and the tile caches are built again.
; =====================================================================

ST_VER=1		; format version: older builds refuse a higher one
ST_HEAD=34		; header bytes before the name
ST_NAMEMAX=64
ST_BUFMAX=128*1024	; a HuCard state: about 92 KB, Populous's 125 KB
	IFEQ	NO_SGX
ST_BUFSGX=256*1024	; a SuperGrafx game's: about 184 KB
	ENDC
ST_BUFCD=512*1024	; a CD game's: the HuCard pieces + CD, Super and ADPCM RAM (about 420 KB)
ST_BUFARC=ST_BUFCD+$200000+$200000/64	; + the Arcade Card's 2 MB, PackBits' worst case
ST_FILEMAX=4*1024*1024	; bigger: not one of ours
	IFEQ	NO_SGX
ST_NCHUNK=21
	ELSE
ST_NCHUNK=17
	ENDC
ST_IDXCDU=11		; StChunks / StPtrs: the CD and Arcade Card chunks
ST_IDXARCR=16
	IFEQ	NO_SGX		; the SuperGrafx's four come after them
	IFNE	NO_CD
ST_IDXSGX=11
	ELSE
	IFNE	NO_ARCADE
ST_IDXSGX=15
	ELSE
ST_IDXSGX=17
	ENDC
	ENDC
	ENDC
StRenTries=5		; StPutSlot: renames of the .tmp tried before the direct write
ST_MENU=2		; the States menu's number in the strip (after Project, Cartridges)
STSUMMAX=8192		; (StSum test builds) frames with a sum

STF_CD=1
STF_ARC=2
STF_SF2=4
STF_POP=8
STF_BRAM=16
STF_SGX=32

ST_OK=0			; StCheck / StReadFile results
ST_DAMAGED=1
ST_NEWER=2
ST_OTHER=3
ST_NOMEM=4
ST_NOFILE=5
ST_CONSOLE=6

	SECTION	StCode,CODE

; -------------------------------------------------------------------
; StBuild: A0 = the CPU registers as MOVEM.L D0-D7/A0-A6 left them (Debug),
; A1 = a buffer of ST_BUFMAX. D0 = the file's length. All registers used.
StBuild:
	MOVE.L	A0,A4			; the registers
	MOVE.L	A1,A5			; the file's start
	LEA	Regs,A3
	BSR	StGameId
	MOVE.L	#'PCES',(A1)+
	MOVE.W	#ST_VER,(A1)+
	CLR.W	(A1)+			; revision
	BSR	StFlagsM
	MOVE.L	D0,(A1)+
	MOVE.L	StFrame,(A1)+
	MOVE.L	StGameCrc,(A1)+
	MOVE.L	StGameSize,(A1)+
	MOVE.L	StSysCrc,(A1)+		; System Card (CD games), else 0
	MOVE.L	#BUILDNUM,(A1)+
	MOVEQ	#0,D0
	MOVE.W	StStemLen,D0
	MOVE.W	D0,(A1)+
	LEA	StStem,A0
	BRA.S	.nt
.nl:	MOVE.B	(A0)+,(A1)+
.nt:	DBF	D0,.nl
	BSR	StEven

; CPU: A X Y P SP CpuSlow PC.W BlkDebt.L IRQ_Pending 0 TabMap(8) TnnCyclesCount.W
; ScanLine.W UnitStart.W CliRest.W
	MOVE.L	#'CPU ',D0
	MOVEQ	#30,D1
	BSR	StHead
	MOVE.B	28+3(A4),(A1)+		; A (D7)
	MOVE.B	16+3(A4),(A1)+		; X (D4)
	MOVE.B	20+3(A4),(A1)+		; Y (D5)
	MOVE.B	12+3(A4),D1		; P as an interrupt pushes it, from a copy of the flag bytes
	AND.W	#$000D,D1		; D3: N, Z, C
	MOVE.L	VFF(A3),D0
	AND.L	#$02402090,D0
	MOVEQ	#4-1,D2
.pf:	OR.B	D0,D1
	LSR.L	#8,D0
	DBF	D2,.pf
	LEA	Flags_Push,A0
	MOVE.B	(A0,D1.W),(A1)+		; P
	MOVE.B	24+3(A4),(A1)+		; SP (D6)
	MOVE.B	CpuSlow,(A1)+
	MOVE.L	52(A4),D0		; PC: A5 less its page's Restas word
	MOVE.L	40(A4),A0		; (A2)
	SUB.W	(A0),D0
	MOVE.W	D0,(A1)+
	MOVE.L	BlkDebt,(A1)+
	MOVE.B	IRQ_Pending(A3),(A1)+
	CLR.B	(A1)+
	MOVE.L	TabMap(A3),(A1)+
	MOVE.L	TabMap+4(A3),(A1)+
	MOVE.W	TnnCyclesCount(A3),(A1)+
	MOVE.W	ScanLine(A3),(A1)+
	MOVE.W	UnitStart,(A1)+
	MOVE.W	CliRest,(A1)+

; TIMR: reload, counter, on, 0, the cycle count.W
	MOVE.L	#'TIMR',D0
	MOVEQ	#6,D1
	BSR	StHead
	MOVE.B	TimerReload,(A1)+
	MOVE.B	TimerCount,(A1)+
	MOVE.B	TimerOn,(A1)+
	CLR.B	(A1)+
	MOVE.W	TimerAcc,(A1)+

; IOPG: IoBuf PadLatch TapPort SixTog SixEdges SixCnt SixSum SixAuto, the I/O page
	MOVE.L	#'IOPG',D0
	MOVE.L	#8+8192,D1
	BSR	StHead
	MOVE.B	IoBuf,(A1)+
	MOVE.B	PadLatch,(A1)+
	MOVE.B	TapPort,(A1)+
	MOVE.B	SixTog,(A1)+
	MOVE.B	SixEdges,(A1)+
	MOVE.B	SixCnt,(A1)+
	MOVE.B	SixSum,(A1)+
	MOVE.B	SixAuto,(A1)+
	LEA	IOAM,A0
	MOVE.L	#8192,D1
	BSR	StPut

	MOVE.L	#'WRAM',D0
	LEA	IRAM,A0
	IFEQ	NO_SGX
	TST.B	SgxOn
	BEQ.S	.wr
	MOVE.L	DirMappers+($F8*8),A0	; (IRAM holds the bank MPR1 selects: SgxTAM)
.wr:
	ENDC
	MOVE.L	#8192,D1
	BSR	StBlock
	MOVE.L	#'BRAM',D0
	LEA	SRAM,A0
	MOVE.L	#8192,D1
	BSR	StBlock

; VDC: 32 registers, Status, index, VdcBuf.W, VblLine.W, RrLine.W, VdLate.W, VdMid.W,
; SatbPend, VdmaPend, SatbWait, 0, the SAT
	MOVE.L	#'VDC ',D0
	MOVE.L	#80+512,D1
	BSR	StHead
	LEA	VDP_Regs,A0
	MOVEQ	#64,D1
	BSR	StPut
	MOVE.B	Status(A3),(A1)+
	MOVE.B	VDP_Index(A3),(A1)+
	MOVE.W	VdcBuf,(A1)+
	MOVE.W	VblLine,(A1)+
	MOVE.W	RrLine,(A1)+
	MOVE.W	VdLate,(A1)+
	MOVE.W	VdMid,(A1)+
	MOVE.B	SatbPend,(A1)+
	MOVE.B	VdmaPend,(A1)+
	MOVE.B	SatbWait,(A1)+
	CLR.B	(A1)+
	LEA	SpriteCoor,A0
	MOVE.L	#512,D1
	BSR	StPut

	MOVE.L	#'VRAM',D0
	LEA	VRAM,A0
	MOVE.L	#65536,D1
	BSR	StBlock

; VCE: index.W, data latch.W, control, 0, the 512 colours
	MOVE.L	#'VCE ',D0
	MOVE.L	#6+1024,D1
	BSR	StHead
	MOVE.W	PAL_Index(A3),(A1)+
	MOVE.W	PAL_Data(A3),(A1)+
	MOVE.B	VceCtl,(A1)+
	CLR.B	(A1)+
	LEA	VDP_Pal,A0
	MOVE.L	#1024,D1
	BSR	StPut

; PSG: select, master, LFO (2), registers (ch*8 + reg), wave indexes, waves
	MOVE.L	#'PSG ',D0
	MOVE.L	#4+64+8+192,D1
	BSR	StHead
	MOVE.B	PSGSel,(A1)+
	MOVE.B	PSGMaster,(A1)+
	MOVE.B	PSGLfo,(A1)+
	MOVE.B	PSGLfo+1,(A1)+
	LEA	PSGBuffer,A0
	MOVEQ	#64,D1
	BSR	StPut
	LEA	PSGWaveIdx,A0
	MOVEQ	#8,D1
	BSR	StPut
	LEA	PSGWave,A0
	MOVE.L	#192,D1
	BSR	StPut

	BSR	StFlagsM
	BTST	#2,D0			; STF_SF2
	BEQ.S	.nsf
	MOVE.L	#'SF2 ',D0
	MOVEQ	#2,D1
	BSR	StHead
	MOVE.W	Sf2Sel,(A1)+
	BSR	StFlagsM
.nsf:	BTST	#3,D0			; STF_POP
	BEQ.S	.npop
	MOVE.L	#'POPR',D0
	LEA	PopRAM,A0
	MOVE.L	#32*1024,D1
	BSR	StBlock
.npop:
	IFEQ	NO_SGX
	BSR	StFlagsM
	BTST	#5,D0			; STF_SGX
	BEQ	.nsgx
; VDC2: the second VDC, laid out as 'VDC '
	MOVE.L	#'VDC2',D0
	MOVE.L	#80+512,D1
	BSR	StHead
	LEA	VDP_Regs2,A0
	MOVEQ	#64,D1
	BSR	StPut
	MOVE.B	Status2(A3),(A1)+
	MOVE.B	VDP_Index2(A3),(A1)+
	MOVE.W	VdcBuf2,(A1)+
	MOVE.W	VblLine2,(A1)+
	MOVE.W	RrLine2,(A1)+
	MOVE.W	VdLate2,(A1)+
	MOVE.W	VdMid2,(A1)+
	MOVE.B	SatbPend2,(A1)+
	MOVE.B	VdmaPend2,(A1)+
	MOVE.B	SatbWait2,(A1)+
	CLR.B	(A1)+
	LEA	SpriteCoor2,A0
	MOVE.L	#512,D1
	BSR	StPut
	MOVE.L	#'VRM2',D0
	LEA	VRAM2,A0
	MOVE.L	#65536,D1
	BSR	StBlock
; WRM2: RAM banks $F9, $FA, $FB, each where TAM has left it ('WRAM' is $F8)
	MOVE.L	#'WRM2',D0
	MOVE.L	#3*8192,D1
	BSR	StHead
	MOVE.L	DirMappers+($F9*8),A0
	MOVE.L	#8192,D1
	BSR	StPut
	MOVE.L	DirMappers+($FA*8),A0
	MOVE.L	#8192,D1
	BSR	StPut
	MOVE.L	DirMappers+($FB*8),A0
	MOVE.L	#8192,D1
	BSR	StPut
; SGX: VPC $08-$0F, the zero page's bank ($F8-$FB), 0, the sprite tables this frame shows (VDC1's, VDC2's:
; their overflow lines go on past VDC1's vblank, where a frame ends here)
	MOVE.L	#'SGX ',D0
	MOVE.L	#10+2*512,D1
	BSR	StHead
	MOVE.L	VpcReg,(A1)+
	MOVE.L	VpcReg+4,(A1)+
	MOVE.B	SgxZpBk,(A1)+
	CLR.B	(A1)+
	LEA	SatShown,A0
	MOVE.L	#512,D1
	BSR	StPut
	LEA	SatShown2,A0
	MOVE.L	#512,D1
	BSR	StPut
.nsgx:
	ENDC
	IFEQ	NO_CD
	BSR	StFlagsM
	BTST	#0,D0			; STF_CD
	BEQ	.ncd
; CDU: ScBufPtr as base.W (0 none, 1 CdMem, 2 CdZeros, 3 ScResp), 0.W, offset.L; the
; CdSt0..CdSt1 block with its host pointers (ScBufPtr, AuTRam) zeroed
	MOVE.L	#'CDU ',D0
	MOVE.L	#8+CdSt1-CdSt0,D1
	BSR	StHead
	BSR	StBufBase
	MOVE.W	D0,(A1)+
	CLR.W	(A1)+
	MOVE.L	D1,(A1)+
	MOVE.L	A1,A2
	LEA	CdSt0,A0
	MOVE.L	#CdSt1-CdSt0,D1
	BSR	StPut
	CLR.L	ScBufPtr-CdSt0(A2)
	IFEQ	CdSndOff
	MOVE.L	#-1,AuTFirst-CdSt0(A2)	; derived: as the load sets them (looked up again,
	CLR.L	AuTLast-CdSt0(A2)	; capture buffers empty at a frame's end)
	CLR.L	AuTRam-CdSt0(A2)
	CLR.W	AuCapN-CdSt0(A2)
	CLR.W	AdCapN-CdSt0(A2)
	ENDC
	MOVE.L	#'CDRM',D0
	LEA	CdRam,A0
	MOVE.L	#64*1024,D1
	BSR	StBlock
	MOVE.L	#'SCRM',D0
	LEA	CdSRam,A0
	MOVE.L	#192*1024,D1
	BSR	StBlock
	MOVE.L	#'ADRM',D0
	LEA	AdRam,A0
	MOVE.L	#64*1024,D1
	BSR	StBlock
	IFEQ	NO_ARCADE
	BSR	StFlagsM
	BTST	#1,D0			; STF_ARC
	BEQ.S	.ncd
	MOVE.L	#'ARCP',D0		; ArcVal.L, ArcPorts (4 x 16), ArcLatch (2): one block
	LEA	ArcVal,A0
	MOVEQ	#4+4*16+2,D1
	BSR	StBlock
	MOVE.L	#'ARCR',(A1)+		; the 2 MB, PackBits (flags bit 0); its length set after
	MOVE.L	A1,A2
	CLR.L	(A1)+
	MOVE.W	#1,(A1)+
	MOVE.W	#1,(A1)+
	MOVE.L	ArcRam,A0
	MOVE.L	#ARC_SIZE,D1
	BSR	StPack
	MOVE.L	A1,D0
	SUB.L	A2,D0
	SUBQ.L	#8,D0
	MOVE.L	D0,(A2)
	BSR	StEven
	ENDC
.ncd:
	ENDC
	MOVE.L	#'END ',(A1)+
	MOVE.L	#4,(A1)+
	MOVE.W	#1,(A1)+
	CLR.W	(A1)+
	MOVE.L	A5,A0
	MOVE.L	A1,D0
	SUB.L	A5,D0			; every byte before the CRC
	BSR	StCrc
	MOVE.L	D0,(A1)+
	MOVE.L	A1,D0
	SUB.L	A5,D0
	RTS

StBlock:				; D0 = tag, A0 = the data, D1 = its length (even)
	BSR.S	StHead
StPut:					; A0 -> A1, D1.L bytes; D1, D2 used
	MOVE.L	D1,D2
	LSR.L	#2,D2
	BRA.S	.lt
.ll:	MOVE.L	(A0)+,(A1)+
.lt:	DBF	D2,.ll
	AND.W	#3,D1
	BRA.S	.bt
.bl:	MOVE.B	(A0)+,(A1)+
.bt:	DBF	D1,.bl
	RTS

StHead:					; D0 = tag, D1 = length: the chunk's head at (A1)+
	MOVE.L	D0,(A1)+
	MOVE.L	D1,(A1)+
	MOVE.W	#1,(A1)+
	CLR.W	(A1)+
	RTS

StEven:	MOVE.L	A1,D0
	BTST	#0,D0
	BEQ.S	.x
	CLR.B	(A1)+
.x:	RTS

; StFlags: D0 = the header flags the inserted HuCard needs (as IO_SetCardtridge
; sets the card up: SF2 by its 320 pages, Populous by its title, as PopSetup).
	IFEQ	NO_SGX
; StFlagsM: the flags of the machine as it runs (StBuild): Console may have been changed since its Power ON.
StFlagsM:
	BSR.S	StFlags
	AND.B	#$FF-STF_SGX,D0
	TST.B	SgxOn
	BEQ.S	.x
	OR.B	#STF_SGX,D0
.x:	RTS
	ELSE
StFlagsM=StFlags
	ENDC
StFlags:
	MOVE.L	A0,-(SP)
	MOVEQ	#STF_BRAM,D0
	CMP.W	#320,PagCart
	BNE.S	.ns
	ADDQ.L	#STF_SF2,D0
.ns:	MOVE.L	DirCart,A0
	CMP.L	#'POPU',$80+$1F26(A0)
	BNE.S	.np
	CMP.L	#'LOUS',$80+$1F2A(A0)
	BNE.S	.np
	ADDQ.L	#STF_POP,D0
.np:
	IFEQ	NO_SGX
	MOVE.L	D0,-(SP)
	JSR	SgxDetect		; D0.B not 0: a SuperGrafx game
	BEQ.S	.nx
	OR.B	#STF_SGX,3(SP)
.nx:	MOVE.L	(SP)+,D0
	ENDC
	IFEQ	NO_CD
	TST.B	CdOn			; a disc: the CD pieces; the Arcade Card when its RAM came with it
	BEQ.S	.nc
	ADDQ.L	#STF_CD,D0
	IFEQ	NO_ARCADE
	TST.L	ArcRam
	BEQ.S	.nc
	ADDQ.L	#STF_ARC,D0
	ENDC
.nc:
	ENDC
	MOVE.L	(SP)+,A0
	RTS

; StBufNeed: D0 = the state buffer the inserted game needs.
StBufNeed:
	IFEQ	NO_SGX
	TST.B	SgxOn			; the paused machine is one, or the game in is to be one
	BNE.S	.sgx
	JSR	SgxDetect
	BEQ.S	.nsgx
.sgx:	MOVE.L	#ST_BUFSGX,D0
	RTS
.nsgx:
	ENDC
	MOVE.L	#ST_BUFMAX,D0
	IFEQ	NO_CD
	TST.B	CdOn
	BEQ.S	.x
	MOVE.L	#ST_BUFCD,D0
	IFEQ	NO_ARCADE
	TST.L	ArcRam
	BEQ.S	.x
	MOVE.L	#ST_BUFARC,D0
	ENDC
	ENDC
.x:	RTS

	IFEQ	NO_CD
; StBufBase: ScBufPtr as D0 = its base (0 none, 1 CdMem, 2 CdZeros, 3 ScResp) and
; D1 = the offset in it (the end itself allowed: the buffer used up).
StBufBase:
	MOVE.L	ScBufPtr,D1
	MOVEQ	#0,D0
	TST.L	D1
	BEQ.S	.x
	MOVEQ	#3,D0
	SUB.L	#ScResp,D1
	CMP.L	#16,D1
	BLS.S	.x
	ADD.L	#ScResp,D1
	MOVEQ	#2,D0
	SUB.L	#CdZeros,D1
	CMP.L	#2048+16,D1
	BLS.S	.x
	ADD.L	#CdZeros,D1
	MOVEQ	#1,D0
	SUB.L	CdMem,D1
	CMP.L	CdMemSize,D1
	BLS.S	.x
	MOVEQ	#0,D0			; none of them (a fault): the load refuses it
	MOVEQ	#-1,D1
.x:	RTS
	ENDC

	IFEQ	NO_CD|NO_ARCADE
; StPack: A0 = data, D1.L = its bytes -> PackBits at (A1)+ (a run of 3 to 128 equal
; bytes: 1-n and the byte; else 1 to 128 literal bytes: n-1 and the bytes).
StPack:
	MOVEM.L	D0-D4/A0/A2-A3,-(SP)
	LEA	(A0,D1.L),A2		; the end
.next:	MOVE.L	A2,D3
	SUB.L	A0,D3			; bytes left
	BEQ.S	.done
	CMP.L	#128,D3
	BLS.S	.c1
	MOVE.L	#128,D3
.c1:	MOVE.B	(A0),D0			; a run of the first byte?
	MOVEQ	#1,D2
.r:	CMP.L	D3,D2
	BCC.S	.rx
	CMP.B	(A0,D2.L),D0
	BNE.S	.rx
	ADDQ.L	#1,D2
	BRA.S	.r
.rx:	CMP.L	#3,D2
	BCS.S	.lit
	MOVEQ	#1,D4
	SUB.L	D2,D4
	MOVE.B	D4,(A1)+
	MOVE.B	D0,(A1)+
	ADD.L	D2,A0
	BRA.S	.next
.lit:	MOVEQ	#1,D2			; literals up to the next run of 3
.l:	CMP.L	D3,D2
	BCC.S	.lx
	LEA	(A0,D2.L),A3
	MOVE.L	A2,D4
	SUB.L	A3,D4
	CMP.L	#3,D4
	BCS.S	.ln
	MOVE.B	(A3),D0
	CMP.B	1(A3),D0
	BNE.S	.ln
	CMP.B	2(A3),D0
	BEQ.S	.lx
.ln:	ADDQ.L	#1,D2
	BRA.S	.l
.lx:	MOVE.B	D2,D4
	SUBQ.B	#1,D4
	MOVE.B	D4,(A1)+
	SUBQ.W	#1,D2
.lc:	MOVE.B	(A0)+,(A1)+
	DBF	D2,.lc
	BRA.S	.next
.done:	MOVEM.L	(SP)+,D0-D4/A0/A2-A3
	RTS

; StUnpack: A0 = PackBits data, D1.L = its bytes, A1 = the output (0: count only),
; D3.L = the bytes it must make. Z set: exactly D3 made from all of the input; never
; writes past D3 bytes. Registers kept.
StUnpack:
	MOVEM.L	D0-D4/A0-A2,-(SP)
	LEA	(A0,D1.L),A2
	MOVEQ	#0,D4			; bytes made
.n:	CMP.L	A2,A0
	BCC.S	.end
	MOVE.B	(A0)+,D0
	EXT.W	D0
	EXT.L	D0
	BMI.S	.run
	ADDQ.L	#1,D0			; n-1: n literal bytes
	MOVE.L	A2,D2
	SUB.L	A0,D2
	CMP.L	D0,D2
	BCS.S	.bad
	MOVE.L	D4,D2
	ADD.L	D0,D2
	CMP.L	D3,D2
	BHI.S	.bad
	MOVE.L	D2,D4
	MOVE.L	A1,D2
	BEQ.S	.skl
	SUBQ.W	#1,D0
.lc:	MOVE.B	(A0)+,(A1)+
	DBF	D0,.lc
	BRA.S	.n
.skl:	ADD.L	D0,A0
	BRA.S	.n
.run:	CMP.L	#-128,D0		; no-op
	BEQ.S	.n
	NEG.L	D0
	ADDQ.L	#1,D0			; 1-n: n copies of the next byte
	CMP.L	A2,A0
	BCC.S	.bad
	MOVE.L	D4,D2
	ADD.L	D0,D2
	CMP.L	D3,D2
	BHI.S	.bad
	MOVE.L	D2,D4
	MOVE.B	(A0)+,D2
	MOVE.L	A1,D1
	BEQ.S	.n
	SUBQ.W	#1,D0
.rc:	MOVE.B	D2,(A1)+
	DBF	D0,.rc
	BRA.S	.n
.end:	CMP.L	D3,D4
	MOVEM.L	(SP)+,D0-D4/A0-A2
	RTS
.bad:	MOVEQ	#1,D0			; Z clear
	MOVEM.L	(SP)+,D0-D4/A0-A2
	RTS
	ENDC

; StGameId: StGameCrc and StGameSize of the inserted HuCard, once an Insert.
StGameId:
	TST.B	StIdOk
	BNE	.x
	MOVEM.L	D0-D3/A0-A1,-(SP)
	MOVE.L	DirCart,A0
	LEA	$80(A0),A0
	MOVEQ	#0,D0
	MOVE.W	PagCart,D0
	MOVEQ	#13,D1
	LSL.L	D1,D0
	MOVE.L	D0,StGameSize
	BSR	StCrc
	MOVE.L	D0,StGameCrc
	CLR.L	StSysCrc
	IFEQ	NO_CD
	TST.B	CdOn			; a disc: the card is the System Card; the game is the track
	BEQ.S	.hu			; table (start, last sector, type of each track), CdSecs its size
	MOVE.L	D0,StSysCrc
	LEA	CdTrk,A0
	LEA	StTrkId,A1
	MOVE.W	CdTracks,D1
	CMP.W	#CD_MAXTRK,D1
	BLS.S	.tt
	MOVE.W	#CD_MAXTRK,D1
	BRA.S	.tt
.tl:	MOVE.L	TRK_START(A0),(A1)+
	MOVE.L	TRK_LAST(A0),(A1)+
	MOVE.B	TRK_TYPE(A0),(A1)+
	CLR.B	(A1)+
	LEA	TRK_SIZE(A0),A0
.tt:	DBF	D1,.tl
	MOVE.L	A1,D0
	LEA	StTrkId,A0
	SUB.L	A0,D0
	BSR	StCrc
	MOVE.L	D0,StGameCrc
	MOVE.L	CdSecs,StGameSize
.hu:
	ENDC
	ST	StIdOk
	MOVEM.L	(SP)+,D0-D3/A0-A1
.x:	RTS

; StCrc: A0 = data, D0.L = bytes -> D0 = CRC-32 (as zlib). D1, D2, A0 used.
StCrc:
	MOVEM.L	D3/A1,-(SP)
	MOVE.L	D0,D3
	TST.B	StCrcMade
	BNE.S	.go
	LEA	StCrcTab,A1		; the table, once
	MOVEQ	#0,D1
.n:	MOVE.L	D1,D0
	MOVEQ	#8-1,D2
.b:	LSR.L	#1,D0
	BCC.S	.z
	EOR.L	#$EDB88320,D0
.z:	DBF	D2,.b
	MOVE.L	D0,(A1)+
	ADDQ.W	#1,D1
	CMP.W	#256,D1
	BNE.S	.n
	ST	StCrcMade
.go:	LEA	StCrcTab,A1
	MOVEQ	#-1,D0
	BRA.S	.t
.l:	MOVE.B	(A0)+,D1
	EOR.B	D0,D1
	AND.W	#$00FF,D1
	LSR.L	#8,D0
	MOVE.L	(A1,D1.W*4),D2
	EOR.L	D2,D0
.t:	SUBQ.L	#1,D3
	BCC.S	.l
	NOT.L	D0
	MOVEM.L	(SP)+,D3/A1
	RTS

; -------------------------------------------------------------------
; StCheck: A0 = a file read whole, D0 = its length. D0 = ST_OK, or why it is
; refused (ST_DAMAGED, ST_NEWER, ST_OTHER). On ST_OK StPtrs holds each chunk's
; data and StLdFrame the frame. Reads only; the machine is not touched.
StCheck:
	MOVEM.L	D1-D7/A0-A6,-(SP)
	MOVE.L	A0,A5			; the file
	MOVE.L	D0,D7			; its length
	SF	StArcPk
	CMP.L	#ST_HEAD+16,D7
	BCS	.bad
	BTST	#0,D7
	BNE	.bad
	CMP.L	#'PCES',(A5)
	BNE	.bad
	MOVE.W	4(A5),D0
	BEQ	.bad
	CMP.W	#ST_VER,D0
	BHI	.newer
	LEA	-16(A5,D7.L),A4		; END
	CMP.L	#'END ',(A4)
	BNE	.bad
	CMP.L	#4,4(A4)
	BNE	.bad
	CMP.W	#1,8(A4)
	BNE	.bad
	MOVE.L	A5,A0
	MOVE.L	D7,D0
	SUBQ.L	#4,D0
	BSR	StCrc
	CMP.L	12(A4),D0
	BNE	.bad
	MOVE.L	8(A5),D6		; flags
	MOVE.L	D6,D0
	IFEQ	NO_SGX
	AND.L	#$FFFFFFC0,D0
	ELSE
	AND.L	#$FFFFFFE0,D0
	ENDC
	BNE	.newer
	BSR	StFlags			; a disc's state for a disc, the card's for the card
	EOR.L	D6,D0
	AND.W	#STF_CD|STF_ARC,D0
	BNE	.other
	BSR	StGameId
	MOVE.L	16(A5),D0
	CMP.L	StGameCrc,D0
	BNE	.other
	MOVE.L	20(A5),D0
	CMP.L	StGameSize,D0
	BNE	.other
	MOVE.L	24(A5),D0		; the System Card (0 for a HuCard)
	CMP.L	StSysCrc,D0
	BNE	.other
	BSR	StFlags			; the card's own SF2 / Populous / BRAM flags
	IFEQ	NO_SGX
	MOVE.L	D6,D1			; this game, but made on the console the menu isn't set to
	EOR.L	D0,D1			; (3.2.1 ran the SuperGrafx games as PC Engine ones)
	BTST	#5,D1			; STF_SGX
	BNE	.console
	ENDC
	CMP.L	D0,D6
	BNE	.bad
	MOVEQ	#0,D0
	MOVE.W	32(A5),D0		; the name
	CMP.W	#ST_NAMEMAX,D0
	BHI	.bad
	ADDQ.W	#1,D0
	AND.W	#$FFFE,D0
	LEA	ST_HEAD(A5,D0.L),A3	; the first chunk
	LEA	StPtrs,A0
	MOVEQ	#ST_NCHUNK-1,D0
.cl:	CLR.L	(A0)+
	DBF	D0,.cl
	MOVEQ	#0,D5			; chunks found, a bit each
.walk:	CMP.L	A4,A3
	BEQ	.walked
	BHI	.bad
	LEA	12(A3),A0		; the data
	CMP.L	A4,A0
	BHI	.bad
	MOVE.L	4(A3),D1		; its length
	MOVE.L	A4,D0
	SUB.L	A0,D0			; room up to END
	CMP.L	D0,D1
	BHI	.bad
	LEA	StChunks,A1
	MOVEQ	#0,D2
.find:	MOVE.L	(A1)+,D0
	BEQ.S	.unknown
	MOVE.L	(A1)+,D3		; its length
	CMP.L	(A3),D0
	BEQ.S	.known
	ADDQ.W	#1,D2
	BRA.S	.find
.unknown:
	TST.W	10(A3)			; bit 15: may be skipped
	BPL	.newer
	BRA.S	.next
.known:	MOVE.W	8(A3),D0		; version
	BEQ	.bad
	CMP.W	#1,D0
	BHI	.newer
	BTST	#0,11(A3)		; packed: the Arcade Card's RAM only
	BEQ.S	.plain
	IFEQ	NO_CD|NO_ARCADE
	CMP.W	#ST_IDXARCR,D2
	BNE	.bad
	SUB.L	A1,A1			; a dry run: exactly the card's size from all of it
	BSR	StUnpack
	BNE	.bad
	MOVE.L	D1,StArcPLen
	ST	StArcPk
	BRA.S	.sized
	ELSE
	BRA	.bad
	ENDC
.plain:	CMP.L	D3,D1
	BNE	.bad
.sized:	BSET	D2,D5
	BNE	.bad			; twice
	LEA	StPtrs,A1
	MOVE.L	A0,(A1,D2.W*4)
.next:	ADD.L	D1,A0
	MOVE.L	A0,D0
	ADDQ.L	#1,D0
	AND.W	#$FFFE,D0
	MOVE.L	D0,A3
	BRA	.walk
.walked:
	MOVE.L	#$1FF,D0		; CPU to PSG always, SF2 and POPR with their flags
	BTST	#2,D6
	BEQ.S	.r1
	BSET	#9,D0
.r1:	BTST	#3,D6
	BEQ.S	.r2
	BSET	#10,D0
.r2:	BTST	#0,D6			; CD: CDU, CDRM, SCRM, ADRM
	BEQ.S	.r3
	OR.L	#$7800,D0
.r3:	BTST	#1,D6			; Arcade Card: ARCP, ARCR
	BEQ.S	.r4
	OR.L	#$18000,D0
.r4:
	IFEQ	NO_SGX
	BTST	#5,D6			; SuperGrafx: VDC2, VRM2, WRM2, SGX
	BEQ.S	.r5
	OR.L	#$F<<ST_IDXSGX,D0
.r5:
	ENDC
	CMP.L	D0,D5
	BNE	.bad
	BSR	StRange
	BNE	.bad
	MOVE.L	12(A5),StLdFrame
	MOVEQ	#ST_OK,D0
.ret:	MOVEM.L	(SP)+,D1-D7/A0-A6
	RTS
.bad:	MOVEQ	#ST_DAMAGED,D0
	BRA.S	.ret
.newer:	MOVEQ	#ST_NEWER,D0
	BRA.S	.ret
.other:	MOVEQ	#ST_OTHER,D0
	IFEQ	NO_SGX
	BRA.S	.conx
.console:
	MOVEQ	#ST_CONSOLE,D0
.conx:
	ENDC
	BRA.S	.ret

; StRange: Z set when every value the machine uses as an index or a count is in range.
; (MPRs, VDC registers, VRAM and PSG registers are masked where they are used.)
StRange:
	LEA	StPtrs,A6
	MOVE.L	(A6),A0			; CPU
	CMP.L	#$80000,8(A0)		; BlkDebt: a block transfer is at most 65536 x 6 cycles
	BHI	.no
	CMP.W	#263,24(A0)		; ScanLine
	BCC	.no
	CMP.W	#512,26(A0)		; UnitStart (263 and over: line 0 next)
	BCC	.no
	CMP.W	#2048,28(A0)		; CliRest
	BCC	.no
	MOVE.L	4(A6),A0		; TIMR
	CMP.B	#$7F,(A0)
	BHI	.no
	CMP.B	#$7F,1(A0)
	BHI	.no
	CMP.W	#1024,4(A0)
	BCC	.no
	MOVE.L	8(A6),A0		; IOPG
	CMP.B	#5,2(A0)		; TapPort
	BHI	.no
	MOVE.L	20(A6),A0		; VDC
	CMP.B	#$1F,65(A0)		; index
	BHI	.no
	CMP.W	#263,68(A0)		; VblLine
	BCC	.no
	CMP.B	#4,78(A0)		; SatbWait
	BHI	.no
	MOVE.L	28(A6),A0		; VCE
	ADDQ.L	#2,A0			; PAL_Index: any value (every use masks it to 9 bits;
					; after colour 511 it holds $200)
	CMP.W	#$1FF,(A0)+		; PAL_Data
	BHI	.no
	ADDQ.L	#2,A0
	MOVE.W	#512-1,D0
.pal:	CMP.W	#$1FF,(A0)+
	BHI	.no
	DBF	D0,.pal
	MOVE.L	32(A6),A0		; PSG
	CMP.B	#7,(A0)			; select
	BHI	.no
	MOVEQ	#6-1,D0
	LEA	4+6(A0),A1		; each channel's last DDA sample
.dda:	CMP.B	#$1F,(A1)
	BHI	.no
	ADDQ.L	#8,A1
	DBF	D0,.dda
	LEA	4+64(A0),A1		; wave indexes
	MOVEQ	#8-1,D0
.wi:	CMP.B	#31,(A1)+
	BHI	.no
	DBF	D0,.wi
	MOVE.W	#192-1,D0		; wave samples, 5 bits
.ws:	CMP.B	#$1F,(A1)+
	BHI	.no
	DBF	D0,.ws
	MOVE.L	36(A6),D0		; SF2
	BEQ.S	.nsf
	MOVE.L	D0,A0
	CMP.W	#3,(A0)
	BHI	.no
.nsf:
	IFEQ	NO_SGX
	MOVE.L	ST_IDXSGX*4(A6),D0	; VDC2, as the VDC above
	BEQ.S	.nsgx
	MOVE.L	D0,A0
	CMP.B	#$1F,65(A0)
	BHI	.no
	CMP.W	#263,68(A0)
	BCC	.no
	CMP.B	#4,78(A0)
	BHI	.no
	MOVE.L	(ST_IDXSGX+3)*4(A6),A0	; SGX: the VPC's bits that exist, and a RAM bank
	LEA	VpcMask,A1
	MOVEQ	#8-1,D1
.vpc:	MOVE.B	(A1)+,D0
	NOT.B	D0
	AND.B	(A0)+,D0
	BNE	.no
	DBF	D1,.vpc
	CMP.B	#$F8,(A0)
	BCS	.no
	CMP.B	#$FB,(A0)
	BHI	.no
.nsgx:
	ENDC
	IFEQ	NO_CD
	MOVE.L	ST_IDXCDU*4(A6),D0	; CDU: the sector buffer inside its base, and what is
	BEQ	.ok			; used as an index or a count
	MOVE.L	D0,A0
	LEA	8(A0),A1		; the CdSt block
	MOVE.L	4(A0),D1		; offset
	MOVE.L	ScBufLeft-CdSt0(A1),D2
	MOVE.W	(A0),D0
	BNE.S	.b1
	TST.L	D2			; no buffer: nothing left in it
	BNE	.no
	BRA.S	.bok
.b1:	MOVE.L	CdMemSize,D3
	CMP.W	#1,D0
	BEQ.S	.bsz
	MOVE.L	#2048+16,D3
	CMP.W	#2,D0
	BEQ.S	.bsz
	MOVEQ	#16,D3
	CMP.W	#3,D0
	BNE	.no
.bsz:	CMP.L	D3,D1
	BHI	.no
	ADD.L	D2,D1
	BCS	.no
	CMP.L	D3,D1
	BHI	.no
.bok:	CMP.B	#16,ScCmdLen-CdSt0(A1)
	BHI	.no
	CMP.B	#PH_BUSY,ScPhase-CdSt0(A1)
	BHI	.no
	CMP.B	#AU_STOP,AuStat-CdSt0(A1)
	BHI	.no
	CMP.W	#588,AuSmp-CdSt0(A1)
	BCC	.no
	IFEQ	CdSndOff
	CMP.W	#4095,AdOut-CdSt0(A1)
	BHI	.no
	CMP.W	#48,AdMag-CdSt0(A1)
	BHI	.no
	ENDC
	ENDC
.ok:	MOVEQ	#0,D0
	RTS
.no:	MOVEQ	#1,D0
	RTS

; -------------------------------------------------------------------
; StApply: RestartGame, after Power ON's set-up (PCE_Init, PCE_SetCardtridge), the
; OS frozen: the checked state (StPtrs) over the machine, then the things built
; from its values. StRegs = the 68k registers to start from.
StApply:
	LEA	Regs,A3
	LEA	StPtrs,A6
	MOVE.L	(A6),A0			; CPU
	MOVE.B	5(A0),CpuSlow
	MOVE.L	8(A0),BlkDebt
	MOVE.B	12(A0),IRQ_Pending(A3)
	MOVE.L	14(A0),TabMap(A3)
	MOVE.L	18(A0),TabMap+4(A3)
	MOVE.W	22(A0),TnnCyclesCount(A3)
	MOVE.W	24(A0),ScanLine(A3)
	MOVE.W	26(A0),UnitStart
	MOVE.W	28(A0),CliRest
	MOVE.L	4(A6),A0		; TIMR
	MOVE.B	(A0)+,TimerReload
	MOVE.B	(A0)+,TimerCount
	MOVE.B	(A0)+,TimerOn
	ADDQ.L	#1,A0
	MOVE.W	(A0)+,TimerAcc
	MOVE.L	8(A6),A0		; IOPG
	MOVE.B	(A0)+,IoBuf
	MOVE.B	(A0)+,PadLatch
	MOVE.B	(A0)+,TapPort
	MOVE.B	(A0)+,SixTog
	MOVE.B	(A0)+,SixEdges
	MOVE.B	(A0)+,SixCnt
	MOVE.B	(A0)+,SixSum
	MOVE.B	(A0)+,SixAuto
	LEA	IOAM,A1
	MOVE.L	#8192,D1
	BSR	StPut
	MOVE.L	12(A6),A0		; WRAM
	LEA	IRAM,A1
	MOVE.L	#8192,D1
	BSR	StPut
	MOVE.L	16(A6),A0		; BRAM: always from the state
	LEA	SRAM,A1
	MOVE.L	#8192,D1
	BSR	StPut
	MOVE.L	20(A6),A0		; VDC
	LEA	VDP_Regs,A1
	MOVEQ	#64,D1
	BSR	StPut
	MOVE.B	(A0)+,Status(A3)
	MOVE.B	(A0)+,VDP_Index(A3)
	MOVE.W	(A0)+,VdcBuf
	MOVE.W	(A0)+,VblLine
	MOVE.W	(A0)+,RrLine
	MOVE.W	(A0)+,VdLate
	MOVE.W	(A0)+,VdMid
	MOVE.B	(A0)+,SatbPend
	MOVE.B	(A0)+,VdmaPend
	MOVE.B	(A0)+,SatbWait
	ADDQ.L	#1,A0
	LEA	SpriteCoor,A1
	MOVE.L	#512,D1
	BSR	StPut
	MOVE.L	24(A6),A0		; VRAM
	LEA	VRAM,A1
	MOVE.L	#65536,D1
	BSR	StPut
	MOVE.L	28(A6),A0		; VCE
	MOVE.W	(A0)+,PAL_Index(A3)
	MOVE.W	(A0)+,PAL_Data(A3)
	MOVE.B	(A0)+,VceCtl
	ADDQ.L	#1,A0
	LEA	VDP_Pal,A1
	MOVE.L	#1024,D1
	BSR	StPut
	MOVE.L	32(A6),A0		; PSG
	MOVE.B	(A0)+,PSGSel
	MOVE.B	(A0)+,PSGMaster
	MOVE.B	(A0)+,PSGLfo
	MOVE.B	(A0)+,PSGLfo+1
	LEA	PSGBuffer,A1
	MOVEQ	#64,D1
	BSR	StPut
	LEA	PSGWaveIdx,A1
	MOVEQ	#8,D1
	BSR	StPut
	LEA	PSGWave,A1
	MOVE.L	#192,D1
	BSR	StPut
	MOVEQ	#-1,D0			; every wave built again at the next vblank
	MOVE.L	D0,PSGWaveDirty
	MOVE.L	D0,PSGWaveDirty+4
	IFD	PSGPrevFreq
	LEA	PSGPrevFreq,A1		; PSGFAIR's note ages as at the start (PSGReset leaves them)
	MOVEQ	#6-1,D1
.pf:	MOVE.W	D0,(A1)+
	DBF	D1,.pf
	LEA	PSGPrevVol,A1
	MOVEQ	#6-1,D1
.pv:	CLR.B	(A1)+
	DBF	D1,.pv
	LEA	PSGNoteAge,A1
	MOVEQ	#6-1,D1
.pa:	CLR.B	(A1)+
	DBF	D1,.pa
	ENDC
	MOVE.L	36(A6),D0		; SF2: banks $40-$7F at the selected 512 KB, as Sf2Hit
	BEQ.S	.nsf
	MOVE.L	D0,A0
	MOVE.W	(A0),D0
	MOVE.W	D0,Sf2Sel
	BEQ.S	.nsf
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	MOVEQ	#19,D2
	LSL.L	D2,D1
	ADD.L	MapROMBase(A3),D1
	MOVE.L	D1,A0
	LEA	DirMappers+($40*8),A1
	MOVE.W	#64-1,D2
.sfm:	MOVE.L	A0,(A1)
	ADD.W	#$2000,A0
	ADDQ.W	#8,A1
	DBF	D2,.sfm
.nsf:	MOVE.L	40(A6),D0		; Populous's card RAM
	BEQ.S	.npop
	MOVE.L	D0,A0
	LEA	PopRAM,A1
	MOVE.L	#32*1024,D1
	BSR	StPut
.npop:
	IFEQ	NO_SGX
	TST.B	SgxOn			; (SgxInit has just made VDC2, the VPC and the banks as at power on)
	BEQ	.nsgx
	MOVE.L	ST_IDXSGX*4(A6),D0	; VDC2
	BEQ	.nsgx
	MOVE.L	D0,A0
	LEA	VDP_Regs2,A1
	MOVEQ	#64,D1
	BSR	StPut
	MOVE.B	(A0)+,Status2(A3)
	MOVE.B	(A0)+,VDP_Index2(A3)
	MOVE.W	(A0)+,VdcBuf2
	MOVE.W	(A0)+,VblLine2
	MOVE.W	(A0)+,RrLine2
	MOVE.W	(A0)+,VdLate2
	MOVE.W	(A0)+,VdMid2
	MOVE.B	(A0)+,SatbPend2
	MOVE.B	(A0)+,VdmaPend2
	MOVE.B	(A0)+,SatbWait2
	ADDQ.L	#1,A0
	LEA	SpriteCoor2,A1
	MOVE.L	#512,D1
	BSR	StPut
	MOVE.L	(ST_IDXSGX+1)*4(A6),A0	; VRM2 (TabRedef2 is all set: every tile and pattern drawn again)
	LEA	VRAM2,A1
	MOVE.L	#65536,D1
	BSR	StPut
	MOVE.L	(ST_IDXSGX+2)*4(A6),A0	; WRM2
	LEA	SgxRam,A1
	MOVE.L	#3*8192,D1
	BSR	StPut
	MOVE.L	(ST_IDXSGX+3)*4(A6),A0	; SGX
	MOVE.L	(A0)+,VpcReg
	MOVE.L	(A0)+,VpcReg+4
	MOVE.B	(A0)+,D1
	ADDQ.L	#1,A0
	CMP.B	SgxZpBk,D1
	BEQ.S	.zp
	JSR	SgxSwap			; that bank into IRAM (keeps D2-D7/A0-A6)
.zp:	LEA	SatShown,A1
	MOVE.L	#512,D1
	BSR	StPut
	LEA	SatShown2,A1
	MOVE.L	#512,D1
	BSR	StPut
.nsgx:
	ENDC
	IFEQ	NO_CD
	MOVE.L	ST_IDXCDU*4(A6),D0	; CDU over CdPowerOn's clean unit
	BEQ	.ncd
	MOVE.L	D0,A0
	MOVE.W	(A0)+,D2		; ScBufPtr: base + offset (StRange checked both)
	ADDQ.L	#2,A0
	MOVE.L	(A0)+,D4
	MOVEQ	#0,D3
	CMP.W	#1,D2
	BNE.S	.b2
	MOVE.L	CdMem,D3
.b2:	CMP.W	#2,D2
	BNE.S	.b3
	MOVE.L	#CdZeros,D3
.b3:	CMP.W	#3,D2
	BNE.S	.b4
	MOVE.L	#ScResp,D3
.b4:	TST.L	D3
	BEQ.S	.b5
	ADD.L	D4,D3
.b5:	LEA	CdSt0,A1
	MOVE.L	#CdSt1-CdSt0,D1
	BSR	StPut
	MOVE.L	D3,ScBufPtr
	IFEQ	CdSndOff
	MOVE.L	#-1,AuTFirst		; the audio track looked up again, as CdPowerOn
	CLR.L	AuTLast
	CLR.L	AuTRam
	CLR.W	AuCapN			; the capture buffers start empty
	CLR.W	AdCapN
	ENDC
	MOVE.L	(ST_IDXCDU+1)*4(A6),A0	; CDRM
	LEA	CdRam,A1
	MOVE.L	#64*1024,D1
	BSR	StPut
	MOVE.L	(ST_IDXCDU+2)*4(A6),A0	; SCRM
	LEA	CdSRam,A1
	MOVE.L	#192*1024,D1
	BSR	StPut
	MOVE.L	(ST_IDXCDU+3)*4(A6),A0	; ADRM
	LEA	AdRam,A1
	MOVE.L	#64*1024,D1
	BSR	StPut
	JSR	CdBramMap		; bank $F7 by CdBramLk
	IFEQ	NO_ARCADE
	MOVE.L	(ST_IDXCDU+4)*4(A6),D0	; ARCP
	BEQ.S	.ncd
	MOVE.L	D0,A0
	LEA	ArcVal,A1
	MOVEQ	#4+4*16+2,D1
	BSR	StPut
	MOVE.L	ST_IDXARCR*4(A6),A0	; ARCR into the card's RAM (packed or not)
	MOVE.L	ArcRam,A1
	MOVE.L	#ARC_SIZE,D1
	TST.B	StArcPk
	BEQ.S	.arp
	MOVE.L	StArcPLen,D1
	MOVE.L	#ARC_SIZE,D3
	BSR	StUnpack
	BRA.S	.ncd
.arp:	BSR	StPut
	ENDC
.ncd:
	ENDC
	MOVEQ	#8-1,D1			; the eight MPRs, as IO_SetCardtridge
.mpr:	MOVEQ	#0,D7
	MOVE.B	TabMap(A3,D1.W),D7
	JSR	SetMapper
	DBF	D1,.mpr
	LEA	TabRedef,A0		; every tile drawn again
	MOVE.W	#2048/4-1,D0
.td:	MOVE.L	#-1,(A0)+
	DBF	D0,.td
; P back into D3 and the flag bytes, as PLP does (decimal mode switched by DecPop)
	MOVE.L	(A6),A0
	MOVEQ	#0,D3
	MOVE.B	3(A0),D3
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
	MOVE.L	A6,-(SP)
	JSR	DecPop			; D0, D1, A4
	MOVE.L	(SP)+,A6
	LEA	Flags_Pop,A1
	MOVE.B	(A1,D3.W),D3
	AND.L	#$0D,D3
; the registers (CPU.asm's header, PCE.asm:InitReg)
	MOVE.L	(A6),A0
	LEA	StRegs,A1
	CLR.L	(A1)+			; D0
	CLR.L	(A1)+			; D1 (its upper word 0, as CalPag needs)
	MOVE.L	#$0100,(A1)+		; D2
	MOVE.L	D3,(A1)+		; D3: N, Z, C
	MOVEQ	#0,D0
	MOVE.B	1(A0),D0
	MOVE.L	D0,(A1)+		; D4: X
	MOVE.B	2(A0),D0
	MOVE.L	D0,(A1)+		; D5: Y
	MOVE.B	4(A0),D0
	OR.W	#$0100,D0
	MOVE.L	D0,(A1)+		; D6: $01SS
	MOVEQ	#0,D0
	MOVE.B	(A0),D0
	MOVE.L	D0,(A1)+		; D7: A
	CLR.L	(A1)+			; A0
	CLR.L	(A1)+			; A1
	MOVEQ	#0,D1
	MOVE.W	6(A0),D1		; the PC
	MOVE.L	D1,D2
	LSR.W	#8,D2
	LSR.B	#5,D2			; its page
	LEA	Restas(A3,D2.W*8),A2
	MOVE.L	A2,(A1)+		; A2
	MOVE.L	A3,(A1)+		; A3: Regs
	CLR.L	(A1)+			; A4
	ADD.L	PagRead(A3,D2.W*4),D1
	MOVE.L	D1,(A1)+		; A5: the PC in Amiga memory, as CalPag
	MOVEQ	#0,D0
	MOVE.B	4(A0),D0
	LEA	IRAM+$0101,A2
	ADD.L	D0,A2
	MOVE.L	A2,(A1)+		; A6: IRAM + $100 + SP + 1, as CalStak
	MOVE.L	StLdFrame,StFrame
	IFNE	AutoExit
	IFEQ	StFuzz
	MOVE.L	StLdFrame,AutoFrames	; (test builds) the frame count and pad schedule go on from the state
	IFNE	AutoPress
	IFEQ	AutoPressHost
	MOVE.L	AutoFrames,-(SP)	; the bits the last frame latched at its line 0 (PCE_FrameTop)
	SUBQ.L	#1,AutoFrames
	JSR	AutoPressBits
	MOVE.L	(SP)+,AutoFrames
	MOVE.B	D1,AutoPressCur
	MOVE.B	D1,JoyX(A3)
	ENDC
	ENDC
	ENDC
	ENDC
	ST	StBupOld		; the next .bup write keeps the old file as .bup.old
	CLR.L	StPend
	RTS

; -------------------------------------------------------------------
; Files. StDosGet: A6 = dos.library (the menu's, or our own in test builds).
StDosGet:
	MOVE.L	_DosBase,D0
	BNE.S	.x
	MOVE.L	StDos,D0
	BNE.S	.x
	MOVEM.L	D1/A0-A1,-(SP)
	MOVE.L	$4.W,A6
	LEA	StDosName,A1
	MOVEQ	#36,D0
	JSR	-$228(A6)		; OpenLibrary (stays open)
	MOVE.L	D0,StDos
	MOVEM.L	(SP)+,D1/A0-A1
.x:	MOVE.L	D0,A6
	RTS

; StReadFile: D1 = name. D0 = ST_OK (StBuf, StBufLen: the file, AllocMem'd),
; ST_NOFILE, ST_DAMAGED (too short, too long or a short read) or ST_NOMEM.
StReadFile:
	MOVEM.L	D1-D4/A0-A1/A6,-(SP)
	BSR	StDosGet
	MOVE.L	#1005,D2
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ	.nofile
	MOVE.L	D4,D1
	MOVE.L	#StFib,D2
	JSR	-390(A6)		; ExamineFH
	TST.L	D0
	BEQ	.bad
	MOVE.L	StFib+$7C,D3		; fib_Size
	CMP.L	#ST_HEAD+16,D3
	BCS	.bad
	CMP.L	#ST_FILEMAX,D3
	BHI	.bad
	MOVE.L	A6,-(SP)
	MOVE.L	D3,D0
	MOVEQ	#1,D1			; MEMF_PUBLIC
	MOVE.L	$4.W,A6
	JSR	-$C6(A6)		; AllocMem
	MOVE.L	(SP)+,A6
	TST.L	D0
	BEQ.S	.nomem
	MOVE.L	D0,StBuf
	MOVE.L	D3,StBufLen
	MOVE.L	D4,D1
	MOVE.L	D0,D2
	JSR	-42(A6)			; Read
	CMP.L	D0,D3
	BNE.S	.short
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	MOVEQ	#ST_OK,D0
	BRA.S	.ret
.short:	BSR	StFreeBuf
.bad:	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	MOVEQ	#ST_DAMAGED,D0
	BRA.S	.ret
.nomem:	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	MOVEQ	#ST_NOMEM,D0
	BRA.S	.ret
.nofile:
	MOVEQ	#ST_NOFILE,D0
.ret:	MOVEM.L	(SP)+,D1-D4/A0-A1/A6
	RTS

StFreeBuf:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	StBuf,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVE.L	StBufLen,D0
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; FreeMem
	CLR.L	StBuf
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS

; StWriteFile: D1 = name, A0 = data, D0 = length. Z set: written.
StWriteFile:
	MOVEM.L	D1-D5/A0-A1/A6,-(SP)
	MOVE.L	D0,D5
	MOVE.L	A0,-(SP)
	BSR	StDosGet
	MOVE.L	#1006,D2
	JSR	-30(A6)			; Open
	MOVE.L	(SP)+,A0
	MOVE.L	D0,D4
	BEQ.S	.no
	MOVE.L	D4,D1
	MOVE.L	A0,D2
	MOVE.L	D5,D3
	IFNE	InsTest
	TST.B	InsTFull
	BEQ.S	.tw
	LSR.L	#1,D3			; (test builds) the disk fills up half way
.tw:
	ENDC
	JSR	-48(A6)			; Write
	MOVE.L	D0,D3
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	CMP.L	D3,D5
	BNE.S	.no
	MOVEQ	#0,D0
	BRA.S	.ret
.no:	MOVEQ	#1,D0
.ret:	MOVEM.L	(SP)+,D1-D5/A0-A1/A6
	RTS

; StMkName: the inserted game's name as BramMkName makes it (stem, at most 26
; characters): StStem, StName = PROGDIR:States/<stem>.st<slot>, StTmp = <stem>.tmp.
; Z set: no name (no file name, as in an embedded build). Keeps D1-D7/A0-A6 (BramMkName's
; hash of a long name uses D2: StSlotMask's slot bits are in D2).
StMkName:
	MOVEM.L	D1-D2/A0-A2,-(SP)
	CLR.W	StStemLen
	JSR	BramMkName		; "PROGDIR:Saves/<stem>.bup"
	LEA	BramName,A0
	MOVE.L	A0,A1
.len:	TST.B	(A1)+
	BNE.S	.len
	MOVE.L	A1,D0
	SUB.L	A0,D0
	SUB.L	#1+14+4,D0		; the stem's length
	BLE.S	.none
	CMP.L	#ST_NAMEMAX,D0
	BHI.S	.none
	MOVE.W	D0,StStemLen
	LEA	StDir,A0
	LEA	StName,A1
.dir:	MOVE.B	(A0)+,(A1)+
	BNE.S	.dir
	MOVE.B	#"/",-1(A1)
	LEA	BramName+14,A0
	LEA	StStem,A2
	SUBQ.W	#1,D0
.st:	MOVE.B	(A0),(A2)+
	MOVE.B	(A0)+,(A1)+
	DBF	D0,.st
	MOVE.B	#".",(A1)+
	MOVE.B	#"s",(A1)+
	MOVE.B	#"t",(A1)+
	MOVE.W	StSlot,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A1)+
	CLR.B	(A1)
	LEA	StName,A0		; StTmp: the same with ".tmp"
	LEA	StTmp,A1
.tm:	MOVE.B	(A0)+,(A1)+
	BNE.S	.tm
	MOVE.L	#".tmp",-5(A1)
	MOVEQ	#1,D0			; Z clear: a name
	BRA.S	.ret
.none:	CLR.W	StStemLen
	MOVEQ	#0,D0
.ret:	MOVEM.L	(SP)+,D1-D2/A0-A2
	RTS

; -------------------------------------------------------------------
; The States menu (Menu.asm:PunterosMenu): Save state 1-4, Load state 1-4.
StSave1:	MOVEQ	#1,D0
	BRA.S	StSave
StSave2:	MOVEQ	#2,D0
	BRA.S	StSave
StSave3:	MOVEQ	#3,D0
	BRA.S	StSave
StSave4:	MOVEQ	#4,D0
StSave:
	MOVE.W	D0,StSlot
	BSR	StCanUse		; a HuCard in (else a requester)
	BNE	.ret
	TST.L	StPend			; a loaded state not played yet: that state goes in the slot
	BNE	.pend
	LEA	tStErPlay,A0
	TST.B	StPaused		; a game paused at a frame's end (Debug holds its registers)
	BEQ	StMsg
	BSR	StMkName
	BEQ	.ret
	BSR	StBufNeed		; the HuCard's, the disc's or the Arcade Card's size
	MOVE.L	D0,StWSize
	MOVEQ	#1,D1			; MEMF_PUBLIC
	MOVE.L	$4.W,A6
	JSR	-$C6(A6)		; AllocMem
	MOVE.L	D0,StWBuf
	BEQ	.nomem
	MOVE.L	D0,A1
	LEA	Debug,A0
	BSR	StBuild
	MOVE.L	D0,StWLen
	MOVE.L	StWBuf,A0
	BSR	StPutSlot
	MOVE.L	D0,-(SP)
	BSR	StWFree
	MOVE.L	(SP)+,D0
.done:	ST	StMenuDirty		; the Load items again (also after a failed write: an old file may be gone)
	IFNE	StDiag
	LEA	StDgSave,A0
	BSR	StDgStr
	BSR	StDgHex
	LEA	StName,A0
	BSR	StDgStr
	BSR	StDgEnd
	ENDC
	TST.L	D0
	BNE.S	.err
	LEA	tStRowSaved,A0
	TST.B	StDirect
	BEQ	StRowSlot
	LEA	tStRowDirect,A0		; the DOS error of the refused rename, as three digits
	MOVE.L	StRenErr,D0
	MOVEQ	#2,D1
.dg:	DIVUL.L	#10,D2:D0
	ADD.B	#"0",D2
	MOVE.B	D2,19(A0,D1.W)
	DBF	D1,.dg
	BRA	StRowSlot
.pend:	BSR	StMkName
	BEQ.S	.ret
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StPutSlot
	BRA.S	.done
.err:	LEA	tStErWrite,A0
	BRA	StMsg
.nomem:	LEA	tStErMem,A0
	BRA	StMsg
.ret:	RTS

; StPutSlot: A0 = a state, D0 = its length: written as StTmp (<name>.tmp), then put
; in the slot's place (StName, its old state deleted). D0 = 0: written.
StPutSlot:
	MOVEM.L	D1/A0-A3/A6,-(SP)
	MOVE.L	D0,-(SP)
	BSR	StDosGet
	MOVE.L	#StDir,D1
	JSR	-$78(A6)		; CreateDir (fails if it is there: fine)
	MOVE.L	D0,D1
	BEQ.S	.dirok
	JSR	-$5A(A6)		; UnLock
.dirok:	MOVE.L	(SP)+,D0
	MOVE.L	1*4(SP),A0
	LEA	StTmp,A2
	LEA	StName,A3
	BSR.S	StPutFile
	MOVEM.L	(SP)+,D1/A0-A3/A6
	RTS

; StPutFile (StPutSlot, Menu.asm:BramSave): A0 = the data, D0 = its length: written as A2 (a .tmp
; name), then put in A3's place, whose old file stays until the new one is whole. D0 = 0: written.
StPutFile:
	MOVEM.L	D1-D3/A0-A1/A6,-(SP)
	MOVEM.L	D0/A0,-(SP)		; (kept for the direct write)
	SF	StDirect
	CLR.L	StRenErr
	MOVE.L	A2,D1
	BSR	StWriteFile
	BNE.S	.part
	BSR	StDosGet
	MOVE.L	A3,D1
	JSR	-72(A6)			; DeleteFile (the old file)
	MOVEQ	#StRenTries-1,D3
.ren:	MOVE.L	A2,D1
	MOVE.L	A3,D2
	JSR	-78(A6)			; Rename
	TST.L	D0
	BNE.S	.ok
	JSR	-132(A6)		; IoErr: kept for the row text
	MOVE.L	D0,StRenErr
	MOVEQ	#10,D1
	JSR	-198(A6)		; Delay 0.2 s: a network file system may still hold the deleted name
	DBF	D3,.ren
	MOVEM.L	(SP),D0/A0		; still refused: the state written under the slot's name itself
	MOVE.L	A3,D1
	BSR	StWriteFile
	BNE.S	.err			; (the .tmp stays: it is the only whole copy now)
	BSR	StDosGet
	MOVE.L	A2,D1
	JSR	-72(A6)			; DeleteFile (the .tmp)
	ST	StDirect
.ok:	MOVEQ	#0,D0
	BRA.S	.x
.part:	BSR	StDosGet
	MOVE.L	A2,D1
	JSR	-72(A6)			; DeleteFile (a .tmp cut short: it holds the last of a full disk)
.err:	MOVEQ	#1,D0
.x:	ADDQ.L	#8,SP
	MOVEM.L	(SP)+,D1-D3/A0-A1/A6
	RTS

StWFree:
	MOVE.L	StWBuf,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVE.L	StWSize,D0
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; FreeMem
	CLR.L	StWBuf
.x:	RTS

StLoad1:	MOVEQ	#1,D0
	BRA.S	StLoadN
StLoad2:	MOVEQ	#2,D0
	BRA.S	StLoadN
StLoad3:	MOVEQ	#3,D0
	BRA.S	StLoadN
StLoad4:	MOVEQ	#4,D0
StLoadN:
	MOVE.W	D0,StSlot
	BSR	StCanUse		; a HuCard in (else a requester)
	BNE	.ret
	BSR	StMkName
	BEQ	.ret
	CLR.L	StOldBuf		; a state loaded before and not played: aside until this
	TST.L	StPend			; one is in (it stays if this one is refused)
	BEQ.S	.rd
	MOVE.L	StBuf,StOldBuf
	MOVE.L	StBufLen,StOldLen
	CLR.L	StBuf
	CLR.L	StPend
.rd:	MOVE.L	#StName,D1
	BSR	StReadFile
	CMP.W	#ST_NOFILE,D0
	BEQ	.nofile
	CMP.W	#ST_NOMEM,D0
	BEQ	.nomem
	TST.W	D0
	BNE.S	.refused
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StCheck
	TST.W	D0
	BNE.S	.refused
	BSR	StOldFree		; the new one replaces it
	MOVE.L	StBuf,StPend		; Continue starts it: Power ON + the state (StResume)
	BSR	StContOn
	LEA	tStRowLoaded,A0
	BRA	StRowSlot
.refused:
	BSR	StFreeBuf
	BSR	StOldBack
	LEA	tStErBad,A1
	CMP.W	#ST_NEWER,D0
	BNE.S	.r1
	LEA	tStErNewer,A1
.r1:	LEA	tStRowNot,A0
	CMP.W	#ST_OTHER,D0
	BNE.S	.r2
	LEA	tStErOther,A1
	LEA	tStRowOther,A0
	IFEQ	NO_SGX
.r2:	CMP.W	#ST_CONSOLE,D0
	BNE.S	.r3
	LEA	tStErCons,A1
	LEA	tStRowCons,A0
.r3:	MOVE.L	A1,-(SP)
	ELSE
.r2:	MOVE.L	A1,-(SP)
	ENDC
	BSR	StRowSlot
	MOVE.L	(SP)+,A0
	BRA	StMsg
.nofile:
	ST	StMenuDirty		; the file went (deleted outside): the Load items again
	BSR	StOldBack
	MOVE.W	StSlot,D0
	ADD.B	#"0",D0
	MOVE.B	D0,tStErNone+23
	LEA	tStErNone,A0
	BRA	StMsg
.nomem:	BSR	StOldBack
	LEA	tStErMem,A0
	BRA	StMsg
.ret:	RTS

; StOldFree / StOldBack (StLoadN): the state that waited before this load: freed (the
; new one is in), or back as the waiting one (the new one refused; StPtrs made again).
StOldFree:
	MOVE.L	StOldBuf,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVE.L	StOldLen,D0
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; FreeMem
	CLR.L	StOldBuf
.x:	RTS
StOldBack:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	StOldBuf,D0
	BEQ.S	.x
	MOVE.L	D0,StBuf
	MOVE.L	StOldLen,StBufLen
	CLR.L	StOldBuf
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StCheck			; it passed before: its chunk pointers again
	TST.W	D0
	BNE.S	.bad
	MOVE.L	StBuf,StPend
	BRA.S	.x
.bad:	BSR	StFreeBuf
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; StResume, Menu.asm:Continue while a loaded state waits: Power ON with it (RestartGame
; applies it), then its buffer freed (kept if the game didn't start).
StResume:
	JSR	PowerONGo
	TST.L	StPend
	BNE.S	.x
	BSR	StFreeBuf
.x:	RTS

; StDrop: a loaded state that waits is forgotten (Power ON, Insert, Eject). All
; registers kept.
StDrop:
	TST.L	StPend
	BEQ.S	.x
	CLR.L	StPend
	BSR	StFreeBuf
.x:	RTS

; StContOn: while a loaded state waits, the Continue gadget is on (it starts it).
; All registers kept.
StContOn:
	TST.L	StPend
	BEQ.S	.x
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.r
	MOVE.L	D0,A1
	LEA	MainMenuGadgets+(GD_Continue*4),A0
	MOVEQ	#0,D0
	JSR	GadsOnOff
.r:	MOVEM.L	(SP)+,D0-D7/A0-A6
.x:	RTS

StNop:	RTS

; StCanUse: Z set when a game is in (a HuCard or a disc); otherwise the requester
; that says why and Z clear.
StCanUse:
	LEA	tStErNoCart,A0
	TST.L	BucCart
	BEQ.S	.no
	MOVEQ	#0,D0
	RTS
.no:	BSR	StMsg
	MOVEQ	#1,D0
	RTS

; StRowSlot: A0 = a 25-character text for the Backup RAM row, its slot digit
; (at 6, if it has one) set to StSlot.
StRowSlot:
	CMP.B	#"1",6(A0)
	BCS.S	.set
	CMP.B	#"4",6(A0)
	BHI.S	.set
	MOVE.W	StSlot,D0
	ADD.B	#"0",D0
	MOVE.B	D0,6(A0)
.set:	MOVE.L	A0,MainMenuText11+$C
	JMP	PrintCartTexts

; StMsg: A0 = a 30-character message: the error requester.
StMsg:
	IFNE	StMenu
	BRA	StMLogMsg		; (test builds) into the log instead
	ELSE
	JMP	ImpError
	ENDC

; StForget: a new cartridge (Insert, Eject): nothing paused, its identity and the
; .bup.old note forgotten.
StForget:
	BSR	StDrop
	ST	StMenuDirty		; the Load items: this game's slots
	SF	StPaused
	SF	StIdOk
	SF	StBupOld
	RTS

; StMenuSync, from Menu.asm:ControlLoop: 4(SP) = the window it waits on. After an
; Insert, an Eject or a save (StMenuDirty) the main window's Load items are made the
; slots that have a state file and those slots' Save items say "(used)"; the strip is
; made again only when that changes. All registers kept.
StMenuSync:
	MOVEM.L	D0-D4/A0-A3/A6,-(SP)
	MOVE.L	10*4+4(SP),A3
	IFNE	StDiag
	TST.B	StMenuDirty
	BEQ.S	.dg
	CMP.L	MainMenuWnd,A3
	BEQ.S	.dg
	LEA	StDgOther,A0		; dirty, but another window
	BSR	StDgStr
	MOVE.L	A3,D0
	BSR	StDgHex
	MOVE.L	MainMenuWnd,D0
	BSR	StDgHex
	BSR	StDgEnd
.dg:
	ENDC
	CMP.L	MainMenuWnd,A3
	BNE.S	.x
	TST.B	StMenuDirty
	BEQ.S	.x
	SF	StMenuDirty
	BSR	StSlotMask
	IFNE	StDiag
	LEA	StDgSync,A0		; "sync mask, old mask, the last name looked at"
	BSR	StDgStr
	MOVE.L	D2,D0
	BSR	StDgHex
	MOVEQ	#0,D0
	MOVE.B	StMenuMask,D0
	BSR	StDgHex
	MOVE.L	BucCart,D0
	BSR	StDgHex
	LEA	StName,A0
	BSR	StDgStr
	BSR	StDgEnd
	ENDC
	CMP.B	StMenuMask,D2
	BEQ.S	.x
	BSR	StMenuMake
.x:	MOVEM.L	(SP)+,D0-D4/A0-A3/A6
	RTS

; StSlotMask: D2 = the slots with a state file for the inserted game (bit 0 = slot 1).
; StSlot kept.
StSlotMask:
	MOVE.W	StSlot,-(SP)
	MOVEQ	#0,D2
	TST.L	BucCart
	BEQ.S	.x
	MOVEQ	#1,D3
.lp:	MOVE.W	D3,StSlot
	BSR	StMkName
	BEQ.S	.x
	MOVE.L	D2,-(SP)
	BSR	StDosGet
	MOVE.L	#StName,D1
	MOVEQ	#-2,D2			; ACCESS_READ
	JSR	-84(A6)			; Lock
	MOVE.L	(SP)+,D2
	TST.L	D0
	BEQ.S	.nx
	MOVE.L	D0,D1
	JSR	-90(A6)			; UnLock
	MOVE.W	D3,D0
	SUBQ.W	#1,D0
	BSET	D0,D2
.nx:	ADDQ.W	#1,D3
	CMP.W	#5,D3
	BNE.S	.lp
.x:	MOVE.W	(SP)+,StSlot
	RTS

; StMenuMake: D2 = the slots with a file, A3 = the window. The live ticks and ghosting
; back into the NewMenu table (StMenuKeep), the Save items' labels ("(used)" or not),
; the bar and Load items NM_IGNORE when not shown, a new strip made and laid out, then put in the old one's place and the
; table of routines (StMenuTab) to match. If the new strip can't be made the old one
; stays.
StMenuMake:
	BSR	StMenuKeep
	LEA	StNmS1+2,A0		; nm_Label
	LEA	StSaveNm,A1
	MOVEQ	#0,D1
.sv:	MOVE.L	(A1),D0
	BTST	D1,D2
	BEQ.S	.svp
	MOVE.L	16(A1),D0		; StSaveNmU
.svp:	MOVE.L	D0,(A0)
	LEA	20(A0),A0
	ADDQ.L	#4,A1
	ADDQ.W	#1,D1
	CMP.W	#4,D1
	BNE.S	.sv
	LEA	StNmL1,A0
	LEA	StMenuNew,A1
	LEA	StLoadTab,A2
	MOVEQ	#0,D1
.lp:	MOVE.B	#2,(A0)			; NM_ITEM
	BTST	D1,D2
	BNE.S	.on
	MOVE.B	#$42,(A0)		; NM_ITEM | NM_IGNORE
	BRA.S	.nx
.on:	MOVE.L	(A2),(A1)+
.nx:	LEA	20(A0),A0
	ADDQ.L	#4,A2
	ADDQ.W	#1,D1
	CMP.W	#4,D1
	BNE.S	.lp
.fill:	CMP.L	#StMenuNew+16,A1
	BCC.S	.bar
	MOVE.L	#StNop,(A1)+
	BRA.S	.fill
.bar:	MOVE.B	#2,StNmBar
	TST.B	D2
	BNE.S	.mk
	MOVE.B	#$42,StNmBar
.mk:	MOVE.L	_GadToolsBase,A6
	LEA	MainMenuNewMenu0,A0
	LEA	MTags0,A1
	JSR	CreateMenusA(A6)
	MOVE.L	D0,D3
	IFNE	StDiag
	LEA	StDgCre,A0
	BSR	StDgStr
	BSR	StDgHex
	MOVE.L	A6,-(SP)
	MOVEQ	#0,D1
	MOVE.L	4.W,A6
	JSR	-$D8(A6)		; AvailMem (any)
	MOVE.L	(SP)+,A6
	BSR	StDgHex
	MOVE.L	VisualInfo,D0
	BSR	StDgHex
	BSR	StDgEnd
	MOVE.L	D3,D0
	ENDC
	BEQ	.x
	MOVE.L	D3,A0
	MOVE.L	VisualInfo,A1
	LEA	MTags1,A2
	JSR	LayoutMenusA(A6)
	IFNE	StDiag
	LEA	StDgLay,A0
	BSR	StDgStr
	BSR	StDgHex
	BSR	StDgEnd
	TST.L	D0
	ENDC
	TST.L	D0
	BEQ.S	.free
	IFNE	AhiOpt
	MOVE.L	D3,A0
	JSR	MenuIndent		; "AHI mode..." in line with the ticked items
	ENDC
	MOVE.L	_IntuitionBase,A6
	MOVE.L	A3,A0
	JSR	ClearMenuStrip(A6)
	MOVE.L	A3,A0
	MOVE.L	D3,A1
	JSR	SetMenuStrip(A6)
	MOVE.L	MainMenuMenus,A0
	MOVE.L	D3,MainMenuMenus
	MOVE.L	_GadToolsBase,A6
	JSR	FreeMenus(A6)
	LEA	StMenuNew,A0
	LEA	StMenuTab+5*4,A1
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.B	D2,StMenuMask
	IFNE	StDiag
	LEA	StDgSet,A0
	BSR	StDgStr
	MOVE.L	D3,D0
	BSR	StDgHex
	BSR	StDgEnd
	ENDC
.x:	RTS
.free:	MOVE.L	D3,A0
	JSR	FreeMenus(A6)
	RTS

; StMenuKeep: the live strip's ticks (CHECKED) and ghosting (ITEMENABLED) back into
; the NewMenu table it was made from, walked side by side (titles, items, sub-items;
; NM_IGNORE entries are not in the strip), so a new strip shows them as they are.
StMenuKeep:
	MOVEM.L	D0-D1/A0-A3/A6,-(SP)
	MOVE.L	MainMenuMenus,D0
	BEQ	.x
	LEA	MainMenuNewMenu0,A0
	SUB.L	A1,A1			; the menu
	SUB.L	A2,A2			; the item
	SUB.L	A3,A3			; the sub-item
.lp:	MOVE.B	(A0),D0
	BEQ	.x			; NM_END
	BTST	#6,D0			; NM_IGNORE
	BNE.S	.nx
	AND.B	#$0F,D0
	CMP.B	#1,D0			; NM_TITLE
	BNE.S	.it
	MOVE.L	A1,D1
	BNE.S	.m2
	MOVE.L	MainMenuMenus,A1
	BRA.S	.m3
.m2:	MOVE.L	(A1),A1			; NextMenu
.m3:	SUB.L	A2,A2
	MOVE.L	A1,D1
	BEQ.S	.x
	BRA.S	.nx
.it:	CMP.B	#2,D0			; NM_ITEM
	BNE.S	.sub
	MOVE.L	A2,D1
	BNE.S	.i2
	MOVE.L	18(A1),A2		; FirstItem
	BRA.S	.i3
.i2:	MOVE.L	(A2),A2			; NextItem
.i3:	SUB.L	A3,A3
	MOVE.L	A2,D1
	BRA.S	.sync
.sub:	CMP.B	#3,D0			; NM_SUB
	BNE.S	.nx
	MOVE.L	A3,D1
	BNE.S	.s2
	MOVE.L	28(A2),A3		; SubItem
	BRA.S	.s3
.s2:	MOVE.L	(A3),A3
.s3:	MOVE.L	A3,D1
.sync:	BEQ.S	.x			; the strip and the table part: stop there
	CMP.L	#$FFFFFFFF,2(A0)	; a bar: nothing to keep
	BEQ.S	.nx
	MOVE.L	D1,A6
	MOVE.W	12(A6),D1		; mi_Flags
	MOVE.W	10(A0),D0		; nm_Flags
	AND.W	#$FEEF,D0		; CHECKED and NM_ITEMDISABLED as the item has them
	BTST	#8,D1			; CHECKED
	BEQ.S	.nc
	OR.W	#$0100,D0
.nc:	BTST	#4,D1			; ITEMENABLED
	BNE.S	.en
	OR.W	#$0010,D0		; NM_ITEMDISABLED
.en:	MOVE.W	D0,10(A0)
.nx:	LEA	20(A0),A0
	BRA	.lp
.x:	MOVEM.L	(SP)+,D0-D1/A0-A3/A6
	RTS

; StBupKeep, from Menu.asm:BramSave before it writes the .bup: after a state load
; the .bup as it is now goes to <name>.bup.old first (an older one replaced), so a
; game saved after the state was made is not lost. Z set: go on; Z clear: the copy
; failed, the .bup is not written.
StBupKeep:
	TST.B	StBupOld
	BEQ	.go
	MOVEM.L	D1-D5/A0-A1/A6,-(SP)
	MOVE.L	_DosBase,A6
	MOVE.L	#BramName,D1
	MOVE.L	#1005,D2
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.none			; no .bup yet: nothing to keep
	MOVE.L	D4,D1
	MOVE.L	#StBupBuf,D2
	MOVE.L	#8*1024,D3
	JSR	-42(A6)			; Read
	MOVE.L	D0,D5
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	TST.L	D5
	BMI.S	.fail
	BSR	StOldName
	MOVE.L	#StOldNm,D1
	LEA	StBupBuf,A0
	MOVE.L	D5,D0
	BSR	StWriteFile
	BNE.S	.fail
.none:	SF	StBupOld
	MOVEM.L	(SP)+,D1-D5/A0-A1/A6
.go:	MOVEQ	#0,D0
	RTS
.fail:	MOVEM.L	(SP)+,D1-D5/A0-A1/A6
	MOVEQ	#1,D0
	RTS

; StOldName: StOldNm = BramName + ".old"; a stem over 22 characters keeps its first
; 17 and a 4-digit hash of the whole stem (FFS: 30 characters with ".bup.old").
StOldName:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	LEA	BramName,A0
	LEA	StOldNm,A1
	MOVE.L	A0,A2
.len:	TST.B	(A2)+
	BNE.S	.len
	MOVE.L	A2,D1
	SUB.L	A0,D1
	SUB.L	#1+14+4,D1		; the stem's length
	CMP.L	#22,D1
	BHI.S	.long
.cp:	MOVE.B	(A0)+,(A1)+
	BNE.S	.cp
	SUBQ.L	#1,A1
	BRA.S	.ext
.long:	MOVEQ	#14-1,D0		; "PROGDIR:Saves/"
.dir:	MOVE.B	(A0)+,(A1)+
	DBF	D0,.dir
	MOVE.L	A0,A2
	MOVEQ	#0,D2			; the hash, as BramMkName's
	MOVE.W	D1,D3
	SUBQ.W	#1,D3
.hash:	MULU	#31,D2
	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	ADD.W	D0,D2
	DBF	D3,.hash
	MOVEQ	#17-1,D0
.head:	MOVE.B	(A0)+,(A1)+
	DBF	D0,.head
	MOVE.B	#"_",(A1)+
	MOVEQ	#4-1,D0
.hex:	ROL.W	#4,D2
	MOVE.W	D2,D3
	AND.W	#15,D3
	MOVE.B	(StDigits,PC,D3.W),(A1)+
	DBF	D0,.hex
	MOVE.L	#".bup",(A1)+
.ext:	MOVE.L	#".old",(A1)+
	CLR.B	(A1)
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
StDigits:	DC.B	"0123456789abcdef"

; -------------------------------------------------------------------
	IFNE	AutoExit
	IFNE	StTest
; Test builds (embedded ROM, AutoExit): the five checks of the design note, run in
; WinUAE. Results: PROGDIR:AmiPCE.st (text), PROGDIR:AmiPCE.sums (StSum: a sum of the
; state as StBuild writes it, a long per frame).

; StTestStart: NF_Menu, the OS alive, before the first EmulatorStart.
StTestStart:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	IFNE	StLoad
	MOVE.L	#StNmIn,D1
	BSR	StReadFile
	TST.W	D0
	BNE.S	.lc
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StCheck
	TST.W	D0
	BNE.S	.lc
	MOVE.L	StBuf,StPend		; Power ON applies it
	IFNE	StRound
	ST	StRoundGo
	ENDC
.lc:	MOVE.L	D0,StLdCode
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; StTestFrame: the end of each frame (Main.asm:BUC), the frame counted. All registers kept.
StTestFrame:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	IFNE	StSum
	CMP.L	#StSumFrom,StFrame
	BCS.S	.nsum
	MOVE.L	SP,A0
	BSR	StSumDo
.nsum:
	ENDC
	MOVE.L	StFrame,D0
	IFNE	StSaveAt
	CMP.L	StSaveNext,D0
	BNE.S	.ns
	ST	StSaveGo
	ST	StGo
	MOVEQ	#-1,D1
	IFNE	StSaveEvery
	MOVE.L	D0,D1
	ADD.L	#StSaveEvery,D1
	ENDC
	MOVE.L	D1,StSaveNext
.ns:
	ENDC
	IFNE	StRefuse
	TST.B	StRefDone
	BNE.S	.nr
	CMP.L	#StRefuse,D0
	BNE.S	.nr
	ST	StRefDone
	ST	StRefGo
	ST	StGo
.nr:
	ENDC
	IFNE	StFuzz
	TST.B	StFzOn
	BNE.S	.fz
	CMP.L	#StFuzz,D0
	BNE.S	.nf
	ST	StFzOn
	BRA.S	.fgo
.fz:	TST.L	StFzLeft
	BMI.S	.nf			; all done
	SUBQ.L	#1,StFzLeft
	BNE.S	.nf
.fgo:	ST	StFzGo
	ST	StGo
.nf:
	ENDC
	TST.B	StGo
	BEQ.S	.x
	ST	ExitToMenu
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	IFNE	StSum
; StSumRegs: RestartGame after a load: the applied state's sum, at its frame.
StSumRegs:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	SP,A0
	BSR	StSumDo
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
StSumDo:				; A0 = the registers: StSums[StFrame] = the sum of the state
	LEA	StTestBuf,A1
	BSR	StBuild
	LEA	StTestBuf,A0
	LSR.L	#1,D0
	MOVEQ	#0,D1
	BRA.S	.t
.l:	ROL.L	#1,D1
	ADD.W	(A0)+,D1
.t:	SUBQ.L	#1,D0
	BCC.S	.l
	MOVE.L	StFrame,D0
	CMP.L	#STSUMMAX,D0
	BCC.S	.x
	LEA	StSums,A0
	MOVE.L	D1,(A0,D0.L*4)
	CMP.L	StSumHi,D0
	BLS.S	.x
	MOVE.L	D0,StSumHi
.x:	RTS
	ENDC

; StTestVisit: Main.asm:Salir, the OS alive, the machine paused in Debug.
; D7 = -1: Continue; 1: Power ON (a state is pending).
StTestVisit:
	IFNE	StRound
	TST.B	StRoundGo2
	BEQ.S	.nr
	SF	StRoundGo2
	MOVE.L	#StNmRound,D1
	BSR	StTestSave
.nr:
	ENDC
	IFNE	StSaveAt
	TST.B	StSaveGo
	BEQ.S	.ns
	SF	StSaveGo
	LEA	StNmSave+11,A0		; PROGDIR:st_<frame in hex>.pcs
	MOVE.L	StFrame,D0
	JSR	AutoHex
	MOVE.L	#StNmSave,D1
	BSR	StTestSave
.ns:
	ENDC
	IFNE	StRefuse
	TST.B	StRefGo
	BEQ.S	.nrf
	SF	StRefGo
	BSR	StRefuseRun
.nrf:
	ENDC
	IFNE	StFuzz
	TST.B	StFzGo
	BEQ.S	.nfz
	SF	StFzGo
	BSR	StFuzzNext
	TST.L	StPend
	BEQ.S	.nfz
	MOVEQ	#1,D7			; Power ON + the state
	RTS
.nfz:
	ENDC
	MOVEQ	#-1,D7			; Continue
	RTS

StTestSave:				; D1 = name: the paused machine (Debug) into it
	MOVE.L	D1,-(SP)
	LEA	Debug,A0
	LEA	StTestBuf,A1
	BSR	StBuild
	MOVE.L	(SP)+,D1
	LEA	StTestBuf,A0
	BSR	StWriteFile
	BNE.S	.x
	ADDQ.L	#1,StSaves
.x:	RTS

	IFNE	StRefuse
; StRefuseRun: every PROGDIR:bad/bNNN.pcs read and checked (none applied); its
; result digit into StRefCodes.
StRefuseRun:
	CLR.L	StRefN
.lp:	MOVE.L	StRefN,D0
	CMP.L	#999,D0
	BCC.S	.x
	LEA	StNmBad+13,A0
	BSR	StDec3
	MOVE.L	#StNmBad,D1
	BSR	StReadFile
	CMP.W	#ST_NOFILE,D0
	BEQ.S	.x
	TST.W	D0
	BNE.S	.code
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StCheck
	BSR	StFreeBuf
.code:	LEA	StRefCodes,A0
	MOVE.L	StRefN,D1
	ADD.B	#"0",D0
	MOVE.B	D0,(A0,D1.L)
	CMP.B	#"0",D0
	BNE.S	.ref
	ADDQ.L	#1,StRefOk		; accepted: a failed refusal
	BRA.S	.nx
.ref:	ADDQ.L	#1,StRefNo
.nx:	ADDQ.L	#1,StRefN
	BRA.S	.lp
.x:	RTS
	ENDC

	IFNE	StFuzz
; StFuzzNext: the next PROGDIR:fz/fNNN.pcs that passes the check becomes StPend (run
; StFuzzRun frames); the ones refused only get their digit. None left: AutoExit next frame.
StFuzzNext:
	BSR	StFreeBuf		; the last one's buffer
.lp:	MOVE.L	StFzN,D0
	CMP.L	#999,D0
	BCC	.end
	LEA	StNmFuzz+12,A0
	BSR	StDec3
	MOVE.L	#StNmFuzz,D1
	BSR	StReadFile
	CMP.W	#ST_NOFILE,D0
	BEQ	.end
	MOVE.L	D0,-(SP)
	LEA	StFzTxt+1,A0		; PROGDIR:fuzz.txt: the file being tried (a crash names it)
	MOVE.L	StFzN,D0
	BSR	StDec3
	MOVE.L	#StNmFzTxt,D1
	LEA	StFzTxt,A0
	MOVEQ	#StFzTxtEnd-StFzTxt,D0
	BSR	StWriteFile
	MOVE.L	(SP)+,D0
	TST.W	D0
	BNE.S	.code
	MOVE.L	StBuf,A0
	MOVE.L	StBufLen,D0
	BSR	StCheck
.code:	LEA	StFzCodes,A0
	MOVE.L	StFzN,D1
	ADDQ.L	#1,StFzN
	ADD.B	#"0",D0
	MOVE.B	D0,(A0,D1.L)
	CMP.B	#"0",D0
	BNE.S	.ref
	ADDQ.L	#1,StFzLoaded
	MOVE.L	StBuf,StPend		; applied at the Power ON
	MOVE.L	#StFuzzRun,StFzLeft
	RTS
.ref:	BSR	StFreeBuf
	BRA	.lp
.end:	MOVE.L	#-1,StFzLeft
	MOVE.L	#AutoExit,AutoFrames	; the run ends after the next frame
	RTS
	ENDC

StDec3:					; D0 = 0-999 -> 3 digits at (A0)
	MOVEM.L	D0-D1,-(SP)
	AND.L	#$FFFF,D0
	DIVU	#100,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A0)+
	CLR.W	D0
	SWAP	D0
	DIVU	#10,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A0)+
	SWAP	D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A0)+
	MOVEM.L	(SP)+,D0-D1
	RTS

; StAutoWrite: Main.asm:AutoWriteResult, the OS back.
StAutoWrite:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	StResH1,A0
	MOVE.L	StLdCode,D0
	JSR	AutoHex
	LEA	StResH2,A0
	MOVE.L	StSaves,D0
	JSR	AutoHex
	LEA	StResH3,A0
	MOVE.L	StRefNo,D0
	JSR	AutoHex
	LEA	StResH4,A0
	MOVE.L	StRefOk,D0
	JSR	AutoHex
	LEA	StResH5,A0
	MOVE.L	StFzN,D0
	JSR	AutoHex
	LEA	StResH6,A0
	MOVE.L	StFzLoaded,D0
	JSR	AutoHex
	LEA	StResH7,A0
	MOVE.L	StSumHi,D0
	JSR	AutoHex
	LEA	StResH8,A0
	MOVE.L	StFrame,D0
	JSR	AutoHex
	MOVE.L	#StNmRes,D1
	LEA	StResTxt,A0
	MOVE.L	#StResEnd-StResTxt,D0
	BSR	StWriteFile
	IFNE	StSum
	MOVE.L	#StNmSums,D1
	LEA	StSums,A0
	MOVE.L	StSumHi,D0
	ADDQ.L	#1,D0
	LSL.L	#2,D0
	BSR	StWriteFile
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC
	ENDC

; -------------------------------------------------------------------
	IFNE	StMenu
; Test build (MenuAuto=N, not embedded): the menu's own code in turn, from the
; first Control of the main window: Insert PCE:auto1.pce, Power ON (N frames), Save
; state 1, Load state 4 (none), 3 (a damaged file), 2 (another game's), 1. Each step's
; Backup RAM row and menu items -> PROGDIR:stmenu.txt; the menu then stays as it is.
StMenuRun:
	TST.B	StMDone
	BNE	.ret
	ST	StMDone
	IFNE	MenuAuto
	ST	MenuAutoDone		; the plain MenuAuto trips stay off
	ENDC
	IFNE	InsTest
	BSR	InsTRun
	BRA	.ret
	ENDC
	IFNE	ConTest
	BSR	ConTRun
	BRA	.ret
	ENDC
	LEA	StMAuto,A0
	LEA	FileNom,A1
.cp:	MOVE.B	(A0)+,(A1)+
	BNE.S	.cp
	JSR	DisMouse
	JSR	StLoad1			; nothing inserted
	LEA	StMs0,A0
	BSR	StMLogStep
	JSR	InsertLoad
	LEA	StMs1,A0
	BSR	StMLogStep
	JSR	StSave1			; not played yet
	LEA	StMs1s,A0
	BSR	StMLogStep
	JSR	StLoad3			; a damaged file: nothing waits
	LEA	StMs1d,A0
	BSR	StMLogStep
	JSR	PowerON
	LEA	StMs2,A0
	BSR	StMLogStep
	JSR	StSave1
	LEA	StMs3,A0
	BSR	StMLogStep
	JSR	StLoad4
	LEA	StMs4,A0
	BSR	StMLogStep
	JSR	StLoad3
	LEA	StMs5,A0
	BSR	StMLogStep
	JSR	StLoad2
	LEA	StMs6,A0
	BSR	StMLogStep
	JSR	StLoad1			; waits in the menu
	LEA	StMs7,A0
	BSR	StMLogStep
	JSR	StLoad2			; another game's: state 1 still waits
	LEA	StMs8,A0
	BSR	StMLogStep
	JSR	StSave4			; the waiting state 1 into slot 4 as it is
	LEA	StMs9,A0
	BSR	StMLogStep
	JSR	Continue		; Power ON + state 1, MenuAuto frames, back
	LEA	StMs10,A0
	BSR	StMLogStep
	JSR	StSave3			; the game as it is now over the damaged file
	LEA	StMs11,A0
	BSR	StMLogStep
.ret:	RTS

StMLogStep:				; A0 = the step: "step | row text | save on/off load on/off"
	MOVEM.L	D0-D2/A0-A4/A6,-(SP)
	MOVE.L	MainMenuWnd,-(SP)
	JSR	StMenuSync		; as ControlLoop does before it waits
	ADDQ.L	#4,SP
	BSR	StMLogStr
	LEA	StMsRow,A0
	BSR	StMLogStr
	MOVE.L	MainMenuText11+$C,A0
	BSR	StMLogStr
	LEA	StMsLoad,A0
	BSR	StMLogStr
	BSR	StMLoads
	LEA	StMsWait,A0
	TST.L	StPend
	BNE.S	.w
	LEA	StMsNoWait,A0
.w:	BSR	StMLogStr
	LEA	StMsNl,A0
	BSR	StMLogStr
	BSR	StMLogWrite
	MOVEM.L	(SP)+,D0-D2/A0-A4/A6
	RTS
StMLoads:				; the live States menu's Load items: their slot digits -> the log
	MOVE.L	MainMenuMenus,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVEQ	#ST_MENU-1,D0
.m:	MOVE.L	(A1),A1			; NextMenu
	DBF	D0,.m
	MOVE.L	18(A1),A2		; FirstItem
	LEA	StMsDig,A3
	LEA	StMsDigU,A4
.it:	MOVE.L	A2,D0
	BEQ.S	.end
	BTST	#1,$C+1(A2)		; ITEMTEXT (not a bar)
	BEQ.S	.nx
	MOVE.L	18(A2),A1		; ItemFill: the IntuiText
	MOVE.L	12(A1),A1		; IText
	CMP.B	#"S",(A1)
	BNE.S	.ld
	TST.B	12(A1)			; "Save state N (used)"
	BEQ.S	.nx
	MOVE.B	11(A1),(A4)+
	BRA.S	.nx
.ld:	CMP.B	#"L",(A1)
	BNE.S	.nx
	MOVE.B	11(A1),(A3)+		; "Load state N"
.nx:	MOVE.L	(A2),A2
	BRA.S	.it
.end:	CLR.B	(A3)
	CLR.B	(A4)
	LEA	StMsDig,A0
	BSR	StMLogStr
	LEA	StMsUsed,A0
	BSR	StMLogStr
	LEA	StMsDigU,A0
	BRA	StMLogStr
.x:	RTS
StMLogMsg:				; A0 = a requester's text: into the log
	MOVE.L	A0,-(SP)
	LEA	StMsReq,A0
	BSR	StMLogStr
	MOVE.L	(SP)+,A0
	BSR	StMLogStr
	LEA	StMsNl,A0
	BRA	StMLogStr
StMLogStr:				; A0 = a text, 0 at its end
	MOVE.L	A1,-(SP)
	LEA	StMLog,A1
	ADD.L	StMLogN,A1
.l:	MOVE.B	(A0)+,D0
	BEQ.S	.x
	CMP.L	#StMLogEnd,A1
	BCC.S	.x
	MOVE.B	D0,(A1)+
	BRA.S	.l
.x:	SUB.L	#StMLog,A1
	MOVE.L	A1,StMLogN
	MOVE.L	(SP)+,A1
	RTS
StMLogWrite:
	MOVE.L	#StNmMenu,D1
	LEA	StMLog,A0
	MOVE.L	StMLogN,D0
	BRA	StWriteFile

	IFNE	ConTest
; ConTRun: a step a line, then "ask on gad con cont" = SgxAsk, SgxOn, the gadget's setting, 1 = Console / Continue ghosted.
ConTIns:	MACRO			; \1 = the file: Insert it
	LEA	\1,A0
	LEA	FileNom,A1
.c\@:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c\@
	JSR	DisMouse
	JSR	InsertLoad
	ENDM
ConTSel:	MACRO			; \1 = 0 PC Engine, 1 SuperGrafx: the gadget picked
	MOVEQ	#\1,D0
	MOVE.W	#GD_Console,D1
	JSR	SetCycle
	JSR	SgxSel
	ENDM
ConTLog:	MACRO			; \1 = the step's text
	BSR.S	.t\@
	DC.B	\1,0
	EVEN
.t\@:	MOVE.L	(SP)+,A0
	BSR	ConTStep
	ENDM
ConTRun:
	ConTLog	"start"
	IFNE	ConTest-1		; 2: a disc
	ConTIns	ConTCd
	ConTLog	"insert the disc"
	JSR	PowerON
	ConTLog	"played"
	JSR	StSave1
	ConTLog	"save 1"
	JSR	StLoad1
	ConTLog	"load 1"
	JSR	Continue
	ConTLog	"continued"
	ConTIns	ConTGz
	ConTLog	"insert gz.pce"
	ConTIns	ConTCd
	ConTLog	"insert the disc"
	RTS
ConTCd:		DC.B	"PCE:ct/cd/Game.cue",0
	EVEN
	ENDC
	ConTIns	ConTGz
	ConTLog	"insert gz.pce"
	JSR	PowerON
	ConTLog	"played"
	JSR	StSave1
	ConTLog	"save 1"
	ConTSel	0
	ConTLog	"pick PC Engine"
	JSR	StLoad1
	ConTLog	"load 1 (SuperGrafx)"
	JSR	StSave2
	ConTLog	"save 2, the SuperGrafx game still paused"
	ConTSel	1
	JSR	StLoad2
	ConTLog	"pick SuperGrafx, load 2"
	ConTSel	0
	ConTLog	"pick PC Engine, load 2 goes"
	JSR	PowerON
	ConTLog	"played as PC Engine"
	JSR	StSave3
	ConTLog	"save 3"
	ConTSel	1
	JSR	StLoad3
	ConTLog	"pick SuperGrafx, load 3 (PC Engine)"
	JSR	StLoad1
	ConTLog	"load 1"
	JSR	Continue
	ConTLog	"continued"
	ConTIns	ConTNone
	ConTLog	"insert nothing.pce (not there)"
	JSR	Continue
	ConTLog	"continued"
	ConTIns	ConTRs
	ConTLog	"insert rt.sgx"
	ConTIns	ConTRt
	ConTLog	"insert rt.pce"
	JSR	PowerON
	ConTLog	"played"
	ConTSel	0
	ConTLog	"pick PC Engine again"
	JSR	Eject
	ConTLog	"eject"
	ConTIns	ConTRs
	ConTLog	"insert rt.sgx"
	RTS
ConTGz:		DC.B	"PCE:ct/gz.pce",0
ConTRt:		DC.B	"PCE:ct/rt.pce",0
ConTRs:		DC.B	"PCE:ct/rt.sgx",0
ConTNone:	DC.B	"PCE:ct/nothing.pce",0
	EVEN
ConTStep:
	MOVEM.L	D0-D2/A0-A2,-(SP)
	BSR	StMLogStep
	LEA	ConTTxt+7,A2
	MOVE.B	SgxAsk,D0
	BSR.S	.p
	MOVE.B	SgxOn,D0
	BSR.S	.p
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_Console,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	BSR.S	.p
	MOVE.L	MainMenuGadgets+(GD_Console*4),A0
	BSR.S	.g
	MOVE.L	MainMenuGadgets+(GD_Continue*4),A0
	BSR.S	.g
	LEA	ConTTxt,A0
	BSR	StMLogStr
	BSR	StMLogWrite
	MOVEM.L	(SP)+,D0-D2/A0-A2
	RTS
.g:	MOVE.W	12(A0),D0		; Flags
	AND.W	#$0100,D0		; GFLG_DISABLED
	SNE	D0
.p:	TST.B	D0
	SNE	D0
	AND.B	#1,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A2)+
	RTS
ConTTxt:	DC.B	"    -> 00000",10,0
	EVEN
	ENDC

	IFNE	InsTest
; InsTRun: a step a line. Every Continue is a play stretch of MenuAuto frames; with BramPoke=1 it
; ends in a backup RAM save. "bup" = the bytes in the file BramName names, "tmp" = in its .tmp.
InsTIns:	MACRO			; \1 = the file: Insert it
	LEA	\1,A0
	BSR	InsTPut
	ENDM
InsTLog:	MACRO			; \1 = the step's text
	BSR.S	.t\@
	DC.B	\1,0
	EVEN
.t\@:	MOVE.L	(SP)+,A0
	BSR	InsTStep
	ENDM
InsTRun:
	InsTIns	InsTGood
	JSR	PowerON
	InsTLog	"1 game played"
	InsTIns	InsTBad
	InsTLog	"2 not a cartridge"
	JSR	StSave2
	JSR	Continue
	InsTLog	"2 Continue"
	InsTIns	InsTCue
	InsTLog	"3 a disc with no BIN"
	JSR	Continue
	InsTLog	"3 Continue"
	ST	InsTFull
	JSR	Continue
	InsTLog	"4 disk full, Continue"
	JSR	StSave2
	InsTLog	"4 disk full, Save state 2"
	SF	InsTFull
	JSR	Continue
	InsTLog	"4 room again, Continue"
	MOVE.L	#1,InsTRead
	InsTIns	InsTGood2
	CLR.L	InsTRead
	InsTLog	"5 read error"
	TST.L	BucCart
	BNE.S	.live			; (3.2: Continue would run in freed memory)
	JSR	Continue
	InsTLog	"5 Continue"
.live:	InsTIns	InsTDisc
	JSR	PowerON
	InsTLog	"6 Arcade Card disc played"
	InsTIns	InsTBad
	JSR	Continue
	InsTLog	"6 not a cartridge, Continue"
	InsTIns	InsTCue
	InsTLog	"7 a disc with no BIN"
	TST.L	BucCart
	BNE.S	.live2			; (3.2: the CD game without its disc)
	JSR	Continue
	InsTLog	"7 Continue"
.live2:	InsTIns	InsTGood
	JSR	PowerON
	InsTLog	"8 game played"
	MOVE.L	#1,InsTRead
	InsTIns	InsTDisc
	CLR.L	InsTRead
	InsTLog	"9 a disc, its System Card not read"
	InsTIns	InsTDisc
	JSR	PowerON
	InsTLog	"10 the disc played"
	MOVE.L	#InsTDone,D1
	LEA	InsTDone,A0
	MOVEQ	#4,D0
	BRA	StWriteFile

InsTPut:	LEA	FileNom,A1
.cp:	MOVE.B	(A0)+,(A1)+
	BNE.S	.cp
	JSR	DisMouse
	JMP	InsertLoad

InsTStep:
	MOVEM.L	D0-D3/A0-A3/A6,-(SP)
	BSR	StMLogStr
	MOVE.L	MainMenuWnd,-(SP)
	JSR	StMenuSync		; as ControlLoop does before it waits
	ADDQ.L	#4,SP
	JSR	BramMkName
	LEA	InsTx1,A0
	BSR	StMLogStr
	LEA	BramName,A0
	BSR	StMLogStr
	LEA	InsTx2,A0
	BSR	StMLogStr
	LEA	BramName,A0
	BSR	InsTSize
	LEA	InsTx3,A0
	BSR	StMLogStr
	LEA	BramName,A0
	LEA	InsTNm,A1
.c:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c
	MOVE.L	#".tmp",-5(A1)
	LEA	InsTNm,A0
	BSR	InsTSize
	LEA	InsTx4,A0
	BSR	StMLogStr
	JSR	StMkName		; the state's .tmp (slot 2)
	LEA	StTmp,A0
	BSR	InsTSize
	LEA	InsTx5,A0
	BSR	StMLogStr
	MOVE.L	BucCart,D0
	BSR	InsTHex
	LEA	InsTx6,A0
	BSR	StMLogStr
	MOVEQ	#0,D0
	MOVE.B	CdOn,D0
	BSR	InsTHex
	MOVE.L	CdMem,D0
	BSR	InsTHex
	MOVE.L	ArcRam,D0
	BSR	InsTHex
	MOVE.L	Regs+ArcSlot,D0
	BSR	InsTHex
	MOVE.L	Regs+ArcSlot+4,D0
	BSR	InsTHex
	LEA	InsTx7,A0
	BSR	StMLogStr
	MOVE.L	OnOffTAGS+4,D0		; 1 = Continue ghosted by the last GadsOnOff
	BSR	InsTHex
	LEA	InsTx8,A0
	BSR	StMLogStr
	MOVE.L	MainMenuText12+$C,A0
	BSR	StMLogStr
	LEA	StMsNl,A0
	BSR	StMLogStr
	MOVE.B	InsTFull,D3
	SF	InsTFull
	BSR	StMLogWrite
	MOVE.B	D3,InsTFull
	MOVEM.L	(SP)+,D0-D3/A0-A3/A6
	RTS
InsTSize:				; A0 = a file: its size (up to 8 KB) -> the log, -1 = none
	MOVE.L	A0,D1
	MOVE.L	_DosBase,A6
	MOVE.L	#1005,D2
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.no
	MOVE.L	D4,D1
	MOVE.L	#InsTBuf,D2
	MOVE.L	#8*1024,D3
	JSR	-42(A6)			; Read
	MOVE.L	D0,-(SP)
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	MOVE.L	(SP)+,D0
	BRA.S	InsTHex
.no:	MOVEQ	#-1,D0
InsTHex:				; D0 -> " xxxxxxxx" in the log
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	InsTNum+1,A0
	MOVEQ	#7,D2
.h:	ROL.L	#4,D0
	MOVEQ	#15,D1
	AND.B	D0,D1
	MOVE.B	(StDigits,D1.W),(A0)+
	DBF	D2,.h
	LEA	InsTNum,A0
	BSR	StMLogStr
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
InsTGood:	DC.B	"PCE:auto1.pce",0
InsTGood2:	DC.B	"PCE:auto2.pce",0
InsTBad:	DC.B	"PCE:InsBad.txt",0
InsTCue:	DC.B	"PCE:InsBad.cue",0
InsTDisc:	DC.B	"PCE:cd/dataonly/str-one.cue",0
InsTDone:	DC.B	"PROGDIR:insdone.txt",0
InsTNum:	DC.B	" 00000000",0
InsTx1:	DC.B	" | ",0
InsTx2:	DC.B	" bup",0
InsTx3:	DC.B	" tmp",0
InsTx4:	DC.B	" sttmp",0
InsTx5:	DC.B	" | cart",0
InsTx6:	DC.B	" cd",0
InsTx7:	DC.B	" | ghost",0
InsTx8:	DC.B	" | ",0
InsTFull:	DC.B	0
	CNOP	0,4
InsTRead:	DC.L	0
InsTNm:	DS.B	60
InsTBuf:	DS.B	8*1024
	ENDC
	ENDC

	IFNE	StDiag
; StDiag test builds: the States menu's rebuild, step by step -> PROGDIR:stdiag.txt (the whole
; log written again at each line's end). All keep every register (flags too: MOVEM).
StDgStr:				; A0 = a text, 0 at its end
	MOVEM.L	D0/A0-A1,-(SP)
	LEA	StDgLog,A1
	ADD.L	StDgN,A1
.l:	MOVE.B	(A0)+,D0
	BEQ.S	.x
	CMP.L	#StDgLogEnd-2,A1
	BCC.S	.x
	MOVE.B	D0,(A1)+
	BRA.S	.l
.x:	SUB.L	#StDgLog,A1
	MOVE.L	A1,StDgN
	MOVEM.L	(SP)+,D0/A0-A1
	RTS
StDgHex:				; " " and D0 as 8 hex digits
	MOVEM.L	D0-D2/A0,-(SP)
	LEA	StDgNum+1,A0
	MOVEQ	#7,D2
.h:	ROL.L	#4,D0
	MOVE.B	D0,D1
	AND.B	#15,D1
	ADD.B	#"0",D1
	CMP.B	#"9",D1
	BLS.S	.d
	ADDQ.B	#7,D1
.d:	MOVE.B	D1,(A0)+
	DBF	D2,.h
	LEA	StDgNum,A0
	BSR	StDgStr
	MOVEM.L	(SP)+,D0-D2/A0
	RTS
StDgEnd:				; the line's end, the log to the file
	MOVEM.L	D0-D1/A0,-(SP)
	LEA	StDgNl,A0
	BSR	StDgStr
	MOVE.L	#StDgNom,D1
	LEA	StDgLog,A0
	MOVE.L	StDgN,D0
	BSR	StWriteFile
	MOVEM.L	(SP)+,D0-D1/A0
	RTS
	ENDC

; =====================================================================
	SECTION	StVars,DATA

StChunks:	DC.L	'CPU ',30	; StCheck's table: tag, length; StPtrs in this order
	DC.L	'TIMR',6
	DC.L	'IOPG',8+8192
	DC.L	'WRAM',8192
	DC.L	'BRAM',8192
	DC.L	'VDC ',80+512
	DC.L	'VRAM',65536
	DC.L	'VCE ',6+1024
	DC.L	'PSG ',4+64+8+192
	DC.L	'SF2 ',2
	DC.L	'POPR',32*1024
	IFEQ	NO_CD
	DC.L	'CDU ',8+CdSt1-CdSt0	; ST_IDXCDU
	DC.L	'CDRM',64*1024
	DC.L	'SCRM',192*1024
	DC.L	'ADRM',64*1024
	IFEQ	NO_ARCADE
	DC.L	'ARCP',4+4*16+2
	DC.L	'ARCR',ARC_SIZE		; ST_IDXARCR (the size unpacked)
	ENDC
	ENDC
	IFEQ	NO_SGX
	DC.L	'VDC2',80+512		; ST_IDXSGX
	DC.L	'VRM2',65536
	DC.L	'WRM2',3*8192
	DC.L	'SGX ',10+2*512
	ENDC
	DC.L	0

StMenuTab:	DC.L	StSave1,StSave2,StSave3,StSave4,StNop	; Menu.asm:PunterosMenu
	DC.L	StLoad1,StLoad2,StLoad3,StLoad4
StLoadTab:	DC.L	StLoad1,StLoad2,StLoad3,StLoad4
StSaveNm:	DC.L	StMNameS1,StMNameS2,StMNameS3,StMNameS4
StSaveNmU:	DC.L	StMNameU1,StMNameU2,StMNameU3,StMNameU4
StMenuNew:	DS.L	4		; StMenuMake: the Load routines for the items shown
StMName:	DC.B	'States  ',0		; GadToolsBox.asm's NewMenu
StMNameS1:	DC.B	'Save state 1',0
StMNameS2:	DC.B	'Save state 2',0
StMNameS3:	DC.B	'Save state 3',0
StMNameS4:	DC.B	'Save state 4',0
StMNameU1:	DC.B	'Save state 1 (used)',0
StMNameU2:	DC.B	'Save state 2 (used)',0
StMNameU3:	DC.B	'Save state 3 (used)',0
StMNameU4:	DC.B	'Save state 4 (used)',0
StMNameL1:	DC.B	'Load state 1',0
StMNameL2:	DC.B	'Load state 2',0
StMNameL3:	DC.B	'Load state 3',0
StMNameL4:	DC.B	'Load state 4',0

tStRowSaved:	DC.B	"State 1 saved            ",0	; the Backup RAM row: 25 characters
tStRowLoaded:	DC.B	"State 1 loaded           ",0
tStRowDirect:	DC.B	"State 1 saved (DOS 000)  ",0	; the .tmp rename refused: written directly, IoErr shown
tStRowNot:	DC.B	"State 1 not loaded       ",0
tStRowOther:	DC.B	"Not this game's state    ",0
tStErNone:	DC.B	"      No state in slot 1      ",0	; requesters: 30 characters
tStErOther:	DC.B	"    Not this game's state!    ",0
	IFEQ	NO_SGX
tStErCons:	DC.B	"  State of another console!   ",0
tStRowCons:	DC.B	"State of another console ",0
	ENDC
tStErBad:	DC.B	"   State file is damaged!     ",0
tStErNewer:	DC.B	"State made by a newer version!",0
tStErMem:	DC.B	" Not enough memory for state! ",0
tStErWrite:	DC.B	"      State not written!      ",0
tStErNoCart:	DC.B	"    Insert a HuCard first!    ",0
tStErPlay:	DC.B	"Play first: Power ON, then Esc",0
StDir:		DC.B	"PROGDIR:States",0
StDosName:	DC.B	"dos.library",0
	EVEN
StPaused:	DC.B	0		; a game stopped at a frame's end since its Insert: Save is on
StIdOk:		DC.B	0		; StGameCrc / StGameSize are the inserted card's
StBupOld:	DC.B	0		; a state was loaded: keep the .bup as .bup.old before writing it
StMenuDirty:	DC.B	$FF		; the Load items to be made again (StMenuSync)
StMenuMask:	DC.B	$FF		; the slots the strip shows as having a file ($FF: not made yet)
StCrcMade:	DC.B	0
StDirect:	DC.B	0		; StPutSlot: the .tmp rename was refused, the state written directly
	EVEN
StRenErr:	DC.L	0		; StPutSlot: IoErr of the last refused rename
StFrame:	DC.L	0		; frames since Power ON (the loop's end)
StPend:		DC.L	0		; a checked state for the next Power ON (RestartGame)
StOldBuf:	DC.L	0		; StLoadN: the state that waited before, until the new one is in
StOldLen:	DC.L	0
StLdFrame:	DC.L	0
StGameCrc:	DC.L	0
StGameSize:	DC.L	0
StSysCrc:	DC.L	0		; CD games: the System Card's CRC-32 (header offset 24)
StWSize:	DC.L	0		; StWBuf's size (StBufNeed)
StArcPLen:	DC.L	0		; StCheck: the packed ARCR chunk's bytes (StArcPk set)
StArcPk:	DC.B	0
	EVEN
StBuf:		DC.L	0
StBufLen:	DC.L	0
StWBuf:		DC.L	0
StWLen:		DC.L	0
StDos:		DC.L	0
StSlot:		DC.W	1
StStemLen:	DC.W	0

	IFNE	AutoExit
	IFNE	StTest
StNmIn:		DC.B	"PROGDIR:stin.pcs",0
StNmRound:	DC.B	"PROGDIR:strt.pcs",0
StNmSave:	DC.B	"PROGDIR:st_00000000.pcs",0
StNmBad:	DC.B	"PROGDIR:bad/b000.pcs",0
StNmFuzz:	DC.B	"PROGDIR:fz/f000.pcs",0
StNmFzTxt:	DC.B	"PROGDIR:fuzz.txt",0
StNmRes:	DC.B	"PROGDIR:AmiPCE.st",0
StNmSums:	DC.B	"PROGDIR:AmiPCE.sums",0
StFzTxt:	DC.B	"f000 started",10
StFzTxtEnd:
StResTxt:	DC.B	"stload=$"
StResH1:	DC.B	"00000000 saves=$"
StResH2:	DC.B	"00000000 refused=$"
StResH3:	DC.B	"00000000 accepted=$"
StResH4:	DC.B	"00000000 fuzzed=$"
StResH5:	DC.B	"00000000 fuzzloaded=$"
StResH6:	DC.B	"00000000 sumhi=$"
StResH7:	DC.B	"00000000 frame=$"
StResH8:	DC.B	"00000000",10,"refuse codes: "
StRefCodes:	DCB.B	1000,32
	DC.B	10,"fuzz codes: "
StFzCodes:	DCB.B	1000,32
	DC.B	10
StResEnd:
StGo:		DC.B	0		; leave at this frame's end for StTestVisit
StSaveGo:	DC.B	0
StRefGo:	DC.B	0
StRefDone:	DC.B	0
StFzGo:		DC.B	0
StFzOn:		DC.B	0
StRoundGo:	DC.B	0		; a state applied: save it again before the first frame
StRoundGo2:	DC.B	0
	EVEN
StLdCode:	DC.L	-1
StSaveNext:	DC.L	StSaveAt
StSaves:	DC.L	0
StRefN:		DC.L	0
StRefNo:	DC.L	0
StRefOk:	DC.L	0
StFzN:		DC.L	0
StFzLoaded:	DC.L	0
StFzLeft:	DC.L	0
StSumHi:	DC.L	0
	ENDC
	ENDC

	IFNE	StDiag
StDgNom:	DC.B	"PROGDIR:stdiag.txt",0
StDgNum:	DC.B	" 00000000",0
StDgNl:		DC.B	10,0
StDgOther:	DC.B	"dirty, other window (this, main):",0
StDgSync:	DC.B	"sync (mask, old, BucCart, last name):",0
StDgCre:	DC.B	"  CreateMenus, AvailMem, VisualInfo:",0
StDgLay:	DC.B	"  LayoutMenus:",0
StDgSet:	DC.B	"  new strip set:",0
StDgSave:	DC.B	"save (rc, name):",0
	EVEN
StDgN:		DC.L	0
	ENDC
	IFNE	StMenu
StMAuto:	DC.B	"PCE:auto1.pce",0
StNmMenu:	DC.B	"PROGDIR:stmenu.txt",0
StMs0:		DC.B	"load 1 (empty)",0
StMs1:		DC.B	"insert",0
StMs1s:		DC.B	"save 1 (not played)",0
StMs1d:		DC.B	"load 3 (damaged, not played)",0
StMs8:		DC.B	"load 2 (other game's, state 1 waits)",0
StMs9:		DC.B	"save 4 (the waiting state)",0
StMs10:		DC.B	"continue",0
StMs11:		DC.B	"save 3",0
StMsWait:	DC.B	" | a state waits",0
StMsNoWait:	DC.B	" | -",0
StMsDig:	DS.B	6
StMsDigU:	DS.B	6
StMsUsed:	DC.B	" | used ",0
StMs2:		DC.B	"power on",0
StMs3:		DC.B	"save 1",0
StMs4:		DC.B	"load 4",0
StMs5:		DC.B	"load 3",0
StMs6:		DC.B	"load 2",0
StMs7:		DC.B	"load 1",0
StMsRow:	DC.B	" | ",0
StMsLoad:	DC.B	" | loads ",0
StMsReq:	DC.B	"  requester: ",0
StMsNl:		DC.B	10,0
StMDone:	DC.B	0
	EVEN
StMLogN:	DC.L	0
	ENDC

; =====================================================================
	SECTION	StBss,BSS
	IFEQ	NO_CD
StTrkId:	DS.B	(CD_MAXTRK+1)*10	; StGameId: start, last, type of each track
	EVEN
	ENDC
	CNOP	0,4
StCrcTab:	DS.L	256
StPtrs:		DS.L	ST_NCHUNK
StRegs:		DS.L	15		; D0-D7/A0-A6 for RestartGame after StApply
StFib:		DS.B	260		; ExamineFH (longword aligned)
StBupBuf:	DS.B	8*1024
StStem:		DS.B	ST_NAMEMAX+2
StName:		DS.B	14+1+ST_NAMEMAX+8
StTmp:		DS.B	14+1+ST_NAMEMAX+8
StOldNm:	DS.B	14+ST_NAMEMAX+12
	IFNE	AutoExit
	IFNE	StTest
	CNOP	0,4
	IFEQ	NO_CD|NO_ARCADE
StTestBuf:	DS.B	ST_BUFARC	; (test builds) a state of any game
	ELSE
StTestBuf:	DS.B	ST_BUFCD
	ENDC
	IFNE	StSum
StSums:		DS.L	STSUMMAX
	ENDC
	ENDC
	ENDC
	IFNE	StDiag
StDgLog:	DS.B	8192
StDgLogEnd:
	ENDC
	IFNE	StMenu
StMLog:		DS.B	4096
StMLogEnd:
	ENDC
