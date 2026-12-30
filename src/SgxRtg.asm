; SgxRtg.asm: a SuperGrafx's picture (in RTG.asm's section, NO_SGX=0). RtgFrameS is RtgFrame with a second VDC: each VDC's
; line is made as a PC Engine's (0 = transparent, $001-$0FF background, $101-$1FF sprite, $100 border), then the VPC's rule
; picks one pixel of the two. From there RTG and the AGA colours both go on as ever.
	RTGFRMAC S

	RTGCRLOG 2

	RTGVDC	2

; VDC2's written VRAM (as RtgFrame does for TabRedef), which is then clean.
SgxDirty:
	RTGDIRTY 2
.trd:	LEA	TabRedef2,A0
	MOVE.W	#2048/4-1,D0
.c:	CLR.L	(A0)+
	DBF	D0,.c
	RTS

; VDC2's frame values, its sprites and logs, and the VPC's log.
SgxTop:
	RTGBAT	2
	RTGCRTOP 2
	BSR	RtgSprList2
	RTGSCRTOP 2
	LEA	VpcList,A0
	MOVE.L	A0,VpcP
	MOVE.W	VpcN,D0
	MOVE.W	#$7FFF,(A0,D0.W*8)	; end mark
	MOVE.L	VpcStart,VpcCur
	MOVE.W	VpcStart+4,VpcCur+4
	ST	VpcNew
	RTS
SgxDone:
	RTS

; Line RtgY of VDC2 into RtgLineB2; SgxBord2 set: all border.
SgxLn2:
	SF	SgxBord2
	MOVE.W	RtgY,D7
	SUB.W	RtgVoff2,D7
	RTGLINE	S,2
.out:	RTS

; VDC1's line is in RtgLineB: what the VPC makes of it and VDC2's.
SgxOut:
	MOVE.W	RtgY,D7
	SUB.W	RtgVoff,D7
	MOVE.L	VpcP,A0			; VPC writes made before this line
.l:	MOVE.W	(A0),D0
	CMP.W	D7,D0
	BGE.S	.l1
	MOVE.L	2(A0),VpcCur
	MOVE.W	6(A0),VpcCur+4
	ST	VpcNew
	ADDQ.L	#8,A0
	BRA.S	.l
.l1:	MOVE.L	A0,VpcP
	MOVE.W	RtgW,D0
	CMP.W	VpcZW,D0
	BNE.S	.z
	TST.B	VpcNew
	BEQ.S	.zok
.z:	BSR	SgxZones
.zok:	BTST	#1,VpcAny		; VDC2 shown anywhere on the line?
	BEQ.S	.no2
	BSR	SgxLn2
.no2:	MOVEQ	#0,D0
	LEA	VpcZ,A3			; the zones: end pixel, rule
.zl:	MOVE.W	(A3)+,D1
	MOVE.W	(A3)+,D2
	CMP.W	D0,D1
	BLE.S	.zn
	MOVEM.L	D1/A3,-(SP)
	BSR	SgxMix
	MOVEM.L	(SP)+,D0/A3
.zn:	CMP.W	RtgW,D0
	BLT.S	.zl
	RTS

; VpcZ: up to three zones of a line from VpcCur, for a line RtgW wide. Both windows start left of the picture: a window of
; width W covers the dots 0..W counted from the horizontal sync, and pixel 0 is dot S + 8 x (HDS + 1) + 31, S = 18 at 7 MHz,
; else 10 (turbo-tests). So the first pixel outside is W + 1 - that: W - 64 for the usual 256.
SgxZones:
	SF	VpcNew
	MOVE.W	RtgW,D0
	MOVE.W	D0,VpcZW
	IFEQ	NO_DOTMIX
	MOVE.B	RtgHTCur+4,D3
	MOVE.B	RtgHTCur,D2
	ELSE
	MOVEQ	#0,D3
	MOVE.B	VDP_Regs+(10*2),D2
	ENDC
	AND.W	#$7F,D2
	ADDQ.W	#1,D2
	LSL.W	#3,D2
	ADD.W	#10+30,D2
	AND.B	#3,D3
	CMP.B	#1,D3
	BNE.S	.s
	ADDQ.W	#8,D2
.s:	MOVEQ	#0,D4
	MOVE.B	VpcCur+3,D4		; window 1
	LSL.W	#8,D4
	MOVE.B	VpcCur+2,D4
	SUB.W	D2,D4
	MOVEQ	#0,D5
	MOVE.B	VpcCur+5,D5		; window 2
	LSL.W	#8,D5
	MOVE.B	VpcCur+4,D5
	SUB.W	D2,D5
	MOVEQ	#0,D1
	MOVE.B	VpcCur+1,D1
	AND.W	#$0F,D1			; the middle zone: window 1 only,
	CMP.W	D5,D4
	BGE.S	.o
	EXG	D4,D5
	MOVEQ	#0,D1
	MOVE.B	VpcCur,D1
	LSR.W	#4,D1			; or window 2 only
.o:	BSR.S	.clip			; D5 = the narrower, D4 = the wider
	EXG	D4,D5
	BSR.S	.clip
	LEA	VpcZ,A0
	MOVEQ	#0,D3			; the rules in use
	MOVEQ	#0,D6
	TST.W	D4
	BEQ.S	.a0
	MOVE.B	VpcCur,D6
	AND.W	#$0F,D6			; both windows
	OR.W	D6,D3
.a0:	MOVE.W	D4,(A0)+
	MOVE.W	D6,(A0)+
	CMP.W	D4,D5
	BLE.S	.b0
	OR.W	D1,D3
.b0:	MOVE.W	D5,(A0)+
	MOVE.W	D1,(A0)+
	MOVEQ	#0,D6
	MOVE.B	VpcCur+1,D6
	LSR.W	#4,D6			; neither
	CMP.W	D0,D5
	BGE.S	.c0
	OR.W	D6,D3
.c0:	MOVE.W	D0,(A0)+
	MOVE.W	D6,(A0)+
	MOVE.B	D3,VpcAny
	RTS
.clip:	TST.W	D5
	BPL.S	.c1
	MOVEQ	#0,D5
.c1:	CMP.W	D0,D5
	BLE.S	.c2
	MOVE.W	D0,D5
.c2:	RTS

; SgxMix: pixels D0..D1-1 by rule D2 (bit 0 = VDC1 shown, bit 1 = VDC2, bits 2-3 = mode), into RtgLineB.
; Both shown: VDC1's pixel, or VDC2's where VDC1 has none; mode 1: VDC2's sprite over VDC1's background;
; mode 2: VDC2's background over VDC1's sprite. A border ($100) counts as nothing there.
SgxMix:
	LEA	RtgLineB+32,A0
	LEA	RtgLineB2+32,A1
	ADD.W	D0,A0
	ADD.W	D0,A0
	ADD.W	D0,A1
	ADD.W	D0,A1
	SUB.W	D0,D1			; pixels
	MOVE.W	D2,D3
	AND.W	#3,D3
	BEQ	.none
	SUBQ.W	#1,D3
	BEQ	.x			; VDC1 alone
	SUBQ.W	#1,D3
	BEQ	.two
	TST.B	SgxBord
	BNE	.two
	MOVE.L	#$7FFF7FFF,D4
	MOVE.L	#$01000100,D5
	LSR.W	#2,D2
	TST.B	SgxBord2
	BNE.S	.m0			; VDC2's border: neither sprite nor background
	CMP.W	#1,D2
	BEQ.S	.m1
	CMP.W	#2,D2
	BEQ	.m2
.m0:					; modes 0 and 3
	BTST	#0,D1
	BEQ.S	.m0e
	TST.W	(A0)+
	BNE.S	.m0o
	MOVE.W	(A1),-2(A0)
.m0o:	ADDQ.L	#2,A1
.m0e:	LSR.W	#1,D1
	BRA.S	.m0t
.m0l:	MOVE.L	(A0),D0
	MOVE.L	D0,D2
	ADD.L	D4,D2			; bit 15 (31): not 0
	LSR.L	#7,D2
	AND.L	D5,D2			; bit 8 (24): VDC1 shows
	MOVE.L	D2,D3
	ADD.L	D2,D2
	LSR.L	#8,D3
	SUB.L	D3,D2			; $1FF there, else 0
	NOT.L	D2
	AND.L	(A1)+,D2
	OR.L	D2,D0			; (VDC1's pixel is 0 where VDC2's comes in)
	MOVE.L	D0,(A0)+
.m0t:	DBF	D1,.m0l
	RTS
.m1:	BTST	#0,D1
	BEQ.S	.m1e
	MOVE.W	(A0),D0
	MOVE.W	(A1)+,D3
	TST.W	D0
	BEQ.S	.m1c
	BTST	#8,D0
	BNE.S	.m1o
	BTST	#8,D3
	BEQ.S	.m1o
.m1c:	MOVE.W	D3,(A0)
.m1o:	ADDQ.L	#2,A0
.m1e:	LSR.W	#1,D1
	BRA.S	.m1t
.m1l:	MOVE.L	(A0),D0
	MOVE.L	(A1)+,D6
	MOVE.L	D0,D2
	ADD.L	D4,D2			; bit 15 (31): VDC1 has something there
	LSR.L	#7,D2
	MOVE.L	D6,D3
	NOT.L	D3
	OR.L	D0,D3			; bit 8: VDC1's sprite, or no sprite of VDC2's
	AND.L	D3,D2
	AND.L	D5,D2			; bit 8: VDC1 shows
	MOVE.L	D2,D3
	ADD.L	D2,D2
	LSR.L	#8,D3
	SUB.L	D3,D2
	EOR.L	D6,D0
	AND.L	D2,D0
	EOR.L	D6,D0
	MOVE.L	D0,(A0)+
.m1t:	DBF	D1,.m1l
	RTS
.m2:	BRA.S	.m2t
.m2l:	MOVE.W	(A0)+,D0
	MOVE.W	(A1)+,D3
	TST.W	D0
	BEQ.S	.m2c
	BTST	#8,D0
	BEQ.S	.m2t			; VDC1's background
	TST.W	D3
	BEQ.S	.m2t
	BTST	#8,D3
	BNE.S	.m2t
.m2c:	MOVE.W	D3,-2(A0)
.m2t:	DBF	D1,.m2l
	RTS
.two:	BRA.S	.twt			; VDC2 alone
.twl:	MOVE.W	(A1)+,(A0)+
.twt:	DBF	D1,.twl
	RTS
.none:	BRA.S	.nnt			; neither: entry 0, the border as well
.nnl:	CLR.W	(A0)+
.nnt:	DBF	D1,.nnl
.x:	RTS

SgxBord:	DC.B	0		; VDC1's line is all border
SgxBord2:	DC.B	0
VpcAny:		DC.B	0		; the rules in use on the line, OR'd
VpcNew:		DC.B	0		; VpcCur changed
VpcCur:		DC.B	0,0,0,0,0,0	; the VPC's registers for the line being drawn
VpcStart:	DC.B	$11,$11,0,0,0,0	; at line 0
VpcZ:		DS.W	3*2
VpcZW:		DC.W	0
VpcP:		DC.L	0
RtgTCache2P:	DC.L	0
RtgSCache2P:	DC.L	0
RtgScrP2:	DC.L	0
RtgCRP2:	DC.L	0
RtgScrDef2:	DS.W	4
RtgVdw2:	DC.W	0
RtgVoff2:	DC.W	0
RtgA2:		DC.W	0
RtgNSpr2:	DC.W	0
RtgSLo2:	DC.W	0
RtgSHi2:	DC.W	0
RtgBatXM2:	DC.W	0
RtgBatYM2:	DC.W	0
RtgBatCM2:	DC.W	0
RtgBatS2:	DC.W	0
RtgCRN2:	DC.W	0
RtgCR2:		DC.B	0
RtgCRStart2:	DC.B	0
	EVEN

	SECTION	SgxBss,BSS
	CNOP	0,8
SgxBssTop:				; (SgxInit clears it all)
VRAM2:		DS.B	64*1024
TabRedef2:	DS.B	2048
SgxRam:		DS.B	3*8*1024
VDP_Regs2:	DS.W	256
SpriteCoor2:	DS.B	64*8
SatShown2:	DS.B	64*8
RtgTValid2:	DS.B	2048
RtgSValid2:	DS.B	512
SgxOv1:		DS.B	OVLINES
SgxOv2:		DS.B	OVLINES
	CNOP	0,4
RtgLineB2:	DS.W	16+RTGMW+16
RtgSprLn2:	DS.W	32+RTGMW+64
RtgSprT2:	DS.B	64*16
RtgCRList2:	DS.L	RTGCRMAX+1
VpcList:	DS.W	4*(VPCMAX+1)	; (line, registers $08-$0D) of this frame's VPC writes
ScrollBufA2:	DS.W	320*3
ScrollBufB2:	DS.W	320*3
	CNOP	0,4
SgxBssEnd:
