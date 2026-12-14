; AHI.asm: the RTG AHI program's sound (AHI=1). CD and Arcade Card games on the RTG display
; play their mix through AHI instead of Paula: the ahi-framework module in src/ahi (sndahi.s,
; sndmode.s, sndthaw.s; src/SndOut.asm is its sndout.s). The OS is let in while they play
; (sndthaw.s's T-pre: INTEN, EXTER and SOFTINT on, the main loop's frame wait as the window).
; HuCards too (step 2b, NO_AHIHU=0): Main.asm then sends them through the mix. The AGA display and
; a mode that won't open stay on Paula, as the other programs.
;
; The order (DESIGN.md of ahi-framework, "Wiring it into an emulator"):
;   AhiRunOpen   EmulatorStart, OS alive, before CongelaAMIGA: ahi.device, the mode, SaOpen
;   AhiStart     PSGMix's first frame (MixStart), frozen: the frame measured, SaStart, StThaw
;   SaPoll       the main loop, after the frame wait (BUC), while AhiPlay
;   MixOutFrame  PSGMixFrame: SaFrame, or SndFrame; AHI giving up -> Paula from then on
;   MixOutPut    PSGMixFrame: SaPut, or SndPut
;   AhiStop      MixStop (DescongelaAMIGA's start, still thawed): SaStop, StFreeze
;   AhiRunClose  the end of DescongelaAMIGA, OS alive: SaClose, ahi.device closed
;
; The mode: ToolType / CLI word AHIMODE=AUTO | $ID | 0xID (AHI Prefs' default without it),
; AHIMODE=OFF for Paula. The mix runs at the rate AHI gives (48000 asked): MixKRun and the Soft
; and Warm tones' filters follow it, everything else in PSGMix.asm counts in MixN. Warm on Paula
; is the A1200's own audio filter; HDMI has none, so while AHI plays MixWarm makes it.

AHI_RATE	= 48000
AHI_FRAMECC	= 59833		; a 263-line frame in colour clocks until AhiStart measures it

	SECTION	AhiCode,CODE

; OS alive, EmulatorStart after RtgPlayOpen. Keeps all registers.
AhiRunOpen:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	SF	AhiOn
	SF	AhiPlay
	SF	AhiGone
	ST	AhiRan
	MOVE.B	#AHI_N_HUCARD,AhiNote
	IFEQ	AhiHu
	TST.B	CdOn
	BEQ	.x			; HuCards: Paula's voices (NO_AHIHU=1)
	ENDC
	IFEQ	AhiOpt
	MOVE.B	#AHI_N_AGA,AhiNote
	TST.B	RtgOn
	BEQ	.x			; the AGA display: Paula
	ENDC
	MOVE.B	#AHI_N_OFF,AhiNote
	TST.B	AhiOff
	BNE	.x			; AHIMODE=OFF
	IFNE	AhiOpt
	MOVE.B	#AHI_N_PAULA,AhiNote
	BSR	AhiWanted
	BEQ	.x			; Sound output Paula (the default)
	IFEQ	AHI_AGA
	MOVE.B	#AHI_N_AGA,AhiNote
	TST.B	RtgOn
	BEQ	.x			; the AGA display: Paula (AHI_AGA=0)
	ENDC
	ENDC
	MOVE.B	#AHI_N_NODEV,AhiNote
	JSR	SaLib
	TST.L	D0
	BEQ	.x			; no ahi.device
	MOVE.L	AhiWordK,D0
	MOVE.L	AhiWordId,D1
	IFNE	AhiOpt
	MOVE.L	DirPrefs+$124,D2	; the Sound menu's AHI mode (0 = AHI Prefs' default)
	ELSE
	MOVEQ	#0,D2			; no prefs ID
	ENDC
	JSR	SmResolve
	MOVE.B	#AHI_N_PDRV,AhiNote
	BSR	AhiPaulaDrv
	BNE.S	.pd			; AHI's Paula driver: Paula, played directly
	LEA	AhiCfg,A0
	MOVE.L	D0,SA_MODE(A0)
	MOVE.L	#AHI_RATE,SA_RATE(A0)
	MOVE.L	#3546895,SA_EFREQ(A0)	; colour clocks, as SndOut.asm counts the frame
	MOVE.L	#AHI_FRAMECC,SA_FRAMET(A0)
	JSR	SaOpen
	MOVE.B	D1,AhiErr
	TST.L	D0
	BEQ.S	.no
	MOVE.L	D0,AhiRate
	ST	AhiOn
	IFNE	AHI_GAPLOG
	JSR	AhiTod
	MOVE.W	D0,AhiGapO		; (test) the line count now: the driver's DMA has just started
	ENDC
	MOVE.B	#AHI_N_AHI,AhiNote
	LEA	AhiTitleBuf,A0		; (scratch here) the mode AHI really opened: AUTO is only "the default"
	JSR	SaStats
	MOVE.L	AhiTitleBuf+SAS_MODE,D0	; "AHI: <mode name>" for the note
	LEA	AhiLabel,A0
	JSR	SmLabel
	BRA.S	.x
.no:	JSR	SaUnlib			; the mode won't open (or a single-client driver is busy): Paula
	MOVE.B	#AHI_N_FAIL,AhiNote
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
.pd:	JSR	SaUnlib
	BRA.S	.x

; AhiPaulaDrv (OS alive, SaLib done): D0 = the mode SmResolve gave (0 = AHI's default, the Music
; unit's mode in ENV:Sys/ahi.prefs). -> NE when that mode's driver is AHI's own Paula driver
; (AHIDB_Driver "paula"). It plays through Paula on Paula's interrupts, which the takeover turns
; off, so play stalled with no way back to the menu (A1200 and WinUAE, 14 Dec 2026); and it is
; the same chip the emulator plays directly. Keeps all registers but the flags.
AhiPaulaDrv:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	MOVE.L	D0,D2
	BNE.S	.q
	BSR	AhiPrefsMode
	TST.L	D2
	BEQ.S	.no
.q:	MOVE.L	SaAhi,D0
	BEQ.S	.no
	MOVE.L	D0,A6
	CLR.B	AhiDrvBuf
	MOVE.L	D2,D0
	SUB.L	A2,A2
	LEA	AhiDrvTags,A1
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	LEA	AhiDrvBuf,A0
	LEA	AhiPaulaNom(PC),A1
.c:	MOVE.B	(A1)+,D1
	BEQ.S	.end
	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case (letters and digits)
	CMP.B	D1,D0
	BEQ.S	.c
.no:	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	MOVE	#4,CCR			; Z
	RTS
.end:	TST.B	(A0)			; "paula" and nothing more
	BNE.S	.no
	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	MOVE	#0,CCR
	RTS
AhiPaulaNom:	DC.B	"paula",0
	EVEN

; AhiNextPaula (OS alive, the menu): NE when the mode the next game asks for (the word AHIMODE=,
; else the Sound menu's) is AHI's Paula driver. Opens ahi.device for the look and closes it again;
; if it is already open (never in the menu), Z. Keeps all registers.
AhiNextPaula:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	MOVEQ	#0,D3
	TST.L	SaAhi
	BNE.S	.x
	JSR	SaLib
	TST.L	D0
	BEQ.S	.x
	MOVE.L	AhiWordK,D0
	MOVE.L	AhiWordId,D1
	MOVE.L	DirPrefs+$124,D2
	JSR	SmResolve
	BSR	AhiPaulaDrv
	SNE	D3
	JSR	SaUnlib
.x:	TST.B	D3
	MOVEM.L	(SP)+,D0-D3/A0-A2/A6	; (MOVEM keeps the flags)
	RTS

; OS alive, the end of DescongelaAMIGA. Keeps all registers.
AhiRunClose:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	TST.B	AhiOn
	BEQ.S	.t
	SF	AhiOn
	SF	AhiPlay
	JSR	SaClose
	JSR	SaUnlib
.t:	BSR.S	AhiTitle		; the run's sound in the menu's screen title
	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

; OS alive: the menu window's screen title says what the last run played on (before any run:
; what this program does). Uses D0-D1/A0-A2/A6.
AhiTitle:
	MOVE.L	MainMenuWnd,D0
	BEQ	.x
	LEA	AhiTitleBuf,A1
	LEA	AhiNoteFirst,A0
	IFNE	AhiOpt
	TST.B	AhiRan
	BNE.S	.r
	LEA	AhiNt7,A0		; before a game (or after a pick): the choice
	BSR	AhiWanted
	BEQ.S	.c
	LEA	AhiNtP,A0
	BSR	AhiNextPaula
	BNE.S	.c			; AHI's Paula driver: Paula, said before the game too
	IFEQ	AHI_AGA
	LEA	AhiNt1,A0		; AHI chosen, the AGA display: Paula
	ELSE
	LEA	AhiNt8,A0		; AHI chosen, the AGA display: as RTG (AhiAgaWarn's requester warns for Emu68 HDMI)
	ENDC
	TST.B	RtgWant
	BEQ.S	.c
	LEA	AhiNt8,A0
	BRA.S	.c
.r:
	ELSE
	TST.B	AhiRan
	BEQ.S	.c
	ENDC
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	MOVE.L	(AhiNoteT,PC,D0.W*4),A0
	CMP.B	#AHI_N_AHI,D0
	BNE.S	.c
.s:	MOVE.B	(A0)+,(A1)+		; "Sound: " and the mode's label
	BNE.S	.s
	SUBQ.L	#1,A1
	LEA	AhiLabel,A0
.c:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c
	MOVE.L	MainMenuWnd,A0
	MOVE.L	#-1,A1			; the window title as it is
	LEA	AhiTitleBuf,A2
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
.x:	RTS

AhiNoteT:	DC.L	AhiNt0,AhiNt1,AhiNt2,AhiNt3,AhiNt4,AhiNt5,AhiNt6,AhiNt7,AhiNtP

; MixStart (PSGMix's first frame), frozen, AhiOn: the frame as SndStart measures it, the
; mix's rate constants, SaStart, then the thaw. Uses D0-D2/A0-A1.
AhiStart:
	IFEQ	NO_NTSCRATE
	TST.B	BeamExact
	BEQ.S	.ms
	MOVE.W	BeamLines,D0		; BeamSet's programmed frame
	MULU.W	#BeamCC,D0
	BRA.S	.fr
.ms:
	ENDC
	JSR	SndMeasure		; 263 or 313 lines
	MOVE.L	#71051,D1		; 313 x 227
	CMP.W	#287,D0
	BHI.S	.pal
	MULU.W	#455,D0			; lines x 227.5
	LSR.L	#1,D0
	MOVE.L	D0,D1
.pal:	MOVE.L	D1,D0
.fr:	MOVE.L	D0,AhiFrameCC
	JSR	SaSetFrame
	MOVE.L	AhiRate,D0
	BSR	AhiRateSet
	JSR	SaStart
	IFNE	AHI_GAPLOG
	JSR	AhiTod
	SUB.W	AhiGapT,D0
	MOVE.W	D0,AhiGapT		; (test) lines from the takeover's INTENA clear to this thaw
	ENDC
	MOVE.W	#$0020,D0		; the play mask (VERTB)
	JSR	StThaw
	IFNE	AutoExit
	BSR	AhiDbgThaw
	ENDC
	ST	AhiPlay
	RTS

	IFNE	AHI_GAPLOG
; (test) CIA-B's count of horizontal lines, 16 bits -> D0.w. Uses D0.
AhiTod:	MOVE.L	D1,-(SP)
.r:	MOVE.B	$BFD900,D1
	MOVE.B	$BFD800,D0
	CMP.B	$BFD900,D1
	BNE.S	.r
	LSL.W	#8,D1
	MOVE.B	D0,D1
	MOVE.W	D1,D0
	MOVE.L	(SP)+,D1
	RTS
	ENDC

; D0 = the mix rate: MixKRun (2^22 x the PCE clock / rate) and the Soft tone's 4.5 kHz low-pass.
; Uses D0-D2/A0.
AhiRateSet:
	MOVE.L	D0,D2
	MOVE.L	#3579545>>10,D0		; 3579545 << 22, 64 bits in D0:D1
	MOVE.L	#(3579545&1023)<<22,D1
	DIVU.L	D2,D0:D1
	MOVE.L	D1,MixKRun
	LEA	AhiToneT,A0
.t:	CMP.L	(A0),D2
	BCS.S	.g
	ADDQ.L	#8,A0
	TST.L	(A0)
	BNE.S	.t
	SUBQ.L	#8,A0
.g:	MOVE.W	4(A0),MixTB
	MOVE.W	6(A0),MixTA
	IFEQ	AhiWarmOff
	LEA	AhiWarmT,A0		; Sound tone Warm's filter at this rate, its state cleared
.w:	CMP.L	(A0),D2
	BCS.S	.wg
	LEA	12(A0),A0
	TST.L	(A0)
	BNE.S	.w
	LEA	-12(A0),A0
.wg:	MOVE.W	4(A0),D0
	EXT.L	D0
	MOVE.L	D0,MixWB		; b (a long, for MULS.L)
	MOVE.W	6(A0),MixWA1
	MOVE.W	8(A0),MixWA2
	LEA	MixWarmS,A0
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)
	ENDC
	RTS

	IFEQ	AhiWarmOff
; MixWarm (PSGMixFrame, after the CD audio is added): Sound tone Warm while AHI plays. Paula's
; sound goes through the A1200's own audio filter, which CongelaAMIGA turns on for Warm; HDMI's
; never does, so here it is made: MixBuf's L, R words through a 12 dB an octave Butterworth
; low-pass at 3275 Hz (the A1200's power-light filter, as Arnold's Warm), bilinear at this run's
; rate (AhiWarmT), coefficients x 16384:
;   y = (b * (x + 2 x1 + x2) + a1 * y1 - a2 * y2 + 8192) >> 14, clamped to a word.
; Keeps all registers.
	CNOP	0,4
MixWarm:
	TST.B	AhiPlay
	BEQ.S	.x
	CMP.B	#2,DirPrefs+$1D
	BNE.S	.x
	MOVEM.L	D0-D7/A0/A3,-(SP)
	LEA	MixBuf,A0		; left
	LEA	MixWarmS,A3
	BSR.S	.side
	LEA	MixBuf+2,A0		; right
	LEA	MixWarmS+8,A3
	BSR.S	.side
	MOVEM.L	(SP)+,D0-D7/A0/A3
.x:	RTS
; One side of MixBuf (A0, every other word), its state at A3 (x1, x2, y1, y2).
.side:	MOVEM.W	(A3),D2-D5		; x1, x2, y1, y2
	MOVE.W	MixN,D7
	SUBQ.W	#1,D7
.t:	MOVE.W	(A0),D1			; x
	EXT.L	D1
	MOVE.L	D1,D0
	ADD.L	D2,D0
	ADD.L	D2,D0
	ADD.L	D3,D0			; x + 2 x1 + x2
	MULS.L	MixWB,D0		; b (...)
	MOVE.W	D4,D6
	MULS.W	MixWA1,D6
	ADD.L	D6,D0			; + a1 y1
	MOVE.W	D5,D6
	MULS.W	MixWA2,D6
	SUB.L	D6,D0			; - a2 y2
	ADD.L	#8192,D0
	ASR.L	#8,D0
	ASR.L	#6,D0
	CMP.L	#32767,D0
	BGT.S	.hi
	CMP.L	#-32768,D0
	BLT.S	.lo
.w:	MOVE.L	D2,D3			; x2 = x1
	MOVE.L	D1,D2			; x1 = x
	MOVE.L	D4,D5			; y2 = y1
	MOVE.L	D0,D4			; y1 = y
	MOVE.W	D0,(A0)
	ADDQ.L	#4,A0
	DBF	D7,.t
	MOVEM.W	D2-D5,(A3)
	RTS
.hi:	MOVE.L	#32767,D0
	BRA.S	.w
.lo:	MOVE.L	#-32768,D0
	BRA.S	.w
	ENDC

; Paula's rate again (MixStart, and the fallback). Uses nothing.
AhiRatePaula:
	MOVE.L	#MIXK,MixKRun
	MOVE.W	#6973,MixTB
	MOVE.W	#2437,MixTA
	RTS

; PSGMixFrame's SndFrame. -> D0.w samples. Uses D0-D1/A0-A1.
	CNOP	0,4
MixOutFrame:
	TST.B	AhiPlay
	BEQ.S	.p
	IFNE	AutoExit
	BSR	AhiDbgLast
	ENDC
	JSR	SaFrame
	TST.L	D1
	BPL.S	.x
	BSR.S	AhiFallBack		; AHI gave up (the start watchdog): Paula from here
.p:	JMP	SndFrame
.x:	RTS

; PSGMixFrame's SndPut: A0 = the block, D0.w = samples.
	CNOP	0,4
MixOutPut:
	TST.B	AhiPlay
	BEQ.S	.p
	IFNE	AutoExit
	MOVE.L	D1,-(SP)
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	ADD.L	D1,AhiDbgProd	; (debug) the samples handed to AHI
	MOVE.L	(SP)+,D1
	ENDC
	JMP	SaPut
.p:	JMP	SndPut

; Frozen again, Paula started: MixKRun and the tone at Paula's rate, every channel's step and
; box table made again. MixCfg was opened by MixStart. Uses D0-D1/A0-A1.
AhiFallBack:
	JSR	StFreeze
	SF	AhiPlay
	ST	AhiGone
	MOVE.B	#AHI_N_GONE,AhiNote
	BSR	AhiRatePaula
	LEA	MixF,A0
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	MOVE.L	#-1,MixStale
	MOVE.L	#-1,MixStale+4
	JMP	SndStart

; MixStop, still thawed: the sound off, then frozen. Uses D0-D1/A0-A1.
AhiStop:
	SF	AhiPlay
	JSR	SaStop
	JMP	StFreeze

; ToolType / CLI value of AHIMODE= (A0): OFF, or SmParse's AUTO / $ID / 0xID. OS alive.
AhiModeVal:
	MOVEM.L	D0-D1/A0,-(SP)
	MOVE.B	(A0),D0
	AND.B	#$DF,D0
	CMP.B	#"O",D0
	BNE.S	.p
	MOVE.B	1(A0),D0
	AND.B	#$DF,D0
	CMP.B	#"F",D0
	BNE.S	.p
	ST	AhiOff
	BRA.S	.x
.p:	SF	AhiOff
	JSR	SmParse
	MOVE.L	D0,AhiWordK
	MOVE.L	D1,AhiWordId
.x:	MOVEM.L	(SP)+,D0-D1/A0
	RTS

; CLI: AHIMODE=value anywhere in the arguments (any case). A0 kept.
AhiModeCli:
	MOVEM.L	D0-D1/A0-A2,-(SP)
.s:	TST.B	(A0)
	BEQ.S	.x
	MOVE.L	A0,A1
	LEA	AhiModeNom,A2
.c:	MOVE.B	(A2)+,D1
	BEQ.S	.hit
	MOVE.B	(A1)+,D0
	CMP.B	#97,D0
	BCS.S	.c1
	CMP.B	#122,D0
	BHI.S	.c1
	SUB.B	#32,D0
.c1:	CMP.B	D1,D0
	BEQ.S	.c
	ADDQ.L	#1,A0
	BRA.S	.s
.hit:	CMP.B	#"=",(A1)+
	BNE.S	.x
	MOVE.L	A1,A0
	BSR	AhiModeVal
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2
	RTS

	IFNE	AhiOpt
; Is AHI this run's choice? OS alive or not. -> Z clear (NE) = AHI: not AHIMODE=OFF, and either the
; word AHIMODE=AUTO / an ID, or the Sound menu's Output: AHI (prefs $128). Keeps all registers.
AhiWanted:
	TST.B	AhiOff
	BNE.S	.no
	CMP.L	#SM_BAD,AhiWordK
	BNE.S	.yes
	TST.B	DirPrefs+$128
	RTS
.no:	MOVE	#4,CCR			; Z
	RTS
.yes:	MOVE	#0,CCR
	RTS

; OS alive: is there an ahi.device? -> NE = yes. Keeps all registers. Only looks (loaded, or
; DEVS:ahi.device there): opening it here started AHI's driver at the menu, and a setup whose AHI
; prefs name a missing driver showed a requester even on Paula.
AhiHave:
	MOVEM.L	D0-D2/A0-A1/A6,-(SP)
	MOVE.L	4.W,A6
	JSR	-132(A6)		; Forbid
	LEA	350(A6),A0		; ExecBase->DeviceList
	LEA	AhiDevNom(PC),A1
	JSR	-276(A6)		; FindName
	MOVE.L	D0,D2
	JSR	-138(A6)		; Permit
	TST.L	D2
	BNE.S	.x
	MOVE.L	_DosBase,A6
	MOVE.L	#AhiDevPath,D1
	MOVEQ	#-2,D2			; ACCESS_READ
	JSR	-84(A6)			; Lock
	MOVE.L	D0,D2
	BEQ.S	.x
	MOVE.L	D0,D1
	JSR	-90(A6)			; UnLock
.x:	TST.L	D2
	MOVEM.L	(SP)+,D0-D2/A0-A1/A6
	RTS
AhiDevPath:	DC.B	"DEVS:"
AhiDevNom:	DC.B	"ahi.device",0
	EVEN

; The Sound menu (OS alive): Output: Paula / AHI (Intuition moves the tick), prefs $128, from the
; next game (a CD game's 44.1 kHz from the next Insert). The screen title says the choice.
OutPick0:
	CLR.B	DirPrefs+$128
	BRA.S	OutPickT
OutPick1:
	MOVE.B	#1,DirPrefs+$128
	IFNE	AHI_AGA
	BSR	AhiAgaWarn
	ENDC
OutPickT:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	SF	AhiRan
	BSR	AhiTitle
	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

; AhiGrey (MenuIndent, so after every LayoutMenus): A0 = the menu strip. Output: AHI and AHI mode...
; enabled only with an ahi.device and (AHI_AGA=0) the RTG display chosen. Keeps all registers.
AhiGrey:
	MOVEM.L	D0-D2/A0-A2,-(SP)
	MOVEQ	#0,D2			; D2 = 0 greyed, 1 enabled
	IFEQ	AHI_AGA
	TST.B	RtgWant
	BEQ.S	.g
	ENDC
	BSR	AhiHave
	SNE	D2
.g:
.menu:	MOVE.L	A0,D0
	BEQ.S	.x
	MOVE.L	18(A0),A1		; mu_FirstItem
.item:	MOVE.L	A1,D0
	BEQ.S	.next
	BTST	#1,13(A1)		; ITEMTEXT
	BEQ.S	.ni
	MOVE.L	18(A1),D0		; mi_ItemFill
	BEQ.S	.ni
	MOVE.L	D0,A2
	MOVE.L	12(A2),D0		; it_IText
	CMP.L	#MainMenuMNameOut1,D0
	BEQ.S	.set
	CMP.L	#MainMenuMNameAhiM,D0
	BNE.S	.ni
.set:	BCLR	#4,13(A1)		; ITEMENABLED
	TST.B	D2
	BEQ.S	.ni
	BSET	#4,13(A1)
.ni:	MOVE.L	(A1),A1			; mi_NextItem
	BRA.S	.item
.next:	MOVE.L	(A0),A0			; mu_NextMenu
	BRA.S	.menu
.x:	MOVEM.L	(SP)+,D0-D2/A0-A2
	RTS

	IFNE	AHI_AGA
; AhiAgaWarn (Output: AHI or a mode picked, OS alive, ahi.device not open): on the AGA display, when
; the mode in use is Emu68 HDMI's, a requester says AHI is only heard there when the AGA picture goes
; out through the PiStorm's HDMI, and is untested (the same words as AmiMasterGear, AmiGameBoy,
; Arnold and AmiMSX). Other drivers (WinUAE, sound cards) play on AGA as normal. Keeps all registers.
AhiAgaWarn:
	TST.B	RtgWant
	BNE.S	.x
	MOVEM.L	D0-D3/A0-A3/A6,-(SP)
	BSR	AhiEmuHdmi
	BEQ.S	.n
	MOVE.L	MainMenuWnd,A0
	LEA	AhiWarnES,A1
	SUB.L	A2,A2
	SUB.L	A3,A3
	MOVE.L	_IntuitionBase,A6
	JSR	-588(A6)		; EasyRequestArgs
.n:	MOVEM.L	(SP)+,D0-D3/A0-A3/A6
.x:	RTS

; AhiEmuHdmi (OS alive, ahi.device not open): is the mode the next game asks for Emu68 HDMI's?
; The word AHIMODE=<id> wins, then the Sound menu's mode; 0 (AHI's default) is the Music unit's
; mode in ENV:Sys/ahi.prefs (AHI_DEFAULT_ID is only for AHI_AllocAudioA). AHIDB_Driver is
; compared with "emu68hdmi". -> NE = yes. Uses D0-D3/A0-A2/A6.
AhiEmuHdmi:
	MOVE.L	DirPrefs+$124,D2
	MOVE.L	AhiWordK,D0
	CMP.L	#SM_AUTO,D0
	BNE.S	.w
	MOVEQ	#0,D2
.w:	CMP.L	#SM_ID,D0
	BNE.S	.p
	MOVE.L	AhiWordId,D2
.p:	TST.L	D2
	BNE.S	.q
	BSR	AhiPrefsMode
	TST.L	D2
	BEQ.S	.no
.q:	JSR	SaLib
	TST.L	D0
	BEQ.S	.no
	MOVE.L	D0,A6
	CLR.B	AhiDrvBuf
	MOVE.L	D2,D0
	SUB.L	A2,A2
	LEA	AhiDrvTags,A1
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	JSR	SaUnlib
	LEA	AhiDrvBuf,A0
	LEA	AhiEmuNom(PC),A1
.c:	MOVE.B	(A1)+,D1
	BEQ.S	.yes
	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case (letters and digits)
	CMP.B	D1,D0
	BEQ.S	.c
.no:	MOVE	#4,CCR			; Z
	RTS
.yes:	MOVE	#0,CCR
	RTS
AhiEmuNom:	DC.B	"emu68hdmi",0
	EVEN

; AhiPrefsMode: D2 = the Music unit's (AHI_NO_UNIT, 255) audio mode in ENV:Sys/ahi.prefs (IFF PREF,
; AHIU chunks: unit byte, pad, channels word, mode long), 0 when there's none. Uses D0-D3/A0-A1/A6.
AhiPrefsMode:
	MOVEQ	#0,D2
	MOVE.L	_DosBase,A6
	MOVE.L	#AhiPrefsNom,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)			; Open
	MOVEQ	#0,D2
	MOVE.L	D0,D3
	BEQ	.x
	MOVE.L	D3,D1
	MOVE.L	#AhiPrefsBuf,D2
	MOVE.L	#AHI_PREFSZ,D3
	MOVE.L	D1,-(SP)
	JSR	-42(A6)			; Read
	MOVE.L	(SP)+,D1
	MOVE.L	D0,-(SP)
	JSR	-36(A6)			; Close
	MOVE.L	(SP)+,D3		; D3 = the bytes read
	MOVEQ	#0,D2
	LEA	AhiPrefsBuf,A0
	CMP.L	#12,D3
	BLT.S	.x
	CMP.L	#"FORM",(A0)
	BNE.S	.x
	CMP.L	#"PREF",8(A0)
	BNE.S	.x
	LEA	12(A0),A1
	ADD.L	D3,A0			; A0 = the end
.ck:	LEA	8(A1),A1
	CMP.L	A0,A1
	BHI.S	.x
	MOVE.L	-4(A1),D0		; the chunk's size
	CMP.L	#"AHIU",-8(A1)
	BNE.S	.nx
	CMP.L	#8,D0
	BLT.S	.nx
	LEA	8(A1),A6
	CMP.L	A0,A6
	BHI.S	.x
	CMP.B	#255,(A1)		; ahiup_Unit: the Music unit
	BNE.S	.nx
	MOVE.L	4(A1),D2		; ahiup_AudioMode
	BRA.S	.x
.nx:	ADDQ.L	#1,D0
	BCLR	#0,D0
	ADD.L	D0,A1
	BRA.S	.ck
.x:	RTS
	ENDC

; AhiDisp: the Display gadget changed (OS alive, the menu window open): the AHI items greyed or not on
; the live strip, and the title says what the next game plays on. Keeps all registers.
AhiDisp:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.x
	MOVE.L	MainMenuMenus,D0
	BEQ.S	.t
	MOVE.L	_IntuitionBase,A6
	MOVE.L	MainMenuWnd,A0
	JSR	-54(A6)			; ClearMenuStrip
	MOVE.L	MainMenuMenus,A0
	BSR	AhiGrey
	MOVE.L	MainMenuWnd,A0
	MOVE.L	MainMenuMenus,A1
	JSR	-702(A6)		; ResetMenuStrip
.t:	SF	AhiRan
	BSR	AhiTitle
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

; AHI mode...: AHI's own mode requester over the menu window; prefs $124, from the next game.
; MenuIndent (after LayoutMenus): A0 = the menu strip. GadTools leaves room for the tick only in
; items that have one, so "AHI mode..." stood out to the left of Output: Paula / AHI. Its text
; gets their left edge. Keeps all registers.
MenuIndent:
	BSR	AhiGrey
	MOVEM.L	D0-D1/A0-A3,-(SP)
	SUB.L	A2,A2			; the AHI mode item's IntuiText
	MOVEQ	#-1,D1			; the Output items' left edge
.menu:	MOVE.L	A0,D0
	BEQ.S	.set
	MOVE.L	18(A0),A1		; mu_FirstItem
.item:	MOVE.L	A1,D0
	BEQ.S	.next
	MOVE.L	18(A1),D0		; mi_ItemFill
	BEQ.S	.ni
	BTST	#1,13(A1)		; ITEMTEXT (text, not an image)
	BEQ.S	.ni
	MOVE.L	D0,A3
	MOVE.L	12(A3),D0		; it_IText
	CMP.L	#MainMenuMNameAhiM,D0
	BNE.S	.o
	MOVE.L	A3,A2
	BRA.S	.ni
.o:	CMP.L	#MainMenuMNameOut0,D0
	BNE.S	.ni
	MOVE.W	4(A3),D1		; it_LeftEdge
.ni:	MOVE.L	(A1),A1			; mi_NextItem
	BRA.S	.item
.next:	MOVE.L	(A0),A0			; mu_NextMenu
	BRA.S	.menu
.set:	MOVE.L	A2,D0
	BEQ.S	.x
	TST.W	D1
	BMI.S	.x
	MOVE.W	D1,4(A2)
.x:	MOVEM.L	(SP)+,D0-D1/A0-A3
	RTS

AhiModePick:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	MOVEQ	#0,D2			; D2 = 1 a mode was picked
	JSR	SaLib
	TST.L	D0
	BEQ.S	.x
	MOVE.L	MainMenuWnd,A0
	SUB.L	A1,A1			; AHI's title
	SUB.L	A2,A2			; the screen's font
	MOVE.L	DirPrefs+$124,D0
	MOVE.L	#AHI_RATE,D1
	JSR	SmPick
	TST.L	D0
	BMI.S	.u			; cancelled
	MOVE.L	D0,DirPrefs+$124
	MOVEQ	#1,D2
.u:	JSR	SaUnlib
	TST.L	D2
	BEQ.S	.x
	SF	AhiRan
	BSR	AhiTitle		; the new mode in the title, not the last game's note
	IFNE	AHI_AGA
	BSR	AhiWanted
	BEQ.S	.x
	BSR	AhiAgaWarn		; (after SaUnlib: it opens ahi.device itself)
	ENDC
.x:	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS
	ENDC

	SECTION	AhiData,DATA
AhiToneT:	DC.L	27000		; rates below: the coefficients beside (b, a of y1; /16384)
		DC.W	7002,2380	; 22050
		DC.L	38000
		DC.W	5261,5862	; 32000
		DC.L	46000
		DC.W	4084,8216	; 44100
		DC.L	72000
		DC.W	3813,8757	; 48000
		DC.L	$7FFFFFFF
		DC.W	2116,12151	; 96000
		DC.L	0
	IFEQ	AhiWarmOff
AhiWarmT:	DC.L	27000		; Sound tone Warm (MixWarm): rates below, b, a1, a2 beside (/16384)
		DC.W	2114,12438,4511,0	; 22050
		DC.L	38000
		DC.W	1149,18415,6627,0	; 32000
		DC.L	46000
		DC.W	664,22202,8476,0	; 44100
		DC.L	72000
		DC.W	573,23033,8940,0	; 48000
		DC.L	$7FFFFFFF
		DC.W	163,27832,12100,0	; 96000
		DC.L	0
	ENDC
AhiModeNom:	DC.B	"AHIMODE",0
	IFNE	AhiOpt&AHI_AGA
	CNOP	0,4
AhiWarnES:	DC.L	20,0,AhiWarnT,AhiWarnB,AhiWarnG	; EasyStruct
AhiWarnT:	DC.B	"AHI on the AGA screen",0
AhiWarnB:	DC.B	"AHI's sound comes out of the PiStorm's HDMI.",10
		DC.B	"On the AGA screen you only hear it if the AGA",10
		DC.B	"picture also goes out through that HDMI",10
		DC.B	"(e.g. a Flamethrower). Not tested yet.",0
AhiWarnG:	DC.B	"OK",0
AhiPrefsNom:	DC.B	"ENV:Sys/ahi.prefs",0
	EVEN
AhiDrvTags:	DC.L	$80008065,AhiDrvBuf	; AHIDB_Driver
		DC.L	$8000007A,32		; AHIDB_BufferLen
		DC.L	0
	ENDC
	IFNE	AhiHu
AhiNoteFirst:	DC.B	"Sound: AHI on the RTG display, Paula on AGA",0
	ELSE
AhiNoteFirst:	DC.B	"Sound: AHI for CD and Arcade Card games on RTG, Paula for HuCards and AGA",0
	ENDC
AhiNt0:		DC.B	"Sound: Paula (HuCards stay on Paula's voices in this version)",0
AhiNt1:		DC.B	"Sound: Paula (AHI plays on the RTG display only)",0
AhiNt2:		DC.B	"Sound: Paula (AHIMODE=OFF)",0
AhiNt3:		DC.B	"Sound: Paula (no ahi.device)",0
AhiNt4:		DC.B	"Sound: Paula (the AHI mode didn't open, or another program has it)",0
AhiNt5:		DC.B	"Sound: ",0
AhiNt6:		DC.B	"Sound: Paula (AHI didn't start, so Paula took over)",0
AhiNt7:		DC.B	"Sound: Paula",0
AhiNt8:		DC.B	"Sound: AHI (Sound menu)",0
AhiNtP:		DC.B	"Sound: Paula (the AHI mode is AHI's Paula driver: Paula plays directly)",0
AhiModeTTNom:	DC.B	"AHIMODE",0
	EVEN
AhiWordK:	DC.L	SM_BAD		; SmParse's kind: no word
AhiWordId:	DC.L	0

; AhiNote: what this run's sound is (the menu's note).
AHI_N_HUCARD	= 0		; a HuCard: Paula's voices
AHI_N_AGA	= 1		; the AGA display: Paula
AHI_N_OFF	= 2		; AHIMODE=OFF
AHI_N_NODEV	= 3		; no ahi.device
AHI_N_FAIL	= 4		; the mode didn't open (AhiErr = SA_E_*)
AHI_N_AHI	= 5		; AHI
AHI_N_GONE	= 6		; AHI gave up in play: Paula
AHI_N_PAULA	= 7		; (AhiOpt) Sound output Paula
AHI_N_PDRV	= 8		; the mode is AHI's Paula driver: Paula directly (AhiPaulaDrv)

	SECTION	AhiBss,BSS
	CNOP	0,4
	IFNE	AhiOpt&AHI_AGA
AHI_PREFSZ	= 1024
AhiPrefsBuf:	DS.B	AHI_PREFSZ
AhiDrvBuf:	DS.B	32
	ENDC
AhiCfg:		DS.B	SA_SIZE
AhiRate:	DS.L	1
AhiFrameCC:	DS.L	1
MixKRun:		DS.L	1		; PSGMix's MIXK at this run's rate
MixTB:		DS.W	1		; the Soft tone's coefficients at this rate
MixTA:		DS.W	1
	IFEQ	AhiWarmOff
MixWB:		DS.L	1		; Sound tone Warm's coefficients at this rate: b (long), a1, a2
MixWA1:		DS.W	1
MixWA2:		DS.W	1
MixWarmS:	DS.W	8		; its state: x1, x2, y1, y2 left, then right
	ENDC
AhiOn:		DS.B	1		; this run opened AHI (SaOpen)
AhiPlay:	DS.B	1		; playing through AHI: SaPoll each frame
AhiGone:	DS.B	1		; AHI gave up in play, Paula took over
AhiOff:		DS.B	1		; AHIMODE=OFF
AhiErr:		DS.B	1		; SaOpen's SA_E_*
AhiNote:	DS.B	1		; AHI_N_*
AhiRan:		DS.B	1		; a game has been started (AhiRunOpen)
	IFNE	AHI_GAPLOG
	CNOP	0,2
AhiGapO:	DS.W	1		; (test) lines from SaOpen's return to the takeover's INTENA clear
AhiGapT:	DS.W	1		; (test) lines from that clear to the thaw
	ENDC
AhiLabel:	DS.B	SM_LABEL	; "AHI: <mode name>" (SmLabel)
	CNOP	0,4
AhiTitleBuf:	DS.B	128		; (also SaStats' scratch in AhiRunOpen)
	IFLT	128-SAS_SIZE
	FAIL	AhiTitleBuf is too small for SaStats
	ENDC

	IFNE	AutoExit
; AutoWriteResult (test builds): the ahi line of the result file. OS alive. Uses D0-D3/A0-A2.
	SECTION	AhiCode,CODE
; AutoExit debug: the OS window as the CPU sees it. dbg0 = INTENAR<<16 | IDNestCnt<<8 | TDNestCnt at
; the thaw, dbg1 = exec's DispCount then; dbg2 = INTENAR<<16 | INTREQR, dbg3 = DispCount at the last
; AHI frame. Uses D0/A0.
AhiDbgThaw:
	LEA	AhiDbg,A0
	BRA.S	AhiDbgW
AhiDbgLast:
	LEA	AhiDbg+8,A0
AhiDbgW:
	MOVE.W	$DFF01C,D0
	SWAP	D0
	MOVE.W	$DFF01E,D0
	CMP.L	#AhiDbg,A0
	BNE.S	.w
	MOVE.L	A1,-(SP)
	MOVE.L	4.W,A1
	MOVE.W	$126(A1),D0		; IDNestCnt, TDNestCnt
	MOVE.L	(SP)+,A1
.w:	MOVE.L	D0,(A0)+
	MOVE.L	A1,-(SP)
	MOVE.L	4.W,A1
	MOVE.L	$11C(A1),(A0)	; DispCount
	MOVE.L	(SP)+,A1
	RTS

AhiStatFill:
	LEA	AhiStOut,A0
	JSR	SaStats
	LEA	AhiStOut+SAS_SIZE,A0	; then this file's own: the note and SaOpen's error
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	IFNE	AHI_GAPLOG
	SWAP	D0
	MOVE.W	AhiGapO,D0
	SWAP	D0
	ENDC
	MOVE.L	D0,(A0)+
	IFNE	AHI_GAPLOG
	MOVEQ	#0,D0
	ENDC
	MOVE.B	AhiErr,D0
	IFNE	AHI_GAPLOG
	SWAP	D0
	MOVE.W	AhiGapT,D0
	SWAP	D0
	ENDC
	MOVE.L	D0,(A0)+
	LEA	AhiDbg,A1
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	AhiFrameCC,(A0)+	; dbg4: the frame AhiStart worked with, colour clocks
	IFEQ	NO_NTSCRATE
	MOVE.B	BeamExact,D0
	LSL.W	#8,D0
	MOVE.B	BeamMode+1,D0
	SWAP	D0
	MOVE.W	BeamLines,D0	; dbg5: BeamExact<<24 | BeamMode<<16 | BeamLines
	ELSE
	MOVEQ	#-1,D0
	ENDC
	MOVE.L	D0,(A0)+
	MOVE.L	AhiStOut+SAS_NOMINAL,(A0)+	; dbg6: the nominal, 16.16
	MOVE.L	AhiDbgProd,(A0)+	; dbg7: samples handed to AHI
	MOVE.L	SaCons,(A0)		; dbg8: samples the driver took
	LEA	AhiStT,A2
.f:	MOVE.L	(A2)+,D1
	BEQ.S	.d
	MOVE.L	D1,A0
	MOVE.L	(A2)+,D1
	LEA	AhiStOut,A1
	MOVE.L	(A1,D1.L),D0
	JSR	AutoHex
	BRA.S	.f
.d:	RTS

	SECTION	AhiData,DATA
AhiStT:		DC.L	AhiStD6,SAS_SIZE+32,AhiStD7,SAS_SIZE+36,AhiStD8,SAS_SIZE+40,AhiStC,SAS_CORR,AhiStD4,SAS_SIZE+24,AhiStD5,SAS_SIZE+28,AhiStD0,SAS_SIZE+8,AhiStD1,SAS_SIZE+12,AhiStD2,SAS_SIZE+16,AhiStD3,SAS_SIZE+20
		DC.L	AhiStN,SAS_SIZE,AhiStE,SAS_SIZE+4,AhiStR,SAS_RATE,AhiStU,SAS_UNDER
		DC.L	AhiStO,SAS_OVER,AhiStH,SAS_HOOKS,AhiStS,SAS_RESTARTS,AhiStG,SAS_GAPMAX
		DC.L	AhiStM,SAS_MODE,AhiStA,SAS_STATE,AhiStF,SAS_FRAMES,AhiStP,SAS_MAXPLAY
		DC.L	AhiStF0,SAS_FILL,AhiStF1,SAS_FILL+4,AhiStF2,SAS_FILL+8,AhiStF3,SAS_FILL+12,0
AhiStTxt:	DC.B	"ahi note=$"
AhiStN:		DC.B	"00000000 err=$"
AhiStE:		DC.B	"00000000 rate=$"
AhiStR:		DC.B	"00000000 under=$"
AhiStU:		DC.B	"00000000 over=$"
AhiStO:		DC.B	"00000000 hooks=$"
AhiStH:		DC.B	"00000000 restarts=$"
AhiStS:		DC.B	"00000000 gapmax=$"
AhiStG:		DC.B	"00000000 mode=$"
AhiStM:		DC.B	"00000000 state=$"
AhiStA:		DC.B	"00000000 frames=$"
AhiStF:		DC.B	"00000000 maxplay=$"
AhiStP:		DC.B	"00000000 fill0=$"
AhiStF0:	DC.B	"00000000 fill1=$"
AhiStF1:	DC.B	"00000000 fill2=$"
AhiStF2:	DC.B	"00000000 fill3=$"
AhiStF3:	DC.B	"00000000 corr=$"
AhiStC:		DC.B	"00000000 dbg0=$"
AhiStD0:	DC.B	"00000000 dbg1=$"
AhiStD1:	DC.B	"00000000 dbg2=$"
AhiStD2:	DC.B	"00000000 dbg3=$"
AhiStD3:	DC.B	"00000000 dbg4=$"
AhiStD4:	DC.B	"00000000 dbg5=$"
AhiStD5:	DC.B	"00000000 nom=$"
AhiStD6:	DC.B	"00000000 prod=$"
AhiStD7:	DC.B	"00000000 cons=$"
AhiStD8:	DC.B	"00000000",10
AhiStEnd:
	EVEN
	SECTION	AhiBss,BSS
	CNOP	0,4
AhiStOut:	DS.B	SAS_SIZE+44
AhiDbgProd:	DS.L	1		; (debug) samples handed to SaPut
AhiDbg:		DS.L	4		; (copied to AhiStOut+SAS_SIZE+8 by AhiStatFill)
	ENDC
