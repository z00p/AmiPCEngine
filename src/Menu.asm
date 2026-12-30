
;	Menu para AmiPCEngine Emulator.
;	Por: Juan Antonio Gómez Gálvez

;    DC.L    $80000093,1			; En MainMenuWIN
;    DC.L    $80080032,6,$00000000		; En MTags0

_SysBase=4


; <=-----------------------=>
	CNOP	0,8
MenuLaunch:
; <=----------------------------------=>
	MOVEQ	#0,D0
	LEA	GadNom(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_GadToolsBase
	BEQ	LibsError
; <=----------------------------------=>
	MOVEQ	#0,D0
	LEA	IntNom(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_IntuitionBase
	BEQ	LibsError
; <=----------------------------------=>
	MOVEQ	#0,D0
	LEA	DosNom(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_DosBase
	BEQ	LibsError
; <=----------------------------------=>
	MOVEQ	#0,D0
	LEA	AslNom(PC),A1
	MOVE.L	4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_AslBase
; <=----------------------------------=>
	MOVEQ	#0,D0
	LEA	XpkNom(PC),A1
	MOVE.L	4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_XpkBase
; <=----------------------------------=>
	MOVEQ	#3,D0
	LEA	StcNom(PC),A1
	MOVE.L	4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_StcBase
	BNE.S	YaStc20
	MOVEQ	#3,D0
	LEA	Stc2Nom(PC),A1
	MOVE.L	4.W,A6
	JSR	-$228(A6)
	MOVE.L	D0,_StcBase
YaStc20:
	IFEQ	ChoosOff
	MOVEQ	#ChooserVer,D0
	LEA	ChoLibNom(PC),A1
	MOVE.L	4.W,A6
	JSR	-$228(A6)		; OpenLibrary: none (OS 3.1) = the cycle gadgets
	MOVE.L	D0,_ChooserBase
	ENDC
; <=-----------------------=>

; <=----------------------------------=>
	CLR.L	MENSWB
	MOVE.L	$4.W,A6
	SUB.L	A1,A1
	JSR	-$126(A6)
	MOVE.L	D0,A2
	TST.L	$AC(A2)
	BNE.S	CLI
	LEA	$5C(A2),A0
	JSR	-$180(A6)
	LEA	$5C(A2),A0
	JSR	-$174(A6)
	MOVE.L	D0,MENSWB
	MOVE.L	D0,A2
	MOVE.L	$24(A2),D0
	BEQ.S	CLI
	MOVE.L	_DosBase,A6
	MOVE.L	D0,A0
	MOVE.L	(A0),D1
	JSR	-$7E(A6)
CLI:
	IFEQ	OcsRtgOff
	BSR	ChipAga			; before RtgStart: no AGA chipset = RTG only
	ENDC
	IFEQ	NO_LUPA
	BSR	LupaArgs		; a game named on the command line or by a project icon
	ENDC
	IFEQ	NO_MENU2
	BSR	LoadPrefs		; before RtgStart: the prefs' Display setting
	ENDC
	IFEQ	NO_RTG
	MOVE.L	MENSWB(PC),A0		; RTG: ToolType or CLI word, the P96 modes
	JSR	RtgStart
	IFEQ	NO_LUPA
	BSR	LupaRtgCheck		; RTG asked for, not there: return code 5
	ENDC
	IFNE	AGC
	JSR	AgcStart		; AGA chunky mode test builds: its buffers (no RTG wanted)
	ENDC
	ENDC
; <=----------------------------------=>

	LEA	DirInfoText(PC),A0
	BSR	Centrar

; <=-----------------------=>

	BSR	Programa
	IFEQ	NO_CD
	JSR	CdFree
	ENDC

; <=-----------------------=>
	MOVE.L	BucCart(PC),D0
	BEQ.S	NoHayCart2
	MOVE.L	DirCart(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; Libera memoria.
	CLR.L	BucCart
NoHayCart2:
; <=-----------------------=>
	TST.L	_AslBase(PC)
	BEQ.S	NoHayAsl2

	MOVE.L	InsReqBase,A0
	MOVE.L	_AslBase,A6
	JSR	-$36(A6)	; FreeAslRequest.
NoHayAsl2:
; <=-----------------------=>
	MOVE.L	$4.W,A6
	TST.L	MENSWB(PC)
	BEQ.S	MENSWBRET
	JSR	-$84(A6)
	MOVE.L	MENSWB(PC),A1
	JSR	-$17A(A6)
MENSWBRET:
	IFEQ	NO_RTG
	JSR	RtgQuit
	ENDC
; <=-----------------------=>

; <=-----------------------=>
LiberaLib:MACRO
	MOVE.L	\1,A1
	TST.L	A1
	BEQ.S	\@LibLib
	MOVE.L	$4.W,A6
	JSR	-$19E(A6)	; Libera Librería.
\@LibLib:
	ENDM

LibsError:
	LiberaLib _DosBase
	LiberaLib _IntuitionBase
	LiberaLib _GadToolsBase
	LiberaLib _AslBase
	LiberaLib _XpkBase
	LiberaLib _StcBase
	IFEQ	ChoosOff
	LiberaLib _ChooserBase
	ENDC
MenuRET:
	IFEQ	NO_LUPA
	MOVE.L	LupaRC,D0		; the return code
	ENDC
	RTS
; <=-----------------------=>

; <=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=>

;*;	DC.L	$80080001,Texto Ventana
;*;	DC.L	$80080002,Screen WND donde aparece el requester.
;*;	DC.L	$80080003,Coor X
;*;	DC.L	$80080004,Coor Y
;*;	DC.L	$80080005,Size X
;*;	DC.L	$80080006,Size Y
;*;	DC.L	$80080009,Directorio
;*;	DC.L	$8008000A,PatrÓn
;*;	DC.L	$80080012,Texto Ok
;*;	DC.L	$80080013,Texto Cancel
;*;	DC.L	$80080014,Patron On=1/Off=0
;*;	DC.L	$8008002F,1	; 1=Modo Directorios.
;*;	DC.L	$8008003C,1	; 1=No muestra los "#?.info"

	CNOP	0,4
InsTags:
	DC.L	$80080002,0
	DC.L	$80080012,tInsert
	DC.L	$80080003,165
	DC.L	$80080004,11
	DC.L	$80080006,196
	DC.L	$8008003C,11		; No muestra los "#?.info"
	DC.L	$80080009,DirPrefs+$20
	DC.L	0,0

	CNOP	0,4
InsLoadTags:
	DC.L	$80080012,tInsert
	DC.L	$80080001,tInsLoad
	DC.L	$8008002C,0		; 0=Modo Load.
	DC.L	0,0


	EVEN
tInsert:DC.B	"Insert",0,0
tInsLoad:DC.B	"Select Cartridge file.",0,0

; <=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=>

; <=-----------------------=>
	CNOP	0,8
DirInfoText:
	DC.L	AboutText0,324
	DC.L	AboutText1,324
	DC.L	AboutText2,324
	DC.L	AboutText3,324
	IFEQ	NO_REL10
	DC.L	AboutTextZ,324
	ENDC
	DC.L	AboutText4,324
	DC.L	AboutText5,324
	DC.L	AboutText6,324
	DC.L	AboutText7,324
	DC.L	AboutText8,324
	DC.L	AboutText9,324
	DC.L	AboutText10,324
	DC.L	0,0,0,0
; <=-----------------------=>

; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		CNOP	0,4
DisBase:	DC.L	0
BucFile:	DC.L	0
InsReqBase:	DC.L	0
XpkFibBase:	DC.L	0
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
DirCart:	DC.L	0
BucCart:	DC.L	0
PagCart:	DC.W	0
Comprimido:	DC.B	0
RawCartSize:	DC.B	0
EsUn060:	DC.B	0,0
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
_GadToolsBase:	DC.L	0
_IntuitionBase:	DC.L	0
_DosBase:	DC.L	0
_AslBase:	DC.L	0
_XpkBase:	DC.L	0
_StcBase:	DC.L	0
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		CNOP	0,8
GadNom:		DC.B	"gadtools.library",0
IntNom:		DC.B	"intuition.library",0
DosNom:		DC.B	"dos.library",0
AslNom:		DC.B	"asl.library",0
XpkNom:		DC.B	"xpkmaster.library",0
StcNom:		DC.B	"stc.library",0
	IFEQ	ChoosOff
ChoLibNom:	DC.B	"gadgets/chooser.gadget",0
	EVEN
_ChooserBase:	DC.L	0
	ENDC
Stc2Nom:	DC.B	"stc020.library",0
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		CNOP	0,8
MENSWB:		DC.L	0
ControlKeys:	DC.W	0
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		CNOP	0,4
FileNom:	DS.B	$208
FileIn:		DS.B	$208		; FileNom of the cartridge that is in (InsFail puts it back)
InsGone:	DC.B	0		; this Insert has let go of the old cartridge or disc
		CNOP	0,4
BuferDsk:	DS.L	8
		CNOP	0,4
Examine:	DS.B	520
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		DS.L	25	; Seguriad

tErNoAsl:	DC.B	"      I need asl.library      ",0
tErNoStc:	DC.B	"I need stc.library for unpack!",0
tErNoCartucho:	DC.B	"   Cartridge not inserted!!   ",0
tErOpenFile:	DC.B	" I cannot open file selected! ",0
tErReadFile:	DC.B	"Error while loading Cartridge!",0
tErNoNESCart:	DC.B	"      Invalid Cartridge!      ",0
tErOutOfMem:	DC.B	"   -=>  Out of memory!  <=-   ",0
	IFNE	NO_MENU2
tErChecksum:	DC.B	" CAUTION:  Checksum is wrong! ",0
	ENDC
tErSavePrefs:	DC.B	"    Preferences not saved!    ",0
	IFEQ	NO_BRAMSAVE
tErSaveBram:	DC.B	"     Game save not written!   ",0
	ENDC
	IFNE	NO_MENU2
tErIDNoCorrecto:DC.B	"CAUTION: Bad GameBoy ID '00C3'",0
tErPila:	DC.B	"   6502's Stack Gets Crazy!   ",0
tErCodiLegal:	DC.B	"  Código ilegal $00 en $0000  ",0
	ELSE
tErPila:	DC.B	"   HuC6280 stack overflow!    ",0
	ENDC
tErNoMapSupp:	DC.B	" This mapper is not supported ",0

; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
		DS.L	10	; Seguriad
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-

	CNOP	0,8
CabFileBuf:	DS.L	4
EngineInfoBuf:	DS.L	4
*************************************************************
		DS.L	25	; Seguriad
*************************************************************
*************************************************************

; ------------------------------------------
; ******************************************
; ------------------------------------------

	CNOP	0,8
Programa:
; ------------------------------------------
	IFNE	NO_MENU2
	BSR	LoadPrefs
	ENDC
	BSR	PonPrefs
; ------------------------------------------
	IFEQ	NO_RTG|NO_RTGFIX
	JSR	RtgMenuScreen		; (P96 menu screen failed: the native one)
	ELSE
	BSR	SetupScreen
	ENDC
; ------------------------------------------

	IFEQ	OcsRtgOff
	BSR	AgaCheck
	ELSE
	BSR	MiraAGA
	ENDC
	TST.L	D0
	IFNE	NO_LUPA
	BEQ	Quitar
	ELSE
	BEQ	LupaNoRun		; return code 20
	ENDC

	BSR	MC68020
	TST.L	D0
	IFNE	NO_LUPA
	BEQ	Quitar
	ELSE
	BEQ	LupaNoRun
	ENDC

;;	BSR	CheckAGA

; ------------------------------------------

; ------------------------------------------
	MOVEM.L	MCeros,D0-D7/A0-A6
	BSR	OpenMainMenuWindow
	IFNE	AHI
	JSR	AhiTitle		; the screen title: what the RTG AHI program's sound does
	ENDC
; ------------------------------------------
	MOVEQ	#0,D0
	MOVEQ	#0,D1
	move.l  Scr,a0
	move.l  40(a0),a1
	move.w  4(a1),D1
	MOVE.L	MainMenuWnd,A0
	MOVE.L	50(A0),A0
	LEA	DatsEnginePic,A1
	MOVE.L	_IntuitionBase,A6
	TallImgJsr
; ------------------------------------------
	BSR	ImpJoyType
; ------------------------------------------
	IFNE	DispTest		; test builds: as if the Display gadget had been set to DispTest-1 (0 AGA, 1 RTG)
	MOVEQ	#DispTest-1,D0
	MOVE.W	#GD_INTER,D1
	BSR	SetCycle
	BSR	DispSel
	ENDC
	IFNE	PadTest			; test builds: port 1 = CD32 pad, port 2 = joypad (both read every frame); 2: KTRL CD32+, CD32 pad
	MOVEQ	#2+(PadTest-1)*2,D0
	MOVE.W	#GD_JoyPort,D1
	BSR	SetCycle
	MOVEQ	#3-(PadTest-1),D0
	MOVE.W	#GD_JoyType,D1
	BSR	SetCycle
	BSR	ImpJoyType
	ENDC
; <=-----------------------=>
	TST.L	_AslBase(PC)
	BEQ.S	NoHayAsl

	IFNE	TestHome
	BSR	TestHomeDir
	ENDC
	MOVEQ	#0,D0
	LEA	InsTags(PC),A0
	MOVE.L	MainMenuWnd,4(A0)
	MOVE.L	_AslBase,A6
	JSR	-$30(A6)	; AllocAslRequest.
	MOVE.L	D0,InsReqBase
NoHayAsl:
; <=-----------------------=>
BucleMenu:
; ------------------------------------------
	LEA	MainMenuPunts,A1
	BSR	Control
	IFEQ	NO_QUITASK
	IFEQ	NO_LUPA
	TST.B	LupaQuit
	BNE.S	QuitAskDone		; ONEGAME: no question, the program quits
	ENDC
	BSR	QuitAsk			; Exit, Project > Quit, the close gadget: Yes / No
	TST.B	QuitYes
	BEQ	BucleMenu
QuitAskDone:
	ENDC
; ------------------------------------------
	BSR	CloseMainMenuWindow
; ------------------------------------------
Quitar:	JSR	CloseDownScreen
	IFEQ	BigOff
	JSR	bm_exit			; the big RTG menu: its font and pictures
	ENDC
; ------------------------------------------=> Quit
	MOVEQ	#0,D0	; Salir Sín Errores

	MOVEQ	#0,D7
	RTS
; ------------------------------------------
; ------------------------------------------
; ------------------------------------------

; <=-----------------------=>
	CNOP	0,8
NeedASL:
	LEA	tErNoAsl(PC),A0
	JMP	ImpError
; <=-----------------------=>

; ------------------------------------------
; ******************************************
; ------------------------------------------

About:
	BSR	DisMouse
	MOVEM.L	MCeros,D0-D7/A0-A6
	BSR	OpenAboutWindow

; TEMPORAL:
	LEA	AboutGadgets+(GD_AboutCont*4),A0
	MOVE.L	AboutWnd,A1
	MOVEQ	#1,D0
	BSR	GadsOnOff


	LEA	AboutPunts,A1
	BSR	Control

	BSR	CloseAboutWindow
	BSR	EnaMouse
	RTS

; ------------------------------------------
; ******************************************
; ------------------------------------------
	IFEQ	NO_QUITASK
; the Quit window: QuitYes set by its Yes gadget (no window: quit, as before)
QuitAsk:
	SF	QuitYes
	BSR	DisMouse
	MOVEM.L	MCeros,D0-D7/A0-A6
	JSR	OpenQuitWindow
	TST.L	QuitWnd
	BEQ.S	.nownd
	LEA	QuitPunts,A1
	BSR	Control
	JSR	CloseQuitWindow
	BSR	EnaMouse
	RTS
.nownd:	ST	QuitYes
	BSR	EnaMouse
	RTS
QuitSi:	ST	QuitYes
	BRA	ControlSalir
QuitYes:	DC.B	0
	EVEN
	ENDC

; ------------------------------------------
; ******************************************
; ------------------------------------------

HelpPage:
	BSR	DisMouse
	MOVEM.L	MCeros,D0-D7/A0-A6
	BSR	OpenHelpPageWindow

	MOVEQ	#20,D0
	MOVEQ	#16,D1
	MOVE.L	#GBTeclado,DirJoyTypePic
	BSR	ImprHelpJoy

	MOVE.L	#264,D0
	MOVEQ	#16,D1
	MOVE.L	#GBCD32,DirJoyTypePic
	BSR	ImprHelpJoy

	MOVEQ	#20,D0
	MOVE.L	#110,D1
	MOVE.L	#GBJoyStick,DirJoyTypePic
	BSR	ImprHelpJoy

	MOVE.L	#264,D0
	MOVE.L	#110,D1
	MOVE.L	#GBJoypad,DirJoyTypePic
	BSR	ImprHelpJoy

	LEA	HelpPagePunts,A1
	BSR	Control

	BSR	CloseHelpPageWindow
	BSR	EnaMouse
	RTS

ImprHelpJoy:
	move.l  Scr,a0
	move.l  40(a0),a1
	ADD.w	4(a1),D1
	MOVE.L	HelpPageWnd,A0
	MOVE.L	50(A0),A0
	LEA	DatsJoyTypePic,A1
	MOVE.L	_IntuitionBase,A6
	TallImgJmp

; ------------------------------------------
; ******************************************
; ------------------------------------------

ImpError:
	IFNE	InsTest|ConTest
	JMP	StMLogMsg		; (test builds) into the log, no window
	ENDC
	MOVE.L	A0,ImpErrorText0+$C

	BSR	DisMouse

	MOVEM.L	MCeros,D0-D7/A0-A6
	BSR	OpenImpErrorWindow

	LEA	ImpErrorPunts,A1
	BSR	Control

	BSR	CloseImpErrorWindow
	BSR	EnaMouse
	RTS

; ------------------------------------------
; ******************************************
; ------------------------------------------



; ------------------------------------------
; ******************************************
; ------------------------------------------



; ------------------------------------------
; ******************************************
; ------------------------------------------


; ------------------------------------------
; ------------------------------------------
; ------------------------------------------


; ------------------------------------------
; ******************************************
; ------------------------------------------

	CNOP	0,8
Continue:
	IFEQ	StOff
	TST.L	StPend			; a loaded state waits: Power ON + the state (StResume)
	BEQ.S	.go
	JMP	StResume
.go:
	ENDC
	MOVEQ	#-1,D7
	BRA.S	ContinueCon
	CNOP	0,8
PowerON:
	IFEQ	StOff
	JSR	StDrop			; Power ON starts afresh: a loaded state not played goes
	ENDC
PowerONGo:
	MOVEQ	#1,D7
	IFEQ	NO_BRAMSAVE
	BSR	BramLoad
	ENDC
ContinueCon:
	LEA	tErNoCartucho(PC),A0
	TST.L	BucCart(PC)
	BEQ	ImpError
	IFEQ	NO_SGX
	JSR	SgxMem			; a SuperGrafx game: memory for the second VDC, or no start
	BNE.S	.sgx
	LEA	tErSgxMem,A0
	BRA	ImpError
.sgx:
	ENDC


	SF	DesborPILA			; *\*\*  POR QUITAR  */*/*


	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	ActuPrefs
	MOVEM.L	(SP)+,D0-D7/A0-A6
; -=-=-
	LEA	DirPrefs(PC),A5
; -=-=-
	IFNE	NO_MENU2
	IFNE	AGC&DbgRows
	TST.B	AgcWant			; AGA chunky mode with the debug rows: a PAL screen (the screen gadget is
	BEQ.S	.agcntsc		; ghosted): only PAL has room for the rows under the picture
	CLR.B	$0F(A5)
.agcntsc:
	ENDC
	MOVEQ	#0,D1
	ELSE
	MOVEQ	#0,D1
	IFNE	AGC
	IFNE	NO_AGAPAL|DbgRows
	TST.B	AgcWant			; AGA colour mode: NTSC (the screen gadget is ghosted); with the debug
	BEQ.S	.agcntsc		; rows PAL: only PAL has room for the rows under the picture
	IFNE	DbgRows
	MOVE.W	#$20,D1
	ENDC
	BRA.S	NoEsNTSC
.agcntsc:
	ENDC
	ENDC
	ENDC
	TST.B	$0F(A5)			; Frecuencia pantalla.
	BNE.S	NoEsNTSC
	MOVE.W	#$20,D1
NoEsNTSC:
	IFEQ	NO_MENUMID
	BSR	MenuPlace
	ENDC
	MOVE.W	D1,$DFF1DC
	IFEQ	NO_NTSCRATE
	MOVE.W	D1,BeamMode		; (CongelaAMIGA: BeamSet)
	ENDC
; -=-=-
	IFD	NF_Menu
	IFEQ	NO_RTG|NO_RTGFIX
	JSR	RtgMenuPlay		; RTG play screen failed with the menu on RTG: no start
	TST.L	D0
	BEQ.S	.rtgok
	IFEQ	DispOff
	BSR	DispSync		; RTG is off now: the gadget says AGA
	ENDC
	LEA	tErRtgScr,A0
	BRA	ImpError
.rtgok:
	ENDC
	JSR	EmulatorStart
	IFEQ	DispOff
	JSR	RtgCurtainOff		; (AGA play with the menu on RTG)
	ENDC
	ENDC
; -=-=-
	BSR	RefrescaReloj
; -=-=-
	IFNE	ScrRing
	JSR	ScrRingWrite		; (test builds) the last 1000 frames' scroll log
	ENDC
	IFEQ	NO_BRAMSAVE
	BSR	BramSave
	IFEQ	NO_MENU2
	BSR	BramAfter		; the Backup RAM text
	ENDC
	ENDC

	TST.B	DesborPILA			; *\*\*  POR QUITAR  */*/*
	BEQ.S	NoDerPila
	LEA	tErPila(PC),A0
	BSR	ImpError
NoDerPila:					; *\*\*  POR QUITAR  */*/*



	LEA	MainMenuGadgets+(GD_Continue*4),A0
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#0,D0
	BSR	GadsOnOff
; -=-=-
	RTS


DesborPILA:	DC.B	0			; *\*\*  POR QUITAR  */*/*
		DC.B	0

; ------------------------------------------
; ******************************************
; ------------------------------------------

	CNOP	0,8
Eject:
	IFEQ	StOff
	JSR	StForget
	ENDC
	IFEQ	NO_CD
	JSR	CdFree
	SF	CdOn
	ENDC
	TST.L	BucCart(PC)
	BEQ	EjNoHayCart

	MOVE.L	BucCart(PC),D0
	MOVE.L	DirCart(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; Libera memoria.
	CLR.L	BucCart
	CLR.L	DirCart


	MOVE.L	#tTipoROM,MainMenuText9+$C		; 'ROM:' ----
	MOVE.L	#MainMenuIText12,MainMenuText12+$C		; No Cart Inserted.
	IFEQ	NO_MENU2|NO_BRAMSAVE
	MOVE.L	#tBramDash,MainMenuText11+$C
	ENDC


	MOVE.L	InsReqBase,A2
	MOVE.L	4(A2),A0
	LEA	tNomFileCart,A1
	BSR	PONOM
	move.l  _IntuitionBase,a6
	move.l  MainMenuWnd,a0
	move.b  54(a0),d0
	ext.w   d0
	move.b  55(a0),d1
	ext.w   d1
	move.l  50(a0),a0
	lea	MainMenuText9,a1
	TallITextM
EjNoHayCart:
	IFEQ	NO_SGX
	JSR	SgxShow			; the console ghosted
	ENDC

	LEA	MainMenuGadgets+(GD_Continue*4),A0
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#1,D0
	BSR	GadsOnOff

	RTS

; ------------------------------------------

	CNOP	0,8
Insert:
	TST.L	_AslBase(PC)
	BEQ	NeedASL

	BSR	DisMouse

	MOVE.L	InsReqBase,A0
	LEA	InsLoadTags,A1
	MOVE.L	_AslBase,A6
	JSR	-$3C(A6)	; RequestFile.

	TST.L	D0
	BEQ	ReqCancel


	MOVE.L	InsReqBase,A2
	BSR	ArreglaNom
InsertLoad:			; FileNom set: load it (MenuAuto test builds come in here)
	SF	InsGone
	IFEQ	NO_CD
	JSR	CdInsert		; a .cue: the disc into RAM, FileNom = the System Card
	TST.L	D0
	BEQ.S	.cdOk
	BRA	InsFail
.cdOk:
	ENDC


;	--------------------
	TST.L	_XpkBase(PC)		; Mira si es un xpk.
	BEQ.S	NoXpkFile

	LEA	XpkFibBase,A0		; ¿Fichero xpk?
	LEA	xpkTags0(PC),A1
	MOVE.L	_XpkBase,A6
	JSR	-54(A6)		; xpkOpen
	BNE.S	NoXpkFile

	MOVE.L	XpkFibBase,A0		; ¿Comprimido con xpk?
	CMP.L	#1,(A0)
	BNE.S	NoXpkFile

	MOVE.L	4(A0),-(SP)

	MOVE.L	XpkFibBase,A0
	MOVE.L	_XpkBase,A6
	JSR	-78(A6)		; xpkClose

	MOVE.L	(SP)+,D0
	MOVE.L	D0,BucFile
	BSR	MiraCartSize
	BEQ.S	NoXpkFile

	MOVE.B	#$7F,Comprimido
	BRA.S	EsXpkFile
NoXpkFile:

;	--------------------
	MOVE.L	#FileNom,D1		; Open File
	MOVE.L	#$3ED,D2
	BSR	OpenFile
	BEQ	OpenError

	BSR	LongFile		; Mira Size.
	MOVE.L	D0,BucFile
	BEQ	ReadError

	MOVE.L	#(4*4),D3
	MOVE.L	#CabFileBuf,D2
	BSR	ReadFile
	BNE	ReadError

	CMP.W	#"S4",CabFileBuf
	BNE.S	NoStcComp
	MOVE.L	CabFileBuf+$08(PC),D0
	BSR	MiraCartSize
	BEQ.S	NoStcComp

	TST.L	_StcBase(PC)
	BEQ	ErNoStc

	ST	Comprimido
	BRA.S	SiStcComp
NoStcComp:

;	--------------------
	MOVE.L	BucFile(PC),D0
	BSR	MiraCartSize
	BEQ	NoNESCart
	SF	Comprimido
SiStcComp:
EsXpkFile:
	MOVE.W	D0,PagCart
	MULU	#$2080,D0		; 8Kb x page
	IFEQ	NO_CARTCHK
	CMP.L	BucFile(PC),D0		; a file longer than its whole banks (a short ROM with a 512-byte header,
	BCC.S	.cartFits		; an odd tail): the read below takes all of it, so the buffer holds all of it
	MOVE.L	BucFile(PC),D0
.cartFits:
	ENDC
	ADD.L	#$0080,D0
	MOVE.L	D0,-(SP)

	ST	InsGone			; the new cartridge will do: the old one goes from here on
	IFEQ	StOff
	JSR	StForget		; no paused game to save, a new identity
	ENDC
	MOVE.L	BucCart(PC),D0
	BEQ.S	NoHayCart
	MOVE.L	DirCart(PC),A1
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; Libera memoria.
	CLR.L	BucCart
NoHayCart:
	MOVE.L	(SP)+,BucCart

	MOVE.L	#$00010001,D1
	MOVE.L	BucCart,D0
	MOVE.L	4.W,A6
	JSR	-$C6(A6)		; Requiere memoria.
	MOVE.L	D0,DirCart
	BEQ	OutOfMem

;	--------------------

	CMP.B	#$7F,Comprimido
	BNE.S	NoDescomXpk

	LEA	xpkTags1(PC),A0
	MOVE.L	DirCart(PC),$0C(A0)
	ADD.L	#$80,$0C(A0)
	MOVE.L	BucCart(PC),$14(A0)	; tendria que ser BucFile
	MOVE.L	_XpkBase,A6
	JSR	-48(A6)		; xpkUnPack
;;	B??  error

	BRA.S	NoCompri0
NoDescomXpk:

;	--------------------
	LEA	CabFileBuf(PC),A1
	MOVE.L	DirCart,A0
	TST.B	Comprimido(PC)
	BNE.S	SiCompri0
	ADD.W	#$80,A0
SiCompri0:
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	(A1)+,(A0)+
	MOVE.L	A0,D2
	MOVE.L	BucFile(PC),D3
	SUB.L	#(4*4),D3
	IFNE	InsTest
	ADD.L	InsTRead,D3		; (test builds) 1 = a short read
	ENDC
	BSR	ReadFile
	BNE	ReadError

	BSR	CloseFile
; -=-=-

	TST.B	Comprimido(PC)
	BEQ.S	NoCompri0

;	--------------------
	MOVE.L	DirCart,A1
	LEA	$80(A1),A0
	MOVE.L	_StcBase,A6
	JSR	-$24(A6)
	MOVE.L	DirCart,A0
	MOVE.W	#($80/4)-1,D0
DesStcBuc:
	CLR.L	(A0)+
	DBF	D0,DesStcBuc
	MOVE.L	CabFileBuf+$08,BucFile
NoCompri0:
; -=-=-
	TST.B	RawCartSize(PC)		; Para soportar el skip 512 bytes.
	BEQ.S	SiRawCartSize
	MOVE.L	DirCart,A0
	ADD.W	#$80,A0
	MOVE.L	BucFile,D0
	SUB.L	#$200,D0
BucRawCartSize:
	MOVE.B	$200(A0),(A0)+
	SUBQ.L	#1,D0
	BNE.S	BucRawCartSize
SiRawCartSize:
; -=-=-

; -=-=-
;	MOVE.L	DirCart,A0
;	ADD.W	#$80,A0
;	MOVE.W	PagCart,D0
;	MOVE.W	D0,D1
;	MULU	#$4080,D1
;	LEA	(A0,D1.L),A1
;	MOVE.W	D0,D1
;	MULU	#$4000,D1
;	LEA	(A0,D1.L),A0
;	SUBQ.W	#1,D0
;ArrROMPagBuc0:
;	MOVEQ	#($80/4)-1,D1
;ArrROMPagBuc1:
;	CLR.L	-(A1)
;	DBF	D1,ArrROMPagBuc1
;	MOVE.W	#($4000/4)-1,D1
;ArrROMPagBuc2:
;	MOVE.L	-(A0),-(A1)
;	DBF	D1,ArrROMPagBuc2
;	DBF	D0,ArrROMPagBuc0

; -=-=-=-

	MOVE.L	#tNomFileCart,MainMenuText12+$C
	IFEQ	NO_CD
	JSR	CdInserted		; the disc goes in (its System Card loaded), or out (a HuCard)
	ENDC
	LEA	FileNom(PC),A0
	LEA	FileIn(PC),A1
InsCpIn:
	MOVE.B	(A0)+,(A1)+
	BNE.S	InsCpIn

	MOVEQ	#-1,D1
	MOVE.W	PagCart,D0
;;	AND.W	#$FF,D0
	BEQ.S	InCalRom1
	IFEQ	NO_ROMKB
	BSR	RomKbText		; the card's size, 8 KB a bank
	MOVE.L	A0,MainMenuText9+$C
	ELSE
InCalRom:
	ADDQ.W	#1,D1
	LSR.W	#1,D0
	BCC.S	InCalRom
	MOVE.L	(TipoROM.W,PC,D1.W*4),MainMenuText9+$C
	ENDC
InCalRom1:


; -=-=-=-


	IFEQ	NO_CD
	TST.B	CdOn
	BNE.S	InsNomCd		; a disc: CdShowName put the .cue's name there
	ENDC
	IFEQ	NO_LUPA
	LEA	FileNom,A0		; the file part of the path (Insert or the command line)
	MOVE.L	A0,A1
InsNomP:
	MOVE.B	(A1)+,D0
	BEQ.S	InsNomE
	CMP.B	#'/',D0
	BEQ.S	InsNomD
	CMP.B	#':',D0
	BNE.S	InsNomP
InsNomD:
	MOVE.L	A1,A0
	BRA.S	InsNomP
InsNomE:
	ELSE
	MOVE.L	InsReqBase,A2
	MOVE.L	4(A2),A0
	ENDC
	LEA	tNomFileCart,A1
	BSR	PONOM
	IFEQ	NO_CD
InsNomCd:
	ENDC
	IFEQ	NO_MENU2|NO_BRAMSAVE
	BSR	BramFind		; the Backup RAM text: is there a save for this game?
	ENDC
	IFEQ	NO_SGX
	JSR	SgxInserted		; the console: PC Engine or SuperGrafx
	ENDC

	move.l  _IntuitionBase,a6
	move.l  MainMenuWnd,a0
	move.b  54(a0),d0
	ext.w   d0
	move.b  55(a0),d1
	ext.w   d1
	move.l  50(a0),a0
	lea	MainMenuText9,a1
	TallITextM

	LEA	MainMenuGadgets+(GD_Continue*4),A0
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#1,D0
	BSR	GadsOnOff

;;;	BSR	MiraTipoCart

	MOVE.B	EngineInfoBuf+6,D0
	LSR.B	#4,D0
	BEQ.S	EspeMapSi
	CMP.B	#2,D0
	BEQ.S	EspeMapSi
	LEA	tErNoMapSupp(PC),A0
	BSR	ImpError
EspeMapSi:


	BSR	EnaMouse
	RTS

; ------------------------------------------

MiraTipoCart:
	RTS
;	LEA	tNomFileCart,A0
;	BSR	BuscaExt
;	TST.L	D0
;	BMI.S	NoCanviEmul
;; ---
;	MOVEQ	#0,D1			; Nuevo valor!!!
;	MOVE.W	D0,D1
;	LEA	MainMenuPunts,A0
;	MOVE.L	#GD_EmuType,D2
;	MOVE.L	#$8008000F,D0
;	BSR	CanviTAGS
;; ---
;NoCanviEmul:
;	RTS


; -----------------------------------

BuscaExt:
	LEA	MiTiNom+8(PC),A1
	MOVEQ	#0,D0
MiTiBuc0:
	TST.B	(A0)+
	BEQ.S	MiTiCon0
	ADDQ.W	#1,D0
	BRA.S	MiTiBuc0
MiTiCon0:
	LEA	(A1,D0.W),A1
MiTiBuc1:
	MOVE.B	-(A0),-(A1)
	CMP.B	#".",(A1)
	BEQ.S	MiTiPunto
	CMP.B	#$60,(A1)
	BCS.S	MiTiCon1
	SUB.B	#$20,(A1)
MiTiCon1:
	DBF	D0,MiTiBuc1
	MOVEQ	#-1,D0
	RTS
MiTiPunto:
	MOVE.L	(A1),D1
	MOVEQ	#0,D0
	CMP.L	#".SMS",D1		; Sega Master System
	BEQ.S	MiTiFin
	MOVEQ	#1,D0
	CMP.L	#".SGG",D1		; Sega Game Gear
	AND.L	#$FFFFFF00,D1
	MOVEQ	#0,D0
	CMP.L	#".MS"*256,D1		; Master System
	BEQ.S	MiTiFin
	MOVEQ	#1,D0
	CMP.L	#".GG"*256,D1		; Game Gear
	BEQ.S	MiTiFin
	MOVEQ	#-1,D0
MiTiFin:
	RTS

	CNOP	0,4
MiTiNom:DS.B	8+64
	CNOP	0,4

; -----------------------------------

MiraCartSize:
	MOVE.L	D0,D1
	AND.L	#$0200,D1
	SNE	RawCartSize
	IFEQ	NO_CARTCHK
	MOVE.L	D0,D1			; a HuCard dump is whole 8 KB banks, maybe a 512-byte header in front
	AND.L	#$1C00,D1		; and a few stray bytes at the end (Clouds 'n Crows: 16): 1 KB or more
	BNE.S	NoOkCartCon		; over the banks is no HuCard (an archive, a program, a picture)
	ENDC

;	BFTST	D0{17:15}		; mira mínimo 32Kb
;	BEQ.S	NoOkCartCon
;	SUB.L	#$200,D0
;	ST	RawCartSize
;	BFTST	D0{17:15}		; mira mínimo 32Kb
;	BNE.S	NoOkCartCon
;SiGBCartCon:
	LSR.L	#8,D0
	LSR.L	#5,D0
;	CMP.L	#$40,D0			; mira máximo 4Mb
;	BGT.S	NoOkCartCon
	IFEQ	NO_CARTCHK
	TST.L	D0			; not one whole 8 KB bank: no HuCard (a text file, an icon)
	BEQ.S	NoOkCartCon
	ENDC
	MOVEQ	#-1,D1
	RTS
NoOkCartCon:
	MOVEQ	#0,D1
	RTS

ReqCancel:
	BSR	EnaMouse
	RTS

	IFNE	MenuAuto
; Test builds: Insert PCE:auto1.pce / auto2.pce in turn through Insert's own
; loading code (no requester) and Power ON; each game is left after MenuAuto
; frames like Esc. PROGDIR:menuauto.txt holds the number of the trip started.
MenuAutoRun:
	TST.B	MenuAutoDone
	BNE.S	.ret
	ST	MenuAutoDone
.trip:
	ADDQ.B	#1,MenuAutoTxt+5
	CMP.B	#'9'+1,MenuAutoTxt+5
	BNE.S	.dig
	MOVE.B	#'0',MenuAutoTxt+5
	ADDQ.B	#1,MenuAutoTxt+4
.dig:	BSR	MenuAutoNote
	LEA	MenuAutoName1(PC),A0
	NOT.B	MenuAutoWhich
	BNE.S	.n1
	LEA	MenuAutoName2(PC),A0
.n1:	LEA	FileNom(PC),A1
.cp:	MOVE.B	(A0)+,(A1)+
	BNE.S	.cp
	BSR	DisMouse
	BSR	InsertLoad
	IFNE	MenuAutoIns		; test builds: stop after the first Insert (the menu as it is then)
	BRA.S	.end
	ENDC
	IFNE	DispAlt			; test builds: Display AGA, RTG, AGA ...
	MOVEQ	#1,D0
	AND.W	MenuAutoTrips,D0
	MOVE.W	#GD_INTER,D1
	BSR	SetCycle
	BSR	DispSel
	ENDC
	BSR	PowerON
	ADDQ.W	#1,MenuAutoTrips
	CMP.W	#MenuAutoMax,MenuAutoTrips
	BCS.S	.trip
.end:	MOVE.L	#"end ",MenuAutoTxt+7
	BSR	MenuAutoNote
.ret:	RTS

MenuAutoNote:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	MOVE.L	_DosBase,A6
	MOVE.L	#MenuAutoFile,D1
	MOVE.L	#1006,D2
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.no
	MOVE.L	D4,D1
	MOVE.L	#MenuAutoTxt,D2
	MOVEQ	#12,D3
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.no:	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS
MenuAutoName1:	DC.B	"PCE:auto1.pce",0
MenuAutoName2:	DC.B	"PCE:auto2.pce",0
MenuAutoFile:	DC.B	"PROGDIR:menuauto.txt",0
MenuAutoTxt:	DC.B	"trip00 ok  ",10
MenuAutoTrips:	DC.W	0
MenuAutoCnt:	DC.L	MenuAuto	; frames left in this game (main loop)
MenuAutoDone:	DC.B	0
MenuAutoWhich:	DC.B	0
	CNOP	0,4
	ENDC

	IFEQ	NO_LUPA
	INCLUDE	"Lupa.asm"
	ENDC

ErNoStc:
	LEA	tErNoStc,A0
	BRA.S	InsFail
OpenError:
	LEA	tErOpenFile,A0
	BRA.S	InsFail
ReadError:
	LEA	tErReadFile,A0
	BRA.S	InsFail
NoNESCart:
	LEA	tErNoNESCart,A0
	BRA.S	InsFail
OutOfMem:
	LEA	tErOutOfMem,A0

; InsFail: an Insert that failed, A0 = the error text. The game that was in stays, under its own
; name (FileNom names the .bup and the states), and Continue goes on with it. Once its cartridge
; or disc has been freed there is nothing to go on with: no cartridge in, as after Eject.
InsFail:
	MOVE.L	A0,-(SP)
	IFEQ	NO_LUPA
	ST	LupaErr
	ENDC
	BSR	CloseFile
	IFEQ	NO_CD
	TST.B	CdPend			; the new disc is in RAM but its System Card didn't load
	BEQ.S	.noDisc
	JSR	CdFree
	JSR	CdNameBack
	SF	CdPend
.noDisc:
	ENDC
	LEA	FileIn(PC),A0
	LEA	FileNom(PC),A1
.name:	MOVE.B	(A0)+,(A1)+
	BNE.S	.name
	TST.B	InsGone
	BEQ.S	.stays
	BSR.S	InsDrop
.stays:	MOVE.L	(SP)+,A0
	BRA	ImpError

; InsDrop: what is left of a cartridge or disc goes; the menu as after Eject.
InsDrop:
	IFEQ	StOff
	JSR	StForget
	ENDC
	IFEQ	NO_CD
	JSR	CdFree
	SF	CdOn
	ENDC
	MOVE.L	DirCart(PC),D0		; 0 = no memory for it
	BEQ.S	.noMem
	MOVE.L	D0,A1
	MOVE.L	BucCart(PC),D0
	MOVE.L	$4.W,A6
	JSR	-$D2(A6)		; FreeMem
.noMem:	CLR.L	BucCart
	CLR.L	DirCart
	MOVE.L	#tTipoROM,MainMenuText9+$C		; 'ROM:' ----
	MOVE.L	#MainMenuIText12,MainMenuText12+$C	; No Cart Inserted.
	IFEQ	NO_MENU2|NO_BRAMSAVE
	MOVE.L	#tBramDash,MainMenuText11+$C
	BSR	PrintCartTexts
	ENDC
	BRA	EjNoHayCart		; Continue ghosted


	CNOP	0,8
xpkTags0:
	DC.L	$80005851,FileNom	; Nombre del Fichero a abrir.
	DC.L	0

xpkTags1:
	DC.L	$80005851,FileNom	; Nombre del Fichero a abrir.
	DC.L	$80005862,0
	DC.L	$80005871,0
	DC.L	0

;	DC.L	$80005851,Nombre del Fichero a abrir.
;	DC.L	$80005852,FileHandle (retorno del dosOpen) lectura.
;	DC.L	$80005853,Bloque de memoría donde leer.
;	DC.L	$80005860,Nombre del Fichero a crear/reescribir.
;	DC.L	$80005861,FileHandle (retorno del dosOpen) escritura.
;	DC.L	$80005862,Bloque de memoría donde escribir.
;	DC.L	$80005870,Size del bufer donde leer.
;	DC.L	$80005871,Size del bufer donde escribir.
;	DC.L	$80005877,=1 Soportar leer ficheros no xpkeados!

; ------------------------------------------

	CNOP	0,8
TipoROM:
	DC.L	tTipoROM0
	DC.L	tTipoROM1
	DC.L	tTipoROM2
	DC.L	tTipoROM3
	DC.L	tTipoROM4
	DC.L	tTipoROM5
	DC.L	tTipoROM6
	DC.L	tTipoROM7

tTipoROM:	DC.B	"------",0
	IFEQ	NO_ROMKB
tRomKb:		DC.B	"      "		; digits, filled from the right
tRomKbEnd:	DC.B	"Kb",0
	EVEN
; D0.W = 8 KB banks -> A0 = the size as text, "  16Kb" .. "2560Kb" (four places, more if it needs them)
RomKbText:
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	LSL.L	#3,D1			; KB
	LEA	tRomKbEnd,A0
.dig:	DIVU	#10,D1			; (at most 524280 KB: the quotient fits a word)
	SWAP	D1
	ADD.B	#'0',D1
	MOVE.B	D1,-(A0)
	CLR.W	D1
	SWAP	D1
	TST.L	D1
	BNE.S	.dig
	LEA	tRomKbEnd-4,A1
.pad:	CMP.L	A1,A0
	BLS.S	.x
	MOVE.B	#' ',-(A0)
	BRA.S	.pad
.x:	RTS
	ENDC
tTipoROM0:	DC.B	"  16Kb",0
tTipoROM1:	DC.B	"  32Kb",0
tTipoROM2:	DC.B	"  64Kb",0
tTipoROM3:	DC.B	" 128Kb",0
tTipoROM4:	DC.B	" 256Kb",0
tTipoROM5:	DC.B	" 512Kb",0
tTipoROM6:	DC.B	"1024Kb",0
tTipoROM7:	DC.B	"2048Kb",0

tNomCart:	DC.B	"----------------",0
tManufNoID:	DC.B	"---------------",0
	IFEQ	NO_MENU2
tNomFileCart:	DC.B    'No Cartridge Inserted!   ',0,0,0	; 25 = the field
	ELSE
tNomFileCart:	DC.B    'No Cartridge Inserted!           ',0,0,0
	ENDC

	CNOP	0,4

; ------------------------------------------
; ******************************************
; ------------------------------------------






; ------------------------------------------
; ******************************************
; ------------------------------------------


; ------------------------------------------

	CNOP	0,8
	IFNE	NO_MENU2
ImpJoyType:
	MOVE.B	([MainMenuGadgets+(GD_JoyType*4)],$57.w),D0	; JoyType
	AND.W	#$0003,D0
	MOVE.L	(TabGfxJoyType.w,PC,D0.w*4),DirJoyTypePic

	MOVE.L	#552,D0
	MOVE.L	#143,D1
	move.l  Scr,a0
	move.l  40(a0),a1
	ADD.w  4(a1),D1
	MOVE.L	MainMenuWnd,A0
	MOVE.L	50(A0),A0
	LEA	DatsJoyTypePic,A1
	MOVE.L	_IntuitionBase,A6
	TallImgJmp
	CNOP	0,4
TabGfxJoyType:
	DC.L	GBJoyStick
	DC.L	GBTeclado
	DC.L	GBCD32
	DC.L	GBJoypad
	ELSE
; ImpJoyType: the pictures of both ports' pad types (and again when one is changed).
ImpJoyType:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_JoyPort,D1		; port 1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	MOVE.L	#252,D2
	BSR.S	.one
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_JoyType,D1		; port 2
	MOVEQ	#1,D0
	BSR	GetGadgetValue
	MOVE.L	#534,D2
	IFNE	NO_CD32KIT
.one:	AND.W	#$0003,D0
	ELSE
.one:	AND.W	#$0007,D0
	ENDC
	MOVE.L	(TabGfxPort.w,PC,D0.w*4),DirJoyTypePic
	MOVE.L	D2,D0
	MOVE.L	#143,D1
	move.l  Scr,a0
	move.l  40(a0),a1
	ADD.w  4(a1),D1
	MOVE.L	MainMenuWnd,A0
	MOVE.L	50(A0),A0
	LEA	DatsJoyTypePic,A1
	MOVE.L	_IntuitionBase,A6
	TallImgJmp
	CNOP	0,4
TabGfxPort:				; the menu's order: none (the keyboard), joystick, CD32 pad, joypad
	DC.L	GBTeclado
	DC.L	GBJoyStick
	DC.L	GBCD32
	IFEQ	NO_SIX
	DC.L	GBCD32			; CD32 (KTRL+)
	ELSE
	DC.L	GBJoypad
	ENDC
	IFEQ	NO_CD32KIT
	DC.L	GBCD32,GBCD32,GBCD32,GBCD32	; KTRL CD32+ (5-7 never come)
	ENDC
	ENDC

; ------------------------------------------
; ******************************************
; ------------------------------------------

; -----------------------------------
; -----------------------------------

; -----------------------------------

	CNOP	0,4
	IFNE	NO_MENU2
ActuPrefs:
	LEA	DirPrefs(PC),A5

	LEA	MainMenuPunts,A0

	MOVE.W	#GD_JoyType,D1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	MOVE.B	D0,$08(A5)	; JoyType

	MOVE.W	#GD_ScrMode,D1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	MOVE.B	D0,$0F(A5)	; Screen



	MOVE.L	InsReqBase(PC),A0
	MOVE.L	8(A0),A0
	LEA	$20(A5),A1
	MOVE.W	#($100/8)-1,D0
ActPreBuc0:
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	DBF	D0,ActPreBuc0

	MOVEQ	#2,D1		; Nº menu.
	MOVEQ	#0,D0		; Nº Línea.
	BSR	CogeCheck
	SNE	$09(A5)				; Black Border

	RTS

; -----------------------------------

CogeCheck:
	MOVE.L	MainMenuMenus,A0
	MOVE.L	_IntuitionBase(PC),A6
	LSL.W	#5,D0	
	OR.W	D1,D0
	JSR	-$90(A6)		; ItemAdress (A0,d0)
	MOVE.L	D0,A0
	BTST	#0,$C(A0)
	RTS

; -----------------------------------

PonPrefs:
	LEA	DirPrefs(PC),A5

	LEA	MainMenuPunts,A0
	LEA	MainMenuGTags,A1
	MOVE.W	#GD_JoyType,D0
	MOVE.L	#$8008000F,D1
	MOVEQ	#0,D2
	MOVE.B	$08(A5),D2
	BSR	OverrideTag

;	LEA	MainMenuPunts,A0
;	LEA	MainMenuGTags,A1
;	MOVE.W	#GD_LCDFade,D0
;	MOVE.L	#$8008000F,D1
;	MOVEQ	#0,D2
;	MOVE.B	$11(A5),D2
;	BSR	OverrideTag

	LEA	MainMenuPunts,A0
	LEA	MainMenuGTags,A1
	MOVE.W	#GD_ScrMode,D0
	MOVE.L	#$8008000F,D1
	MOVEQ	#0,D2
	MOVE.B	$0F(A5),D2
	BSR	OverrideTag

	MOVE.B	$09(A5),D0
	BFINS	D0,MainMenuNewMenu26+10{7:1}	; Black Border.
	IFEQ	ScanOff
	JSR	RtgScanMenu		; ToolType SCANLINES= over the prefs; menu ticks, ghosted without RTG
	ENDC

	RTS

	ELSE
; ActuPrefs: the gadgets into the prefs (Power ON, Continue, Save Prefs).
ActuPrefs:
	LEA	DirPrefs(PC),A5
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_JoyType,D1		; port 2 (prefs $08 in Juan's order: 0 joystick, 1 none)
	MOVEQ	#1,D0
	BSR	GetGadgetValue
	IFEQ	NO_SIX
	JSR	PadPrefOut		; the four types back to the saved values
	ENDC
	BSR	PortSwap
	MOVE.B	D0,$08(A5)
	MOVE.W	#GD_JoyPort,D1		; port 1 (prefs $16 in the menu's order: 0 none, 1 joystick)
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	IFEQ	NO_SIX
	JSR	PadPrefOut
	ENDC
	MOVE.B	D0,$16(A5)
	MOVE.W	#GD_ScrMode,D1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	IFNE	AGC
	IFNE	NO_AGAPAL|DbgRows
	TST.B	AgcWant			; the colour program: Screen and Display are fixed, the saved ones stay
	BNE.S	.agc
	ENDC
	ENDC
	MOVE.B	D0,$0F(A5)		; Screen
	IFEQ	DispOff
	IFEQ	AGC
	MOVE.B	RtgWant,$17(A5)		; Display (0 AGA, else RTG)
	ENDC
	ENDC
.agc:
	MOVE.L	InsReqBase(PC),D0	; the requester's drawer
	BEQ.S	.nd
	MOVE.L	D0,A0
	MOVE.L	8(A0),A0
	LEA	$20(A5),A1
	MOVE.W	#($100/8)-1,D0
.c:	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	DBF	D0,.c
.nd:	RTS

; PortSwap: D0 = a pad type, the menu's order <-> prefs $08's (0 and 1 swapped).
PortSwap:
	CMP.B	#2,D0
	BHS.S	.x
	EOR.B	#1,D0
.x:	RTS

; PonPrefs: the prefs into the gadgets' tags (the window is not open yet).
PonPrefs:
	LEA	DirPrefs(PC),A5
	IFEQ	ScanOff
	JSR	RtgScanMenu		; ToolType / CLI SCANLINES= over the prefs
	ENDC
	MOVEQ	#0,D0
	MOVE.B	$08(A5),D0		; port 2
	IFEQ	NO_SIX
	BSR	PortSwap
	JSR	PadPrefIn		; the saved value -> the menu's four types
	ELSE
	IFNE	NO_CD32KIT
	AND.W	#3,D0
	ELSE
	CMP.W	#PadTypes-1,D0
	BLS.S	.k2
	MOVEQ	#0,D0
.k2:
	ENDC
	BSR	PortSwap
	ENDC
	MOVE.L	D0,D2
	MOVE.W	#GD_JoyType,D0
	BSR	PonCycle
	MOVEQ	#0,D2
	MOVE.B	$16(A5),D2		; port 1
	IFEQ	NO_SIX
	MOVE.L	D2,D0
	JSR	PadPrefIn
	MOVE.L	D0,D2
	ELSE
	IFNE	NO_CD32KIT
	AND.W	#3,D2
	ELSE
	CMP.W	#PadTypes-1,D2
	BLS.S	.k1
	MOVEQ	#0,D2
.k1:
	ENDC
	ENDC
	MOVE.W	#GD_JoyPort,D0
	BSR	PonCycle
	MOVEQ	#0,D2
	MOVE.B	$0F(A5),D2		; Screen
	AND.W	#1,D2
	IFNE	AGC&(NO_AGAPAL|DbgRows)
	TST.B	AgcWant			; AGA colour mode: ghosted, NTSC (with the debug rows PAL: ContinueCon)
	BEQ.S	.scr
	MOVEQ	#1,D2
	MOVE.W	#GD_ScrMode,D0
	MOVE.L	#$8003000E,D1		; GA_Disabled
	BSR	PonTag
	MOVEQ	#1-DbgRows,D2
.scr:
	ENDC
	MOVE.W	#GD_ScrMode,D0
	BSR	PonCycle
	IFEQ	DispOff
	MOVEQ	#0,D2
	TST.B	RtgWant			; Display: RtgStart decided (prefs, ToolType / CLI word RTG, P96 there)
	BEQ.S	.d
	MOVEQ	#1,D2
.d:	MOVE.W	#GD_INTER,D0
	BSR	PonCycle
	MOVEQ	#0,D2
	TST.B	RtgAvail
	SEQ	D2			; ghosted without P96
	IFEQ	OcsRtgOff
	OR.B	SinAGA,D2		; and without AGA (RTG is the only picture)
	ENDC
	IFNE	AGC
	IFEQ	NO_RTGMODE
	BSR	DispModeTags		; the colour program: RTG shows its mode (Pick mode..., Automatic), AGA ghosted
	ELSE
	ST	D2			; the colour program: AGA colour or RTG as started (RTG word), ghosted
	ENDC
	ENDC
	MOVE.W	#GD_INTER,D0
	MOVE.L	#$8003000E,D1
	BSR	PonTag
	IFEQ	ScanOff
	MOVEQ	#0,D2
	MOVE.B	$15(A5),D2		; Scanlines
	AND.W	#7,D2
	LEA	ScanMap(PC),A0
	MOVE.B	(A0,D2.W),D2
	MOVE.W	#GD_Refresh,D0
	BSR	PonCycle
	MOVEQ	#0,D2
	TST.B	RtgWant
	SEQ	D2			; ghosted on AGA
	MOVE.W	#GD_Refresh,D0
	MOVE.L	#$8003000E,D1
	BSR	PonTag
	ENDC
	ENDC
	IFEQ	MixOff
	IFEQ	HuMixOff
	TST.B	SndMixWant		; the ToolType / CLI word SOUNDMIX: start on the mix
	BEQ.S	.snd
	MOVE.B	#1,$1C(A5)
.snd:	TST.B	$1C(A5)			; Sound: the saved setting, its menu tick
	SNE	SndMixWant
	BCLR	#0,MainMenuNewSnd0+10	; nm_Flags' CHECKED ($0100) off in both
	BCLR	#0,MainMenuNewSnd1+10
	LEA	MainMenuNewSnd0+10,A0
	TST.B	SndMixWant
	BEQ.S	.snt
	LEA	MainMenuNewSnd1+10,A0
.snt:	BSET	#0,(A0)
	ENDC
	IFEQ	TwinTickOff
	BCLR	#0,MainMenuNewTwin+10	; Centred in both speakers: ticked unless prefs $1F says off
	TST.B	$1F(A5)
	SEQ	PSGTwinOn
	BNE.S	.two
	BSET	#0,MainMenuNewTwin+10
.two:
	ENDC
	IFEQ	NO_CDMOFF
	BCLR	#0,MainMenuNewCdm+10	; CD music: ticked unless prefs $1E says off
	TST.B	$1E(A5)
	BNE.S	.cmo
	BSET	#0,MainMenuNewCdm+10
.cmo:
	ENDC
	IFEQ	NO_TONE
	BCLR	#0,MainMenuNewTone0+10	; Sound tone: its tick (prefs 0 Soft, 1 Bright, 2 Warm)
	BCLR	#0,MainMenuNewTone1+10
	BCLR	#0,MainMenuNewTone2+10
	LEA	MainMenuNewTone1+10,A0
	MOVE.B	$1D(A5),D0
	BEQ.S	.tt
	LEA	MainMenuNewTone0+10,A0
	CMP.B	#1,D0
	BEQ.S	.tt
	LEA	MainMenuNewTone2+10,A0
	CMP.B	#2,D0
	BEQ.S	.tt
	CLR.B	$1D(A5)			; anything else: Soft
	LEA	MainMenuNewTone1+10,A0
.tt:	BSET	#0,(A0)
	ENDC
	IFNE	AhiOpt
	BCLR	#0,MainMenuNewOut0+10	; Sound output: its tick (AhiWanted: prefs $128, or the word AHIMODE=)
	BCLR	#0,MainMenuNewOut1+10
	LEA	MainMenuNewOut0+10,A0
	JSR	AhiWanted
	BEQ.S	.aot
	LEA	MainMenuNewOut1+10,A0
.aot:	BSET	#0,(A0)
	BCLR	#4,MainMenuNewOut1+11	; NM_ITEMDISABLED: AHI and AHI mode greyed without ahi.device
	BCLR	#4,MainMenuNewAhiM+11
	JSR	AhiHave
	BNE.S	.aoh
	BSET	#4,MainMenuNewOut1+11
	BSET	#4,MainMenuNewAhiM+11
.aoh:
	ENDC
	ENDC
	IFEQ	PalMenuOff
	BCLR	#0,MainMenuNewPal0+10	; RTG colours: its tick (prefs $10 bits 0-1: 1 Console, 2 Straight RGB, 0 the default)
	BCLR	#0,MainMenuNewPal1+10
	MOVE.B	$10(A5),D0
	IFEQ	NO_AGCCONS
	BSR	PonPalAga
	MOVE.B	$10(A5),D0
	AND.B	#3,D0
	CMP.B	#3,D0
	BNE.S	.pal0
	AND.B	#$FC,$10(A5)		; 3: the default
	MOVEQ	#0,D0
	ELSE
	CMP.B	#3,D0
	BLO.S	.pal0
	CLR.B	$10(A5)			; anything else: the default
	MOVEQ	#0,D0
	ENDC
.pal0:	TST.B	D0
	BNE.S	.pal1
	MOVEQ	#2-RTGCONS,D0		; the default: Console with RTGCONS=1, else Straight RGB
.pal1:
	IFNE	PalRun
	TST.B	RtgWant			; this run's pair only: on AGA its tick is AGA's value
	BNE.S	.palr
	BSR	PonPalAga		; D0 = 1 Console, 2 Straight RGB
.palr:
	ENDC
	LEA	MainMenuNewPal0+10,A0
	CMP.B	#1,D0
	BEQ.S	.pal2
	LEA	MainMenuNewPal1+10,A0
.pal2:	BSET	#0,(A0)
	ENDC
	RTS
	IFEQ	PalMenuOff
	IFEQ	NO_AGCCONS
; PonPalAga (PonPrefs, A5 = prefs): AGA colours' tick (prefs $10 bits 2-3: 1 Console, 2 Straight RGB, 0 the
; default AGACONS); bits 4-7 set or a field of 3: that part back to the default.
PonPalAga:
	IFNE	PalBoth
	BCLR	#0,MainMenuNewPal2+10
	BCLR	#0,MainMenuNewPal3+10
	ENDC
	MOVE.B	$10(A5),D0
	AND.B	#$F0,D0
	BEQ.S	.a0
	CLR.B	$10(A5)			; bits 4-7: never written, the whole byte back to the defaults
.a0:	MOVE.B	$10(A5),D0
	LSR.B	#2,D0
	AND.B	#3,D0
	CMP.B	#3,D0
	BNE.S	.a1
	AND.B	#$F3,$10(A5)		; 3: the default
	MOVEQ	#0,D0
.a1:	TST.B	D0
	BNE.S	.a2
	MOVEQ	#2-AGACONS,D0		; the default: Console with AGACONS=1, else Straight RGB
.a2:
	IFNE	PalBoth
	LEA	MainMenuNewPal2+10,A0
	CMP.B	#1,D0
	BEQ.S	.a3
	LEA	MainMenuNewPal3+10,A0
.a3:	BSET	#0,(A0)
	ENDC
	RTS
	ENDC
	ENDC
PonCycle:
	MOVE.L	#$8008000F,D1		; GTCY_Active
PonTag:
	LEA	MainMenuPunts,A0
	LEA	MainMenuGTags,A1
	BRA	OverrideTag

ScanMap:				; Scanlines gadget position <-> prefs $15 (the same both ways)
	IFEQ	NO_BLENDLV
	DC.B	0,1,2,3,5,4,6,0
	ELSE
	DC.B	0,1,2,3,4,0,0,0
	ENDC

; SetCycle: D1 = gadget, D0 = its setting (MainMenuValues and the gadget on screen).
	CNOP	0,4
SetCycle:
	MOVEM.L	D0-D1/A2-A3/A6,-(SP)
	LEA	MainMenuPunts,A0
	BSR	SetGadgetValue
	MOVEM.L	(SP),D0-D1
	MOVE.L	D0,.tg+4
	LEA	MainMenuGadgets,A0
	MOVE.L	(A0,D1.W*4),A0
	MOVE.L	MainMenuWnd,A1
	IFEQ	ChoosOff
	BSR	ChooserIs
	BNE.S	.gt
	MOVE.L	#$85001005,D1		; CHOOSER_Selected
	BSR	ChooserSet
	BRA.S	.cs
.gt:
	ENDC
	SUB.L	A2,A2
	LEA	.tg(PC),A3
	MOVE.L	_GadToolsBase(PC),A6
	JSR	-$2A(A6)		; GT_SetGadgetAttrsA
.cs:	MOVEM.L	(SP)+,D0-D1/A2-A3/A6
	RTS
	CNOP	0,4
.tg:	DC.L	$8008000F,0,0,0

	IFEQ	DispOff
	IFNE	AGC
	IFEQ	NO_RTGMODE
; DispMode: the colour program's Display gadget on RTG, D0 = 0 the mode, 1 Pick mode..., 2 Automatic. The
; gadget goes back to the mode with its new name.
DispMode:
	MOVEM.L	D0-D1/A0-A3/A6,-(SP)
	TST.W	D0
	BEQ.S	.x			; the mode itself picked again
	TST.B	RtgWant
	BEQ.S	.x
	CMP.W	#1,D0
	BNE.S	.a
	JSR	RtgPickMode
	BRA.S	.s
.a:	JSR	RtgModeAuto
.s:	MOVEQ	#0,D0
	MOVE.W	#GD_INTER,D1
	BSR	SetCycle
	LEA	MainMenuGadgets,A0
	MOVE.L	GD_INTER*4(A0),A0
	IFEQ	ChoosOff
	BSR	ChooserIs
	BEQ.S	.x			; a chooser: SetCycle drew it
	ENDC
	MOVE.L	MainMenuWnd,A1
	SUB.L	A2,A2
	LEA	.tg(PC),A3
	MOVE.L	_GadToolsBase(PC),A6
	JSR	-$2A(A6)		; GT_SetGadgetAttrsA: the labels again, so the new name is drawn
.x:	MOVEM.L	(SP)+,D0-D1/A0-A3/A6
	RTS
	CNOP	0,4
.tg:	DC.L	$8008000E,AgcDispR,$8008000F,0,0

; DispModeTags: PonPrefs, the colour program: the Display gadget's labels (RTG: its mode, Pick mode...,
; Automatic; AGA: AGA), set to the first. D2 = 1 (ghosted) on AGA.
DispModeTags:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	MOVE.L	#AgcDispA,D2
	TST.B	RtgWant
	BEQ.S	.l
	MOVE.L	#AgcDispR,D2
.l:	MOVE.W	#GD_INTER,D0
	MOVE.L	#$8008000E,D1		; GTCY_Labels
	BSR	PonTag
	MOVEQ	#0,D2
	MOVE.W	#GD_INTER,D0
	BSR	PonCycle
	MOVEM.L	(SP)+,D0-D1/A0-A1
	MOVEQ	#0,D2
	TST.B	RtgWant
	SEQ	D2
	RTS

; DispAgaNow: DispSync, the colour program: RTG off now, so the gadget says AGA, ghosted.
DispAgaNow:
	TST.B	RtgWant
	BNE.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	RtgModeTxt,A0
	MOVE.B	#"A",(A0)+
	MOVE.B	#"G",(A0)+
	MOVE.B	#"A",(A0)+
	CLR.B	(A0)
	LEA	MainMenuGadgets+(GD_INTER*4),A0
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#1,D0
	BSR	GadsOnOff
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS
	ENDC
	ENDC
; DispSel: the Display gadget (AGA / RTG for the next Power ON).
DispSel:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_INTER,D1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	IFNE	AGC
	IFEQ	NO_RTGMODE
	BRA	DispMode
	ENDC
	ENDC
	IFEQ	ChoosOff
	MOVEQ	#0,D1
	TST.B	RtgWant
	BEQ.S	.w
	MOVEQ	#1,D1
.w:	CMP.W	D1,D0
	BEQ.S	.same			; the same setting picked again: Continue stays
	ENDC
	JSR	RtgSelect		; D0 = what is in effect
	BSR.S	DispShow
	IFNE	AhiOpt
	JSR	AhiDisp			; the AHI items greyed on AGA, the title
	ENDC
	LEA	MainMenuGadgets+(GD_Continue*4),A0	; a game started on the other display: Power ON again
	MOVE.L	MainMenuWnd,A1
	MOVEQ	#1,D0
	IFEQ	StOff
	BSR	GadsOnOff
	JMP	StContOn		; (a loaded state still starts with Continue: it powers on)
	ELSE
	BRA	GadsOnOff
	ENDC
	IFEQ	ChoosOff
.same:	RTS
	ENDC
; DispSync: the gadget after RTG was turned off (the RTG play screen did not open).
DispSync:
	IFNE	AGC
	IFEQ	NO_RTGMODE
	BSR	DispAgaNow
	ENDC
	ENDC
	MOVEQ	#0,D0
	TST.B	RtgWant
	BEQ.S	DispShow
	MOVEQ	#1,D0
; DispShow: D0 = 0 AGA / 1 RTG on the Display gadget; Scanlines only with RTG.
DispShow:
	MOVE.L	D0,-(SP)
	MOVE.W	#GD_INTER,D1
	BSR	SetCycle
	IFEQ	ScanOff
	MOVE.L	(SP),D0
	SEQ	D0
	AND.L	#1,D0			; 1 = ghosted
	LEA	MainMenuGadgets+(GD_Refresh*4),A0
	MOVE.L	MainMenuWnd,A1
	BSR	GadsOnOff
	ENDC
	ADDQ.L	#4,SP
	RTS
	ENDC

	IFEQ	ScanOff
; ScanSel: the Scanlines gadget (the next Power ON / Continue on RTG).
ScanSel:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_Refresh,D1
	MOVEQ	#0,D0
	BSR	GetGadgetValue
	AND.W	#7,D0
	LEA	ScanMap(PC),A0
	MOVE.B	(A0,D0.W),DirPrefs+$15
	RTS
	ENDC
	ENDC

	IFEQ	ChoosOff
; The menu's settings as chooser.gadget pop-up lists (OS 3.5 and up). When the window is made
; (GadToolsBox.asm) a cycle gadget's box, labels, setting and ghosting go to a chooser instead
; (ChooserPre), and the GadTools gadget left behind is a text gadget one pixel wide that only
; draws the label. MainMenuGadgets holds the chooser, so the handlers stay as they were.
; Without chooser.gadget everything is as before.

; ChooserPre: D0 = the gadget's kind, D3 = its number, A4 = its tags, BufNewGad = its box.
; Returns D0 = the kind to make with GadTools (TEXT_KIND when a chooser was made).
ChooserPre:
	IFD	ChooDbg
	ADDQ.L	#1,ChooDbgV+4
	MOVE.L	_ChooserBase,ChooDbgV
	ENDC
	CMP.W	#7,D0			; CYCLE_KIND
	BNE	.r
	IFD	ChooDbg
	ADDQ.L	#1,ChooDbgV+8
	ENDC
	TST.L	_ChooserBase
	BEQ	.r
	MOVEM.L	D1-D4/A0-A2/A6,-(SP)
	MOVEQ	#0,D2			; setting
	MOVEQ	#0,D4			; ghosted
	SUB.L	A2,A2			; labels
	MOVE.L	A4,A0
.t:	MOVE.L	(A0)+,D1
	BEQ.S	.td
	MOVE.L	(A0)+,D0
	CMP.L	#$8008000F,D1		; GTCY_Active
	BNE.S	.t1
	MOVE.L	D0,D2
	BRA.S	.t
.t1:	CMP.L	#$8003000E,D1		; GA_Disabled
	BNE.S	.t2
	MOVE.L	D0,D4
	BRA.S	.t
.t2:	CMP.L	#$8008000E,D1		; GTCY_Labels
	BNE.S	.t
	MOVE.L	D0,A2
	BRA.S	.t
.td:	MOVE.L	A2,D0
	BEQ	.no
	LEA	ChooserLists,A0		; this gadget's list of chooser nodes
	MOVE.L	D3,D1
	MULU	#12,D1
	ADD.L	D1,A0
	LEA	4(A0),A1		; NewList
	MOVE.L	A1,(A0)
	CLR.L	4(A0)
	MOVE.L	A0,8(A0)
	MOVE.L	A0,ChoTags+44
	MOVE.L	A0,-(SP)
.n:	MOVE.L	(A2)+,D0
	BEQ.S	.nd
	MOVE.L	D0,CnaTags+4
	LEA	CnaTags(PC),A0
	MOVE.L	_ChooserBase,A6
	JSR	-36(A6)			; AllocChooserNodeA
	TST.L	D0
	BEQ.S	.nd
	MOVE.L	(SP),A0
	MOVE.L	D0,A1
	MOVE.L	4.W,A6
	JSR	-246(A6)		; AddTail
	BRA.S	.n
.nd:	ADDQ.L	#4,SP
	LEA	BufNewGad,A1
	MOVE.W	(A1),D0
	EXT.L	D0
	MOVE.L	D0,ChoTags+4		; GA_Left
	MOVE.W	2(A1),D0
	EXT.L	D0
	MOVE.L	D0,ChoTags+12		; GA_Top
	MOVE.W	4(A1),D0
	EXT.L	D0
	MOVE.L	D0,ChoTags+20		; GA_Width
	MOVE.W	6(A1),D0
	EXT.L	D0
	MOVE.L	D0,ChoTags+28		; GA_Height
	MOVEQ	#0,D0
	MOVE.W	16(A1),D0
	MOVE.L	D0,ChoTags+36		; GA_ID
	MOVE.L	D2,ChoTags+52		; CHOOSER_Selected
	MOVE.L	D4,ChoTags+60		; GA_Disabled
	MOVE.L	_ChooserBase,A6
	JSR	-30(A6)			; CHOOSER_GetClass
	MOVE.L	D0,A0
	SUB.L	A1,A1
	LEA	ChoTags(PC),A2
	MOVE.L	_IntuitionBase,A6
	JSR	-636(A6)		; NewObjectA
	IFD	ChooDbg
	MOVE.L	D0,ChooDbgV+12
	ENDC
	LEA	ChooserObjs,A0
	MOVE.L	D0,(A0,D3.W*4)
	BEQ.S	.no			; no chooser: the cycle gadget
	MOVE.W	#1,BufNewGad+4		; the GadTools gadget: the label only
	MOVEM.L	(SP)+,D1-D4/A0-A2/A6
	MOVEQ	#13,D0			; TEXT_KIND
	RTS
.no:	MOVEM.L	(SP)+,D1-D4/A0-A2/A6
	MOVEQ	#7,D0
.r:	RTS

; ChooserPost: A0 = MainMenuGadgets' entry for gadget D3: the chooser when there is one.
ChooserPost:
	MOVE.L	A1,-(SP)
	LEA	ChooserObjs,A1
	MOVE.L	(A1,D3.W*4),D0
	BEQ.S	.x
	MOVE.L	D0,(A0)
.x:	MOVE.L	(SP)+,A1
	RTS

; ChooserAdd: the choosers into the open window (MainMenuWnd), drawn.
ChooserAdd:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	IFD	ChooDbg
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	MOVE.L	_DosBase,A6
	MOVE.L	#.dn,D1
	MOVE.L	#1006,D2
	JSR	-30(A6)
	MOVE.L	D0,D4
	BEQ.S	.dx
	MOVE.L	D4,D1
	MOVE.L	#ChooDbgV,D2
	MOVEQ	#16,D3
	JSR	-48(A6)
	MOVE.L	D4,D1
	JSR	-36(A6)
.dx:	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	BRA.S	.dgo
.dn:	DC.B	"PROGDIR:chooser.bin",0
	EVEN
.dgo:
	ENDC
	MOVE.L	_IntuitionBase,A6
	MOVEQ	#MainMenu_CNT-1,D2
	LEA	ChooserObjs,A2
.l:	MOVE.L	(A2)+,D0
	BEQ.S	.n
	MOVE.L	MainMenuWnd,A0
	MOVE.L	D0,A1
	MOVEQ	#-1,D0
	JSR	-42(A6)			; AddGadget
	MOVE.L	-4(A2),A0
	MOVE.L	MainMenuWnd,A1
	MOVE.L	A2,-(SP)
	SUB.L	A2,A2
	MOVEQ	#1,D0
	JSR	-432(A6)		; RefreshGList
	MOVE.L	(SP)+,A2
.n:	DBF	D2,.l
	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS

; ChooserRem: the choosers out of the window before it closes.
ChooserRem:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	MOVE.L	_IntuitionBase,A6
	MOVEQ	#MainMenu_CNT-1,D2
	LEA	ChooserObjs,A2
.l:	MOVE.L	(A2)+,D0
	BEQ.S	.n
	MOVE.L	MainMenuWnd,A0
	MOVE.L	D0,A1
	JSR	-228(A6)		; RemoveGadget
.n:	DBF	D2,.l
	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS

; ChooserFree: the choosers and their lists (after the window and the GadTools gadgets).
ChooserFree:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	MOVEQ	#MainMenu_CNT-1,D2
	LEA	ChooserObjs,A2
.l:	MOVE.L	(A2),D0
	BEQ.S	.n
	CLR.L	(A2)
	MOVE.L	D0,A0
	MOVE.L	_IntuitionBase,A6
	JSR	-642(A6)		; DisposeObject
.n:	ADDQ.L	#4,A2
	DBF	D2,.l
	MOVEQ	#MainMenu_CNT-1,D2
	LEA	ChooserLists,A2
.ll:	TST.L	(A2)			; never made: nothing in it
	BEQ.S	.ln
.f:	MOVE.L	A2,A0
	MOVE.L	4.W,A6
	JSR	-258(A6)		; RemHead
	TST.L	D0
	BEQ.S	.ln
	MOVE.L	D0,A0
	MOVE.L	_ChooserBase,A6
	JSR	-42(A6)			; FreeChooserNode
	BRA.S	.f
.ln:	LEA	12(A2),A2
	DBF	D2,.ll
	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS

; ChooserIs: A0 = a gadget. Z set when it is one of the choosers.
ChooserIs:
	MOVEM.L	D0/A1,-(SP)
	LEA	ChooserObjs,A1
	MOVEQ	#MainMenu_CNT-1,D0
.l:	CMPA.L	(A1)+,A0
	DBEQ	D0,.l
	MOVEM.L	(SP)+,D0/A1		; (the flags stay)
	RTS

; ChooserSet: A0 = a chooser, A1 = its window, D1 = a tag, D0 = its data. Set and drawn.
ChooserSet:
	MOVEM.L	D0-D1/A0-A3/A6,-(SP)
	LEA	.tg(PC),A3
	MOVE.L	D1,(A3)
	MOVE.L	D0,4(A3)
	SUB.L	A2,A2
	MOVE.L	_IntuitionBase,A6
	JSR	-660(A6)		; SetGadgetAttrsA
	MOVEM.L	8(SP),A0-A1
	SUB.L	A2,A2
	MOVEQ	#1,D0
	JSR	-432(A6)		; RefreshGList
	MOVEM.L	(SP)+,D0-D1/A0-A3/A6
	RTS
	CNOP	0,4
.tg:	DC.L	0,0,0

; ChooserCode: IDCMP_GADGETUP, D1 = the gadget, D3 = its number in the window: when it is a
; chooser, D2 = its setting (CHOOSER_Selected).
ChooserCode:
	CMP.W	#MainMenu_CNT,D3
	BCC.S	.r
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	LEA	ChooserObjs,A0
	MOVE.L	(A0,D3.W*4),D0
	BEQ.S	.x
	CMP.L	D1,D0
	BNE.S	.x
	MOVE.L	D0,A0
	LEA	.v(PC),A1
	MOVE.L	#$85001005,D0		; CHOOSER_Selected
	MOVE.L	_IntuitionBase,A6
	JSR	-654(A6)		; GetAttr
	MOVE.L	.v(PC),D2
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
.r:	RTS
	CNOP	0,4
.v:	DC.L	0

	CNOP	0,4
ChoTags:
	DC.L	$80030001,0		; GA_Left
	DC.L	$80030003,0		; GA_Top
	DC.L	$80030005,0		; GA_Width
	DC.L	$80030007,0		; GA_Height
	DC.L	$80030010,0		; GA_ID
	DC.L	$85001004,0		; CHOOSER_Labels
	DC.L	$85001005,0		; CHOOSER_Selected
	DC.L	$8003000E,0		; GA_Disabled
	DC.L	$80030016,1		; GA_RelVerify
	DC.L	$80030028,topaz8	; GA_TextAttr
	DC.L	$85001001,1		; CHOOSER_PopUp
	DC.L	$8500100D,1		; CHOOSER_Justification: centred (as the cycle gadgets)
	DC.L	0
CnaTags:
	DC.L	$85001501,0,0		; CNA_Text
ChooserObjs:	DCB.L	MainMenu_CNT,0
	IFD	ChooDbg
ChooDbgV:	DC.L	0,0,0,0
	ENDC
ChooserLists:	DCB.B	MainMenu_CNT*12,0
	ENDC

; -----------------------------------

	IFNE	TestHome
; TestHomeDir (test builds, which sit in drawers under Test): the Insert requester
; opens at the AmiPCEngine drawer, the nearest one at or above PROGDIR: holding
; Originals. Written as a full path, so prefs saved from a test build stay right.
; Nothing found: the prefs' drawer as before. Keeps all registers.
; First choice (13 Dec): Games:Emulators/AmiPCEngine, the A1200's own games drawer. Only at
; the first Insert of a run, so the requester keeps the drawer picked after that.
TestHomeDir:
	TST.B	THDone
	BNE	.r
	ST	THDone
	MOVEM.L	D0-D4/A0-A3/A6,-(SP)
	SUB.L	A1,A1
	MOVE.L	4.W,A6
	JSR	-294(A6)		; FindTask(0)
	MOVE.L	D0,A3
	MOVE.L	184(A3),-(SP)		; pr_WindowPtr
	MOVEQ	#-1,D0
	MOVE.L	D0,184(A3)		; no "Please insert volume Games" requester where there's none
	MOVE.L	_DosBase,A6
	LEA	THTab,A2
.l:	MOVE.L	(A2)+,D4		; the drawer
	BEQ.S	.x
	MOVE.L	(A2)+,D1		; its Originals
	MOVEQ	#-2,D2			; ACCESS_READ
	JSR	-84(A6)			; Lock
	TST.L	D0
	BEQ.S	.l
	MOVE.L	D0,D1
	JSR	-90(A6)			; UnLock
	MOVE.L	D4,D1
	MOVEQ	#-2,D2
	JSR	-84(A6)			; Lock the drawer
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVE.L	#THBuf,D2
	MOVE.L	#$100,D3
	JSR	-402(A6)		; NameFromLock
	MOVE.L	D0,D3
	MOVE.L	D4,D1
	JSR	-90(A6)			; UnLock
	TST.L	D3
	BEQ.S	.x
	LEA	THBuf,A0
	LEA	DirPrefs+$20,A1
	MOVE.W	#$100-1,D0
.c:	MOVE.B	(A0)+,(A1)+
	DBF	D0,.c
.x:	MOVE.L	(SP)+,184(A3)
	MOVEM.L	(SP)+,D0-D4/A0-A3/A6
.r:	RTS
THDone:	DC.B	0
	CNOP	0,4
THTab:	DC.L	THg,THg,THd0,THo0,THd1,THo1,THd2,THo2,THd3,THo3,0
THg:	DC.B	"Games:Emulators/AmiPCEngine",0
THd0:	DC.B	"PROGDIR:",0
THo0:	DC.B	"PROGDIR:Originals",0
THd1:	DC.B	"PROGDIR:/",0
THo1:	DC.B	"PROGDIR:/Originals",0
THd2:	DC.B	"PROGDIR://",0
THo2:	DC.B	"PROGDIR://Originals",0
THd3:	DC.B	"PROGDIR:///",0
THo3:	DC.B	"PROGDIR:///Originals",0
	CNOP	0,4
THBuf:	DS.B	$100
	ENDC

LoadPrefs:
	MOVE.L	#NOMPREFS,D1
	MOVE.L	#1005,D2
	BSR	OpenFile
	BEQ.S	PREFSRET

	MOVE.L	#BufPrefs,D2
	MOVE.L	#BucPrefs,D3
	BSR	ReadFile
	BNE	CloseFile

	BSR	CloseFile
	LEA	BufPrefs,A0
	CMP.L	#"AmiN",(A0)
	BNE.S	PREFSRET
	CMP.L	#"Fv01",4(A0)		; Versión
	BEQ.S	PREFSOK
PREFSRET:
	RTS

	CNOP	0,4
PREFSOK:
	MOVE.L	#"Fv01",4(A0)		; Versión
	LEA	DirPrefs,A1
	MOVE.W	#BucPrefs-1,D0
COPIPREFS:
	MOVE.B	(A0)+,(A1)+
	DBF	D0,COPIPREFS
	CMP.L	#"Snd1",DirPrefs+$120
	BEQ.S	PREFSSND
	MOVE.L	#"Snd1",DirPrefs+$120	; a file from before 3.2: Paula, AHI's default mode
	CLR.L	DirPrefs+$124
	CLR.L	DirPrefs+$128
PREFSSND:
	RTS


; ------------------------------------------

	IFEQ	NO_BRAMSAVE
; Backup RAM, one 8 KB file per game: PROGDIR:Saves/<ROM name>.bup. Read before Power ON, written
; when a game returns to the menu and has changed it (the OS is frozen during play). A game that
; never changes it gets no file. Embedded test builds have no FileNom, so no saves.
; A CD game's file is named after its .cue; while a disc has none, its backup RAM starts from
; 2.2's shared file (BramShared), so a save made with 2.2 carries over.
	CNOP	0,4
BramLoad:
	SF	BramGot
	IFEQ	NO_MENU2
	SF	BramWrote		; "Game saved" holds from this Power ON on, not just one play stretch
	ENDC
	BSR	BramMkName
	TST.B	BramName
	BEQ.S	.ret
	MOVE.L	#BramName,D1
	IFEQ	NO_CD|NO_CDBRAM1
	SF	BramOld
.try:
	ENDC
	MOVE.L	#1005,D2
	BSR	OpenFile
	IFEQ	NO_CD|NO_CDBRAM1
	BEQ.S	.old
	ELSE
	BEQ.S	.ret
	ENDC
	MOVE.L	#BramDisk,D2
	MOVE.L	#8*1024,D3
	BSR	ReadFile
	SEQ	BramGot			; a short file counts as no save
	BSR	CloseFile
.ret:	RTS
	IFEQ	NO_CD|NO_CDBRAM1
.old:	TST.B	CdOn			; a disc without its own file: 2.2's shared one, once
	BEQ.S	.ret
	TST.B	BramOld
	BNE.S	.ret
	ST	BramOld
	MOVE.L	#BramShared,D1
	BRA.S	.try
	ENDC

	CNOP	0,4
BramSave:
	TST.B	BramName
	IFEQ	StOff
	BEQ	.ret			; (StBupKeep's call below: out of a short branch's reach)
	ELSE
	BEQ.S	.ret
	ENDC
	IFNE	BramPoke
	ADDQ.B	#1,SRAM+$1F08		; (test builds) a byte past the CD's 2 KB changed: always a write
	ENDC
	LEA	SRAM,A0
	LEA	BramDisk,A1
	MOVE.W	#((8*1024)/4)-1,D0
.cmp:	CMPM.L	(A0)+,(A1)+
	DBNE	D0,.cmp
	BEQ.S	.ret
	MOVE.L	#BramDir,D1
	MOVE.L	_DosBase,A6
	JSR	-$78(A6)		; CreateDir (fails if it's there, that's fine)
	MOVE.L	D0,D1
	BEQ.S	.noDir
	JSR	-$5A(A6)		; UnLock
.noDir:
	IFEQ	StOff
	JSR	StBupKeep		; after a state load: the .bup as it was -> .bup.old first
	BNE.S	.err
	ENDC
	IFEQ	StOff
	LEA	BramName,A0		; the save goes in <name>.tmp first, then in the .bup's place: a full
	LEA	BramTmp(PC),A1		; disk or a write error leaves the old .bup as it was
.tmp:	MOVE.B	(A0)+,(A1)+
	BNE.S	.tmp
	MOVE.L	#".tmp",-5(A1)
	LEA	SRAM,A0
	MOVE.L	#8*1024,D0
	LEA	BramTmp(PC),A2
	LEA	BramName(PC),A3
	JSR	StPutFile
	TST.L	D0
	BNE.S	.err
	ELSE
	MOVE.L	#BramName,D1
	MOVE.L	#1006,D2
	BSR	OpenFile
	BEQ.S	.err
	MOVE.L	#SRAM,D2
	MOVE.L	#8*1024,D3
	BSR	WriteFile
	BNE.S	.err
	BSR	CloseFile
	ENDC
	IFEQ	NO_MENU2
	ST	BramWrote
	ENDC
	LEA	SRAM,A0
	LEA	BramDisk,A1
	MOVE.W	#((8*1024)/4)-1,D0
.copy:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.copy
.ret:	RTS
.err:	BSR	CloseFile
	LEA	tErSaveBram(PC),A0
	BRA	ImpError

; BramName from FileNom without its path and extension. A name over BramMax (FFS allows 30 with
; ".bup") keeps its first 21 characters and gets a 4-digit hash, so similar long names stay apart.
BramMax=26
	CNOP	0,4
BramMkName:
	CLR.B	BramName
	LEA	FileNom(PC),A0
	IFEQ	NO_CD
	IFEQ	NO_CDBRAM1
	TST.B	CdOn			; a CD game: named after its .cue
	BEQ.S	.hu
	LEA	CdCueName,A0
	ELSE
	TST.B	CdOn			; CD games share one BRAM, as on the machine
	BEQ.S	.hu
	LEA	CdBramNom,A0
	ENDC
.hu:
	ENDC
	MOVE.L	A0,A1			; A1 base name
	SUB.L	A2,A2			; A2 its last dot
.scan:	MOVE.B	(A0)+,D0
	BEQ.S	.end
	CMP.B	#"/",D0
	BEQ.S	.sep
	CMP.B	#":",D0
	BEQ.S	.sep
	CMP.B	#".",D0
	BNE.S	.scan
	LEA	-1(A0),A2
	BRA.S	.scan
.sep:	MOVE.L	A0,A1
	SUB.L	A2,A2
	BRA.S	.scan
.end:	SUBQ.L	#1,A0
	MOVE.L	A2,D0
	BEQ.S	.noExt
	MOVE.L	A2,A0
.noExt:	MOVE.L	A0,D1
	SUB.L	A1,D1			; D1 length
	BEQ.S	.ret
	LEA	BramName,A2
	LEA	BramDir(PC),A0
.dir:	MOVE.B	(A0)+,(A2)+
	BNE.S	.dir
	MOVE.B	#"/",-1(A2)
	CMP.L	#BramMax,D1
	BHI.S	.long
	SUBQ.W	#1,D1
.short:	MOVE.B	(A1)+,(A2)+
	DBF	D1,.short
	BRA.S	.ext
.long:	MOVEQ	#0,D2
	MOVE.L	A1,A0
	SUBQ.W	#1,D1
.hash:	MULU	#31,D2
	MOVEQ	#0,D0
	MOVE.B	(A0)+,D0
	ADD.W	D0,D2
	DBF	D1,.hash
	MOVEQ	#21-1,D1
.head:	MOVE.B	(A1)+,(A2)+
	DBF	D1,.head
	MOVE.B	#"_",(A2)+
	MOVEQ	#4-1,D1
.hex:	ROL.W	#4,D2
	MOVE.W	D2,D0
	AND.W	#15,D0
	MOVE.B	.digits(PC,D0.W),(A2)+
	DBF	D1,.hex
.ext:	MOVE.L	#".bup",(A2)+
	CLR.B	(A2)
.ret:	RTS
.digits:	DC.B	"0123456789abcdef"

	IFEQ	NO_MENU2
; The Backup RAM text in the menu: BramFind after Insert, BramAfter back from play, the ROM
; size, this text and the file name printed again (MainMenuText9's chain).
BramFind:
	SF	BramWrote		; another game: nothing of its saved yet
	BSR	BramMkName
	LEA	tBramNone(PC),A0
	TST.B	BramName
	BEQ.S	.set
	MOVE.L	#BramName,D1
	MOVEQ	#-2,D2			; ACCESS_READ
	MOVE.L	_DosBase,A6
	JSR	-84(A6)			; Lock (A0 is not kept: the text is picked after it)
	MOVE.L	D0,D1
	BEQ.S	.none
	JSR	-90(A6)			; UnLock
	LEA	tBramFound(PC),A0
	BRA.S	.set
.none:
	IFEQ	NO_CD|NO_CDBRAM1
	TST.B	CdOn			; a disc: 2.2's shared file counts too (BramLoad starts from it)
	BEQ.S	.none2
	MOVE.L	#BramShared,D1
	MOVEQ	#-2,D2
	JSR	-84(A6)			; Lock
	MOVE.L	D0,D1
	BEQ.S	.none2
	JSR	-90(A6)			; UnLock
	LEA	tBramFound(PC),A0
	BRA.S	.set
.none2:
	ENDC
	LEA	tBramNone(PC),A0
.set:	MOVE.L	A0,MainMenuText11+$C
	RTS
BramAfter:
	LEA	tBramSaved(PC),A0
	TST.B	BramWrote
	BNE.S	.set
	LEA	tBramLoaded(PC),A0
	TST.B	BramGot
	BNE.S	.set
	LEA	tBramNone(PC),A0
.set:	MOVE.L	A0,MainMenuText11+$C
PrintCartTexts:
	move.l  _IntuitionBase,a6
	move.l  MainMenuWnd,a0
	move.b  54(a0),d0
	ext.w   d0
	move.b  55(a0),d1
	ext.w   d1
	move.l  50(a0),a0
	lea	MainMenuText9,a1
	TallITextM
	RTS
tBramDash:	DC.B	"-                        ",0
tBramNone:	DC.B	"No save file yet         ",0
tBramFound:	DC.B	"Save file found          ",0
tBramLoaded:	DC.B	"Save file loaded         ",0
tBramSaved:	DC.B	"Game saved (Saves drawer)",0
BramWrote:	DC.B	0
	EVEN
	ENDC
BramDir:	DC.B	"PROGDIR:Saves",0
	IFEQ	NO_CD|NO_CDBRAM1
BramShared:	DC.B	"PROGDIR:Saves/CD-ROM System.bup",0
BramOld:	DC.B	0
	ENDC
BramGot:	DC.B	0
	EVEN
BramName:	DS.B	50
BramTmp:	DS.B	50
	CNOP	0,4
	ENDC

SavePrefs:
	BSR	ActuPrefs

	MOVE.L	#NOMPREFS,D1
	MOVE.L	#1006,D2
	BSR	OpenFile
	BEQ.S	ERDEVICE2

	MOVE.L	#DirPrefs,D2
	MOVE.L	#BucPrefs,D3
	BSR	WriteFile
	BNE.S	ERDEVICE2

	BSR	CloseFile
	RTS

	CNOP	0,4
ERDEVICE2:
	BSR	CloseFile
	LEA	tErSavePrefs(PC),A0
	BRA	ImpError
	RTS

	CNOP	0,8
NOMPREFS:
	DC.B	"S:AmiPC-Engine.prefs",0,0,0,0

; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
	CNOP	0,8
DirPrefs:
	DC.B	"AmiNFv01"	; $00 - ID
	IFEQ	NO_MENU2
	DC.B	$00		; $08 - port 2's pad (0 joystick, 1 none, 2 CD32 pad, 3 joypad)
	ELSE
	DC.B	$01		; $08 - JoyType
	ENDC
	DC.B	$FF		; $09 - Black Border
	DC.B	$00		; $0A - Ask for Reset
	DC.B	$00		; $0B - Auto-load Battery
	DC.B	$00		; $0C - Auto-save Battery
	DC.B	$00		; $0D - Overwrite
	DC.B	$00		; $0E - Use UnPack.library
	IFEQ	NO_PALDEF
	DC.B	$01		; $0F - Screen mode (1 = NTSC 60 Hz)
	ELSE
	DC.B	$00		; $0F - Screen mode
	ENDC
	DC.B	$00		; $10 - Inter
	DC.B	$00		; $11 - Refresh
	DC.W	$00		; $12 - Emulation Speed
	DC.B	$00		; $14 - No illogical moves
	IFEQ	ScanOff
	DC.B	SCANDEF		; $15 - RTG scanlines: 0 Off, 1/2/3 = 25/50/75%, 4 Blended, 5 Blended light, 6 Blended strong
	ELSE
	DC.B	$00		; $15 -
	ENDC
	DC.B	$00		; $16 - port 1's pad (NO_MENU2=0: 0 none, 1 joystick, 2 CD32 pad, 3 joypad)

	DC.B	$00		; $17 - Display (NO_MENU2=0: 0 AGA, else RTG)
	DC.L	$00		; $18 - RTG play mode (ModeID, 0 = automatic; RtgModeUse)
	DC.B	$00		; $1C - Sound (NO_MENU2=0, NO_MIXCUT=1): 0 Original stereo (Paula voices), 1 Full channel mix (the software mix)
	DC.B	$00		; $1D - Sound tone (NO_MENU2=0): 0 Soft (the default, also for older prefs files), 1 Bright, 2 Warm
	IFNE	CdmTest
	DC.B	1,0		; $1E - CD music (NO_CDMOFF=0): 0 on, 1 off; $1F - Centred in both speakers (NO_TWINTICK=0): 0 on, 1 off
	ELSE
	DC.B	0,0		; $1E - CD music (NO_CDMOFF=0): 0 on, 1 off; $1F - Centred in both speakers (NO_TWINTICK=0): 0 on, 1 off
	ENDC

	IFEQ	NO_HOMEDIR
	DC.B	"PROGDIR:Homebrew"	; $20 - the ROM drawer that comes with the emulator
	DS.B	$100-16
	ELSE
	DC.B	"Cartridges"	; $20
	DS.B	$100-10
	ENDC

	DC.B	"Snd1"		; $120 - $124-$12B are set (older files have text here: LoadPrefs makes the defaults)
	DC.L	0		; $124 - AHI mode (AhiOpt, the Sound menu's AHI mode): 0 = AHI Prefs' default mode
	DC.B	0		; $128 - Sound output (AhiOpt): 0 Paula (the default), 1 AHI
	DC.B	0,0,0		; $129 -
	DC.B	" -> AmiPC-Engine prefs <- ",0
	CNOP	0,4
FinPrefs:
BucPrefs=FinPrefs-DirPrefs
	IFNE	BucPrefs-$148
	FAIL	the prefs file must stay $148 bytes (older versions read that many)
	ENDC
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-
	DS.L	6
	CNOP	0,8
BufPrefs:
	DS.B	BucPrefs
	DS.L	6
; -=-=-=-==-=-=-=-==-=-=-=-=-=-=-=-=-=-=-=-=-=-


; ------------------------------------------
; ******************************************
; ------------------------------------------



; ------------------------------------------
; ******************************************
; ------------------------------------------


; ------------------------------------------
; ******************************************
; ------------------------------------------
; ------------------------------------------
; ------------------------------------------
; ------------------------------------------


; -----------------------------------
	IFEQ	NO_MENUMID
; -----------------------------------
; The native menu screen (640x212) in the middle of what the chipset shows; its border has the screen's colour 0, so
; that area can be seen: hires pixels -71 to 684, lines 26-311 at 50 Hz, 22-261 at 60 Hz, the screen opens on line 44.
; The same place in the other emulators' AGA menus. A menu on an RTG screen stays.
; MenuPlace: Power ON / Continue, before BEAMCON0 changes; D1.W = its new value (0 = 60 Hz): the menu comes back at the
; game's rate. Done here, not on the way back: moving a screen makes the OS set BEAMCON0 to the screen's own mode.
; MenuPlaceNew: the screen has just opened; the rate comes from the beam. Both keep all registers.
MENUX = -14
MENUY60 = -8
MENUY50 = 19
	CNOP	0,4
MenuPlaceNew:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	IFEQ	NO_RTG
	TST.B	RtgMenuOn
	BNE.S	.x
	ENDC
	BSR	MenuWait		; the new screen's mode is on
	MOVEQ	#0,D1			; the highest beam line of 5 fields
	MOVEQ	#0,D2			; the line before
	MOVEQ	#5,D3
	MOVE.L	#1000000,D4		; (no beam: give up)
.p:	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	D1,D0
	BLS.S	.m
	MOVE.W	D0,D1
.m:	CMP.W	D2,D0
	BCC.S	.s
	SUBQ.W	#1,D3
.s:	MOVE.W	D0,D2
	SUBQ.L	#1,D4
	BEQ.S	.e
	TST.W	D3
	BNE.S	.p
.e:	CMP.W	#270,D1
	SCC	D1
	EXT.W	D1			; 0 = 60 Hz
	BSR	MenuPlace
.x:	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS

; D2 = the menu's line at 50 Hz: MENUY50, but 0 while another chipset screen (an AGA Workbench) is open: it would show in
; the lines left free above the menu. Changes D0-D1/A0-A1 only (and D2).
MenuBehind:
	MOVEM.L	D3/A2-A3/A6,-(SP)
	MOVEQ	#0,D2
	LEA	MenuGfxN(PC),A1
	MOVEQ	#39,D0
	MOVE.L	4.W,A6
	JSR	-552(A6)		; OpenLibrary
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A3
	MOVE.L	_IntuitionBase,A6
	MOVEQ	#0,D0
	JSR	-414(A6)		; LockIBase
	MOVE.L	D0,D3
	MOVEQ	#MENUY50,D2
	MOVE.L	60(A6),A2		; ib_FirstScreen
	MOVE.L	A3,A6
.s:	MOVE.L	A2,D0
	BEQ.S	.e
	CMP.L	Scr,D0
	BEQ.S	.n
	LEA	44(A2),A0		; sc_ViewPort
	JSR	-792(A6)		; GetVPModeID
	CMP.L	#$00100000,D0		; the chipset's modes are below, the graphics cards' above
	BCC.S	.n
	MOVEQ	#0,D2
	BRA.S	.e
.n:	MOVE.L	(A2),A2			; sc_NextScreen
	BRA.S	.s
.e:	MOVE.L	D3,A0
	MOVE.L	_IntuitionBase,A6
	JSR	-420(A6)		; UnlockIBase
	MOVE.L	A3,A1
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
.x:	MOVEM.L	(SP)+,D3/A2-A3/A6
	RTS
MenuGfxN:
	DC.B	"graphics.library",0
	CNOP	0,4

MenuWait:				; 80 ms
	MOVE.L	_DosBase,A6
	MOVEQ	#4,D1
	JMP	-198(A6)		; Delay

	CNOP	0,4
MenuPlace:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	IFEQ	NO_RTG
	TST.B	RtgMenuOn
	BNE.S	.x
	TST.B	RtgWant			; an RTG game: the OS brings the menu back at 50 Hz
	BEQ.S	.aga
	MOVEQ	#$20,D1
.aga:
	ENDC
	MOVEQ	#MENUY60,D2
	TST.W	D1
	BEQ.S	.y
	BSR	MenuBehind
.y:	MOVE.L	Scr,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	CMP.W	10(A0),D2		; sc_TopEdge
	BNE.S	.go
	CMP.W	#MENUX,8(A0)		; sc_LeftEdge
	BEQ.S	.x
.go:
	MOVE.L	_IntuitionBase,A6
	CMP.W	#39,20(A6)		; ScreenPosition: V39
	BCS.S	.x
	MOVEQ	#1+4,D0			; SPOS_ABSOLUTE, SPOS_FORCEDRAG (off the top and the left: needs the SA_DClip of ScreenTags)
	MOVEQ	#MENUX,D1
	MOVEQ	#0,D3
	MOVEQ	#0,D4
	JSR	-792(A6)		; ScreenPosition
	BSR	MenuWait		; the move (and the OS's BEAMCON0) done before the caller's own
.x:	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS
	ENDC

; -----------------------------------
	CNOP	0,4
SETPAL:
	MOVE.W	#$20,$DFF1DC
	RTS
; -----------------------------------
	CNOP	0,4
SETNTSC:
	MOVE.W	#0,$DFF1DC
	RTS
; -----------------------------------
	CNOP	0,4
MC68020:
	MOVE.L	$4.w,A0
	MOVE.B	$129(A0),D0
	SMI	EsUn060

	AND.B	#$8E,D0
	BNE.S	MC68020RET

NoAGA2:
	MOVEM.L	MCeros(PC),D0-D7/A0-A6
	JSR	OpenMC68020Window
	LEA	MC68020PUNTS,A1
	BSR	Control
	JSR	CloseMC68020Window
MC68020RET:
	MOVEQ	#-1,D0
	RTS
MC68020SALIR:
	ADD.W	#16+4,SP
	JSR	CloseMC68020Window
	MOVEQ	#0,D0
	RTS

; -----------------------------------
	CNOP	0,4
MiraAGA:
	LEA	$DFF000,A6
	MOVE.W	$7C(A6),D1
	MOVE.W	#30-1,D3
BucAGA2:
	MOVE.W	$7C(A6),D2
	CMP.B	D2,D1
	BNE	NoAGA2
	DBF	D3,BucAGA2
	ORI.B	#$F0,D1
	CMPI.B	#$F8,D1
	BNE	NoAGA2
	MOVEQ	#-1,D0
	RTS
	IFEQ	OcsRtgOff
; AgaCheck: as MiraAGA, but no window without AGA when RTG is on (the RTG picture needs no AGA).
; Jumps into MiraAGA, so the stack is as for BSR MiraAGA (MC68020SALIR unwinds it).
AgaCheck:
	TST.B	SinAGA
	BEQ	MiraAGA
	TST.B	RtgWant
	BEQ	MiraAGA
	MOVEQ	#-1,D0
	RTS
; ChipAga: SinAGA = $FF without an AGA chipset (Lisa ID as MiraAGA reads it), 0 with one.
ChipAga:
	MOVEM.L	D1-D3/A0,-(SP)
	LEA	$DFF000,A0
	MOVE.W	$7C(A0),D1
	MOVE.W	#30-1,D3
.l:	MOVE.W	$7C(A0),D2
	CMP.B	D2,D1
	BNE.S	.no
	DBF	D3,.l
	ORI.B	#$F0,D1
	CMPI.B	#$F8,D1
	BNE.S	.no
	SF	SinAGA
	BRA.S	.x
.no:	ST	SinAGA
.x:	MOVEM.L	(SP)+,D1-D3/A0
	RTS
SinAGA:	DC.B	0
	ENDC

; ------------------------------------------
; ******************************************
; ------------------------------------------

;	--------------------------
;	Refresca el Relog interno.
;	--------------------------

	CNOP	0,8
RefrescaReloj:
	LEA	battclockreso(PC),A1
	MOVE.L	$4.w,A6
	JSR	-$1F2(A6)		; Open Resource.
	MOVE.L	D0,A2
	MOVE.L	A2,D0
	BEQ.S	RefRelFin

	LEA	TimeBuffer(PC),A1
	LEA	timerdevice(PC),A0
	MOVEQ	#0,D0
	MOVE.L	D0,D1
	JSR	-$1BC(A6)		; Open Device.
	MOVE.L	D0,D6
	BNE.S	RefRelFin


	MOVEQ	#0,D7
	MOVEQ	#0,D0
	LEA	TimeBuffer(PC),A0
	MOVE.W	D0,$8(A0)
	SUB.L	A1,A1
	MOVE.L	A1,$A(A0)
	MOVE.L	A1,$E(A0)
	CLR.L	$24(A0)

	MOVE.L	A2,A6
	JSR	-$C(A6)
	LEA	TimeBuffer(PC),A0
	MOVE.L	D0,$20(A0)
	MOVE.W	#$B,$1C(A0)
	MOVE.L	A0,A1
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; DoIO.

	LEA	TimeBuffer(PC),A1
;	MOVE.L	$4.w,A6
	JSR	-$1C2(A6)		; Close Device.
RefRelFin:
	RTS

	CNOP	0,8
battclockreso:	DC.B	'battclock.resource',0,0
timerdevice:	DC.B	'timer.device',0,0

	CNOP	0,8
TimeBuffer:	DS.B	$30
	CNOP	0,4

; ------------------------------------------
; ******************************************
; ------------------------------------------

LongFile:
	MOVE.L	#FileNom,D1
	MOVEQ	#-2,D2
	MOVE.L	_DosBase,A6
	JSR	-$54(A6)		; Lock
	TST.L	D0
	BEQ.S	LONGFILER
	MOVE.L	D0,-(SP)

	MOVE.L	D0,D1
	move.L	#Examine,d2
	MOVE.L	_DosBase,A6
	JSR	-$66(A6)		; Examine

	MOVE.L	(SP)+,D1
	JSR	-$5A(A6)		; UnLock

	MOVE.L	Examine+$7C,D0
LONGFILER:
	RTS

; -----------------------------------

OpenFile:
	MOVE.L	_DosBase,A6
	JSR	-30(A6)			; OPEN
	MOVE.L	D0,DisBase
	RTS
CloseFile:
	MOVE.L	_DosBase,A6
	MOVE.L	DisBase,D1
	BEQ.S	NoCloseFile
	JSR	-36(A6)			; CLOSE
	CLR.L	DisBase
NoCloseFile:
	RTS
WriteFile:
	MOVE.L	_DosBase,A6
	MOVE.L	DisBase,D1
	MOVE.L	D3,-(SP)
	IFNE	InsTest
	TST.B	InsTFull
	BEQ.S	.tw
	LSR.L	#1,D3			; (test builds) the disk fills up half way
.tw:
	ENDC
	JSR	-48(A6)			; WRITE
	MOVE.L	(SP)+,D3
	CMP.L	D0,D3
	RTS
ReadFile:
	MOVE.L	_DosBase,A6
	MOVE.L	DisBase,D1
	MOVE.L	D3,-(SP)
	JSR	-42(A6)			; READ
	MOVE.L	(SP)+,D3
	CMP.L	D0,D3
	RTS

; -----------------------------------
	CNOP	0,4
PONOM:
	MOVE.L	A1,A2
NTXTYA0:
	TST.B	(A2)
	BEQ.S	COPYNOM2
	MOVE.B	#" ",(A2)+
	BRA.S	NTXTYA0
	CNOP	0,4
COPYNOM2:
	MOVE.B	(A0)+,D0
	BEQ.S	PONOMS
	TST.B	(A1)
	BEQ.S	PONOMS
	MOVE.B	D0,(A1)+
	BRA.S	COPYNOM2
PONOMS:	RTS
; -----------------------------------
	CNOP	0,4
CopyNom:
	MOVE.B	(A0)+,(A1)+
	DBEQ	D0,CopyNom
	RTS
; -----------------------------------
	CNOP	0,4
ArreglaNom:
	LEA	FileNom(PC),A1
	MOVE.W	#$100-1,D0
	MOVE.L	8(A2),A0
	TST.B	(A0)
	BEQ.S	ArrglNom
	BSR	CopyNom
	SUBQ	#1,A1
	CMP.B	#":",-1(A1)
	BEQ.S	ArrglNom
	MOVE.B	#"/",(A1)+
ArrglNom:
	MOVE.W	#$100-1,D0
	MOVE.L	4(A2),A0
	BSR	CopyNom
	RTS
; -----------------------------------



; -----------------------------------
;	Pasa Decimal  &  Pasa Hexa v1.0
;	(PD)  Juan Antonio Gomez Galvez
;	(Codigo texto para DEVPAC II),(3-X-92)

;	- D0=Numero que se va a pasar a decimal.
;	- Resultado: D0 y A0 tienen el puntero del buffer
;	  de los numeros en ASCII en decimal.  (10 bytes)

PASDEC:
	LEA	DSUMA(PC),A0
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.W	(A0)+

	MOVE.W	#$08-1,D1
	LEA	DATOSSUMA(PC),A0
SUMBUC01:
	MOVEM.L	D0-D1/A0,-(SP)
	AND.L	#$000F,D0
	TST.B	D0
	BEQ	SUMCON00
SUMBUC02:
	MOVEM.L	D0/A0,-(SP)
	LEA	DSUMA(PC),A1
	BSR	SUMDEC
	MOVEM.L	(SP)+,D0/A0
	SUBQ.B	#$01,D0
	BNE.S	SUMBUC02
SUMCON00:
	MOVEM.L	(SP)+,D0-D1/A0
	LSR.L	#$04,D0
	ADD.L	#$0A,A0
	DBF	D1,SUMBUC01

	LEA	DSUMA(PC),A0
	ADD.L	#$30303030,(A0)+
	ADD.L	#$30303030,(A0)+
	ADD.W	#$3030,(A0)+

	LEA	DSUMA(PC),A0
SUMBUC03:
	TST.B	(A0)
	BEQ	SUMCON01
	MOVE.B	(A0),D0
	CMP.B	#$30,D0
	BNE.S	FINRET
	MOVE.B	#$20,(A0)+
	BRA	SUMBUC03
SUMCON01:
	MOVE.B	#"0",-(A0)
	BRA.S	FINRET
SUMDEC:
	MOVEQ.L	#$0A-1,D1
	ADD.L	#$0A,A0
	ADD.L	#$0A,A1
SUMBUC00:
	MOVE.B	-(A0),D3
	ADD.B	D3,-(A1)
	MOVE.B	(A1),D0
	SUB.B	#$0A,D0
	BCS.S	SUMBIEN00
	MOVE.B	D0,(A1)
	ADD.B	#$01,-1(A1)
	DBF	D1,SUMBUC00
	RTS
SUMBIEN00:
	CLR.L	D0
	DBF	D1,SUMBUC00
	RTS
FINRET:
	LEA	DSUMA(PC),A0
	MOVE.L	A0,D0
	RTS


;	- A0 el puntero del buffer de los
;	  numeros en ASCII en decimal. (10 bytes)
;	- Resultado: D0=Numero en hexadecimal.

PASHEX:
	CLR.L	D5
	LEA	PUNTERO(PC),A1
	MOVE.L	A0,(A1)
	MOVEQ.L	#$0A-1,D0
PASBUC02:
	SUB.B	#$30,(A0)+
	BCC.S	PASCON00
	CLR.B	-$01(A0)
PASCON00:
	CMP.B	#$0A,-$01(A0)
	BLT.S	PASCON01
	CLR.B	-$01(A0)
PASCON01:
	DBF	D0,PASBUC02
	MOVE.L	PUNTERO(PC),A0
	LEA	FDATOSSUMA(PC),A1
	MOVEQ.L	#$08-1,D4
	MOVE.L	#$10000000,D3
PHEBUC01:
	MOVEQ.L	#-1,D7
PHEBUC00:
	ADD.L	#$01,D7
	BSR	COPY1
	BSR	RESTAD
	CMP.B	#$09,D0
	BNE.S	PHEBUC00
	BSR	COPY2
	CLR.L	D6
	TST.L	D7
	BEQ.S	PHECON00
PHEBUC02:
	ADD.L	D3,D6
	SUB.L	#$01,D7
	BNE.S	PHEBUC02
	ADD.L	D6,D5
PHECON00:
	LSR.L	#$04,D3
	SUB.L	#$0A,A1
	DBF	D4,PHEBUC01
	MOVE.L	D5,D0
	RTS
COPY1:
	MOVE.L	PUNTERO(PC),A6
	LEA	DSUMA2(PC),A5
COPCON00:
	MOVE.L	(A6)+,(A5)+
	MOVE.L	(A6)+,(A5)+
	MOVE.W	(A6)+,(A5)+
	RTS
COPY2:
	MOVE.L	PUNTERO(PC),A5
	LEA	DSUMA2(PC),A6
	BRA.S	COPCON00
RESTAD:
	MOVEM.L	A0-A1,-(SP)
	ADD.L	#$0A,A0
	ADD.L	#$0A,A1
	CLR.L	D0
	ROXR.L	#$1,D0		; FLAG X=0
	MOVE.L	#$0A-1,D0
RESBUC00:
	SBCD.B	-(A1),-(A0)
	AND.B	#$0F,(A0)
	DBF	D0,RESBUC00
	MOVE.B	(A0),D0
	MOVEM.L	(SP)+,A0-A1
	RTS

	DC.L	0
DSUMA:
	DS.B	$0A
	DC.L	0
DSUMA2:
	DS.B	$0A
	DC.L	0
DATOSSUMA:
	DC.B	0,0,0,0,0,0,0,0,0,1
	DC.B	0,0,0,0,0,0,0,0,1,6
	DC.B	0,0,0,0,0,0,0,2,5,6
	DC.B	0,0,0,0,0,0,4,0,9,6
	DC.B	0,0,0,0,0,6,5,5,3,6
	DC.B	0,0,0,1,0,4,8,5,7,6
	DC.B	0,0,1,6,7,7,7,2,1,6
FDATOSSUMA:
	DC.B	0,2,6,8,4,3,5,4,5,6
	DC.L	0
PUNTERO:
	DC.L	0

;	Fin del codigo texto.

; -----------------------------------

DisMouse:
	TST.L	MainMenuWnd(PC)
	BEQ.S	NoDisMouse
	TST.L	WREQBASE
	BEQ.S	SiDisMouse
NoDisMouse:
	RTS
SiDisMouse:
	MOVEQ	#$70,D0
	MOVE.L	#$10001,D1
	MOVE.L	$4.W,A6
	JSR	-$2AC(A6)		; AllocVec
	MOVE.L	D0,VECBASE
	BEQ.S	ERVEC
	MOVE.L	D0,A0
	MOVE.L	MainMenuWnd(PC),A1
	MOVE.L	_IntuitionBase(PC),A6
	JSR	-$F0(A6)		; Request
ERVEC:
	MOVE.L	D0,WREQBASE
PBUSY:
	MOVE.L	MainMenuWnd(PC),A0
	LEA	BUSYGFX,A1
	MOVE.L	#16,D0
	MOVE.L	#16,D1
	MOVEQ	#0,D2
	MOVEQ	#0,D3
	MOVE.L	_IntuitionBase,A6
	JMP	-$10E(A6)
; --------------------------------------------------------
EnaMouse:
	TST.L	WREQBASE
	BEQ.S	ERVEC3
	MOVE.L	VECBASE(PC),A0
	MOVE.L	MainMenuWnd(PC),A1
	MOVE.L	_IntuitionBase,A6
	JSR	-$78(A6)		; EndRequest
ERVEC3:
	MOVE.L	VECBASE(PC),D0
	BEQ.S	ERVEC2
	MOVE.L	D0,A1
	MOVE.L	$4.W,A6
	JSR	-$2B2(A6)		; FreeVec
ERVEC2:
	CLR.L	VECBASE
	CLR.L	WREQBASE
PNORM:
	MOVE.L	MainMenuWnd(PC),A0
	MOVE.L	_IntuitionBase,A6
	JMP	-$3C(A6)

	CNOP	0,4
VECBASE:DC.L	0
WREQBASE:DC.L	0
; -----------------------------------

; -----------------------------------


; -----------------------------------
TxtPrint:
	move.b  54(a0),d0
	ext.w   d0
	move.b  55(a0),d1
	ext.w   d1
	move.l  50(a0),a0
	move.l  _IntuitionBase,a6
	TallITextM
	RTS
; -----------------------------------	; D0.l = 0 On
	CNOP	0,4			; D0.l = 1 Off
GadsOnOff:
	MOVE.L	D0,OnOffTAGS+4
	MOVE.L	(A0),A0
	IFEQ	ChoosOff
	BSR	ChooserIs
	BNE.S	.gt
	MOVE.L	#$8003000E,D1		; GA_Disabled
	BRA	ChooserSet
.gt:
	ENDC
	SUB.L	A2,A2
	LEA	OnOffTAGS(PC),A3
	MOVE.L	_GadToolsBase(PC),A6
	JSR	-$2A(A6)
	RTS
	CNOP	0,4
OnOffTAGS:
	DC.L    $8003000E,1
	DC.L	0,0
; -----------------------------------
UpdateTag:
	MOVEM.L	D0-D1/A0,-(SP)
	MOVE.W	D1,D0
	MOVE.W	D2,D1
	BSR	SetGadgetValue
	MOVEM.L	(SP)+,D0-D1/A0

	MOVE.L	([iWnd.w,A0]),A1
	LEA	([iGadgets.w,A0],D2.w*4),A0

	MOVE.L	D0,.tagData
	MOVE.L	D1,.tagData+4
	MOVE.L	(A0),A0
	SUB.L	A2,A2
	LEA	.tagData(PC),A3
	MOVE.L	_GadToolsBase,A6
	JSR	-$2A(A6)
	RTS
	CNOP	0,4
.tagData:
	DC.L    0,0
	DC.L	0,0
; -----------------------------------

; <=-----------------------=>

; A0:xxxPunts
; A1:Dir TagListBase
; D0=Número de gadget
; D1=Número de Tag a modificar
; D2=Dato a modificar.
	CNOP	0,4
OverrideTag:
	CMP.L	#$8008000F,D1
	BNE.S	.noGadgetValue

	MOVEM.L	D0/D1,-(SP)
	MOVE.W	D0,D1
	MOVE.W	D2,D0
	BSR	SetGadgetValue
	MOVEM.L	(SP)+,D0/D1
.noGadgetValue:
.loop1:
	TST.W	D0
	BEQ.S	.skip
.loop2:
	TST.L	(A1)+
	DBNE	D0,.loop1
	ADDQ	#4,A1
	BRA.S	.loop2
.skip:
	TST.L	(A1)
	BEQ.S	.ret
	CMP.L	(A1)+,D1
	BEQ.S	.over
	ADDQ	#4,A1
	BRA.S	.skip
.over:
	MOVE.L	D2,(A1)+
.ret:
	RTS

; <=-----------------------=>
	CNOP	0,4
Centrar:
	TST.L	(A0)
	BNE.S	MIRACERO
	RTS
MIRACERO:
	MOVE.L	(A0)+,A2
	MOVE.L	(A0)+,D1
	MOVE.L	$C(A2),A1
	MOVEQ	#0,D0
MIRACEROB:
	ADDQ.W	#1,D0
	TST.B	(A1)+
	BNE.S	MIRACEROB
	SUBQ.W	#1,D0
	LSL.W	#3,D0
	SUB.W	D0,D1
	LSR.W	#1,D1
	MOVE.W	D1,4(A2)
	BRA.S	Centrar
; <=-----------------------=>

; <=-------------------------------------------------------=>
;	 Rutina de control de lectura de Gadgets.
;	<= -------------------------------------=>
;	    A1 = SaltosGadgets.	; Para salir hacer:  ADD.L  #16+4,SP
;	-12(A1)= Window Handle.
;	 -8(A1)= Punteros Gadgets.
;	 -4(A1)= Nº de Gadgets-1
	CNOP	0,8
Control:
	IFEQ	NO_LUPA
	CMP.L	#MainMenuPunts,A1
	BNE.S	.noLupa
	MOVEM.L	D0-D7/A0-A6,-(SP)
	JSR	LupaAuto		; a game named at start: Insert, Power ON (once)
	MOVEM.L	(SP)+,D0-D7/A0-A6
	TST.B	LupaQuit
	BNE	ControlRET		; ONEGAME: the menu closes, the program quits
.noLupa:
	ENDC
	IFEQ	StOff
	IFNE	StMenu
	CMP.L	#MainMenuPunts,A1
	BNE.S	.noStMenu
	MOVEM.L	D0-D7/A0-A6,-(SP)
	JSR	StMenuRun		; test builds: the States items in turn
	MOVEM.L	(SP)+,D0-D7/A0-A6
.noStMenu:
	ENDC
	ENDC
	IFNE	MenuAuto
	CMP.L	#MainMenuPunts,A1
	BNE.S	.noAuto
	MOVEM.L	D0-D7/A0-A6,-(SP)
	JSR	MenuAutoRun		; test builds: the Insert/Power ON trips, then the menu as usual
	MOVEM.L	(SP)+,D0-D7/A0-A6
.noAuto:
	ENDC
	IFNE	MenuShow
	CMP.L	#MainMenuPunts,A1
	BNE.S	.noShow
	TST.B	.shown
	BNE.S	.noShow
	ST	.shown
	MOVEM.L	D0-D7/A0-A6,-(SP)
	IFEQ	MenuShow-1
	BSR	About
	ENDC
	IFEQ	MenuShow-2
	BSR	HelpPage
	ENDC
	IFEQ	MenuShow-3
	LEA	tErNoCartucho(PC),A0
	BSR	ImpError
	ENDC
	IFEQ	MenuShow-4
	BSR	Insert
	ENDC
	IFEQ	MenuShow-5
	BSR	NoAGA2
	ENDC
	IFEQ	MenuShow-6
	IFEQ	ScanOff
	JSR	RtgScanSet2		; as Options > RTG scanlines > Hard 50%
	ENDC
	BSR	SavePrefs		; as Project > Save Prefs
	BSR	About
	ENDC
	IFEQ	MenuShow-8
	IFEQ	NO_QUITASK
	BSR	QuitAsk			; as Exit (the answer is not used)
	ENDC
	ENDC
	IFEQ	MenuShow-7
	MOVEQ	#1,D0			; as the Display gadget's Pick mode... (the colour program on RTG)
	BSR	DispMode
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	BRA.S	.noShow
.shown:	DC.B	0
	EVEN
.noShow:
	ENDC
	CLR.W	ControlKeys
	MOVE.L	-8(A1),-(SP)
	MOVE.L	A1,-(SP)
	MOVE.L	-12(A1),A0
	MOVE.L	(A0),-(SP)
ControlLoop:
	IFEQ	StOff
	JSR	StMenuSync		; the main window: the Load items are the slots with a state
	ENDC
	MOVE.L	(SP),A0
	MOVE.L	$56(A0),A0
	MOVE.L	$4,A6
	JSR	-$180(A6)	; Wait Port. (iport)(A0)

	MOVE.L	(SP),A0
	MOVE.L	$56(A0),A0
	MOVE.L	_GadToolsBase,A6
	JSR	-$48(A6)	; (D0)IntuiMessage = GT_GetIMsg(iport)(A0)
	TST.L	D0
	BEQ.S	ControlLoop

	MOVE.L	D0,A1
	MOVE.L	A1,-(SP)	; STRUCTURE IntuiMessage
	MOVE.L	$1C(A1),-(SP)	; APTR im_IAddress (the pointer to the Gadget or the Screen)
	MOVE.L	$14(A1),-(SP)	; LONG im_Class (the Class bits correspond directly with the IDCMP Flags)
	MOVE.W	$18(A1),-(SP)	; WORD im_Code (the Code field is for special values like MENU number)

	MOVE.L	_GadToolsBase,A6
	JSR	-$4E(A6)	; GT_ReplyIMsg(imsg)(A1)

	MOVE.W	(SP)+,D2
	MOVEM.L	(SP)+,D0-D1/A1

	CMP.W	#$200,D0	; IDCMP_CLOSEWINDOW
	BEQ	ControlCloseWindow

	CMP.W	#$100,D0	; IDCMP_MENUPICK
	BEQ	ControlMenuPick

;	CMP.W	#$010,D0	; IDCMP_MOUSEMOVE
;	BEQ	ControlMouseMove

	CMP.W	#$020,D0	; IDCMP_GADGETDOWN
	BEQ	ControlGadgetDown

	CMP.W	#$040,D0	; IDCMP_GADGETUP
	BEQ	ControlGadgetUp

	CMP.W	#$400,D0	; IDCMP_RAWKEY
	BEQ.S	ControlRawKey

	BRA.S	ControlLoop

; -----------------------------------=> Vuelta al Control.
ControlRET:
	RTS
; -----------------------------------=> Salir del Control.
ControlSalir:
	ADD.W	#16,SP
	RTS
; -----------------------------------=> Usado por Subrutina Control-Gadgets
ControlCloseWindow:
	ADD.W	#12,SP
	RTS
; -----------------------------------

ControlRawKey:
	MOVEQ	#0,D1
	MOVE.W	ControlKeys,D1
	MOVE.B	$19(A1),D1	; Tecla.
	MOVE.L	4(SP),A1
	MOVE.L	-16(A1),D0
	BEQ	ControlLoop	

	CMP.B	#$60,D1		; Shift Izquierdo Pulsado.
	BEQ.S	ShiftPul
	CMP.B	#$61,D1		; Shift Derecho Pulsado.
	BEQ.S	ShiftPul
	CMP.B	#$E0,D1		; Shift Izquierdo Soltado.
	BEQ.S	ShiftSol
	CMP.B	#$E1,D1		; Shift Derecho Soltado.
	BEQ.S	ShiftSol

	MOVE.L	D0,A1
EsTeclaBuc:
	CMP.L	#$100,(A1)
	BEQ.S	EsFullTecla
	TST.L	(A1)
	BMI	ControlLoop
	CMP.L	(A1)+,D1
	ADDQ	#4,A1
	BNE.S	EsTeclaBuc

	MOVE.L	-4(A1),A1
	JSR	(A1)
	BRA	ControlLoop

EsFullTecla:
	MOVE.L	4(A1),A1
	JSR	(A1)
	BRA	ControlLoop

ShiftPul:
	BSET	#0,ControlKeys
	BRA	ControlLoop

ShiftSol:
	BCLR	#0,ControlKeys
	BRA	ControlLoop

; -----------------------------------

ControlGadgetDown:
	MOVE.L	4(SP),A1	; ***Punts
	MOVE.L	8(SP),A0	; ***Wnd

	SUBQ.L	#4,A1
	MOVE.L	(A1),D0
	BMI	ControlCloseWindow

	MOVE.L	#$FFFF,D3
.loop1:
	ADDQ.W	#1,D3
	CMP.L	(A0)+,D1
	DBEQ	D0,.loop1
	TST.W	D0
	BMI	ControlLoop

	CMP.W	#GD_JoyPort,D3
	BEQ.S	ControlGadgetUp

	BRA	ControlLoop

ControlGadgetUp:
	MOVE.L	4(SP),A1	; ***Punts
	MOVE.L	8(SP),A0	; ***Wnd

	SUBQ.L	#4,A1
	MOVE.L	(A1),D0
	BMI	ControlCloseWindow

	MOVE.L	#$FFFF,D3
.loop1:
	ADDQ.W	#1,D3
	CMP.L	(A0)+,D1
	DBEQ	D0,.loop1
	TST.W	D0
	BMI	ControlLoop


	IFEQ	ChoosOff
	BSR	ChooserCode	; a chooser: D2 = its setting
	ENDC
	MOVE.L	4(SP),A0	; ***Punts
	MOVE.W	D2,D0
	MOVE.W	D3,D1
	BSR	SetGadgetValue


	MOVE.L	(A1),D0
.loop2:
	ADDQ.L	#4,A1
	TST.L	4(A1)
	BEQ	ControlLoop
	CMP.L	(A1)+,D3
	DBEQ	D0,.loop2
	TST.W	D0
	BMI	ControlLoop

	MOVE.L	(A1),A1
	JSR	(A1)
	BRA	ControlLoop

; -----------------------------------

ControlMenuPick:
	MOVE.L	$14(A1),D0
	MOVE.W	$18(A1),D1
	MOVE.L	$1C(A1),A0

	BFEXTU	D1{27:5},D2
	BFEXTU	D1{21:6},D3
	BFEXTU	D1{16:5},D4

	CMP.W	#$1F,D2
	BEQ	ControlLoop
	MOVE.L	(PunterosMenu.W,PC,D2.W*4),A0
	CMP.W	#$2F,D3
	BEQ	ControlLoop
	CMP.W	#$1F,D4
	BEQ.S	EJECMENU
	MOVE.L	(A0,D3.W*4),A0
	MOVE.W	D4,D3
EJECMENU:
	JSR	([A0,D3.W*4])
	BRA	ControlLoop

; -----------------------------------

; A0:WindowPunts
; D0:Value
; D1:GadgetKey
SetGadgetValue:
	MOVE.L	iValues(A0),A0
	TST.L	A0
	BEQ.S	.ret
.loop:
	TST.W	(A0)
	BMI.S	.ret

	ADDQ	#4,A0

	CMP.W	-4(A0),D1
	BNE.S	.loop

	MOVE.W	D0,-(A0)
.ret:
	RTS

; A0:WindowPunts
; D0:DefaultValue
; D1:GadgetKey
; D0=Value
GetGadgetValue:
	MOVE.L	A0,-(SP)
	MOVE.L	iValues(A0),A0
	TST.L	A0
	BEQ.S	.ret
.loop:
	TST.W	(A0)
	BMI.S	.ret

	ADDQ	#4,A0

	CMP.W	-4(A0),D1
	BNE.S	.loop

	MOVEQ	#0,D0
	MOVE.W	-(A0),D0
.ret:
	MOVE.L	(SP)+,A0
	RTS





; <=-------------------------------------------------------=>
; <=-------------------------------------------------------=>
; <=-------------------------------------------------------=>


	CNOP	0,4
	IFEQ	NO_MENU2
PunterosMenu:
	DC.L	MenuProject
	DC.L	MenuCartridges
	IFEQ	StOff
	DC.L	StMenuTab		; States: Save state 1-4, Load state 1-4 (States.asm)
	ENDC
	IFEQ	MixOff
	DC.L	MenuSound
	ENDC
	IFEQ	NO_TONE
	DC.L	MenuTone
	ENDC
	IFEQ	PalMenuOff
	DC.L	MenuPal
	ENDC
	DC.L	0,0
MenuProject:
	DC.L	About			; About
	DC.L	HelpPage		; Help Page
	DC.L	ControlRET		; -----
	DC.L	SavePrefs		; Save Prefs
	DC.L	ControlRET		; -----
	DC.L	ControlSalir		; Quit
MenuCartridges:
	DC.L	Insert			; Insert Cartridge
	DC.L	Eject			; Eject  Cartridge
	IFEQ	MixOff
MenuSound:
	IFEQ	HuMixOff
	DC.L	SndPick0		; Original stereo
	DC.L	SndPick1		; Full channel mix
	ENDC
	IFEQ	TwinTickOff
	DC.L	TwinPick		; Centred in both speakers
	ENDC
	IFEQ	NO_CDMOFF
	IFEQ	HuMixOff&TwinTickOff
	DC.L	ControlRET		; -----
	ENDC
	DC.L	CdMusPick		; CD music
	ENDC
	IFNE	AhiOpt
	DC.L	ControlRET		; -----
	DC.L	OutPick0		; Output: Paula
	DC.L	OutPick1		; Output: AHI
	DC.L	AhiModePick		; AHI mode...
	ENDC
	IFEQ	NO_TONE
MenuTone:
	DC.L	TonePick0		; Bright
	DC.L	TonePick1		; Soft
	DC.L	TonePick2		; Warm
	ENDC
	IFEQ	HuMixOff
; SndPick0/1: the Sound menu (Intuition moves the tick). The next Power ON / Continue, kept by Save Prefs.
SndPick0:
	CLR.B	DirPrefs+$1C
	SF	SndMixWant
	RTS
SndPick1:
	MOVE.B	#1,DirPrefs+$1C
	ST	SndMixWant
	RTS
	ENDC
	IFEQ	TwinTickOff
; TwinPick: the 'Centred in both speakers' tick (Intuition turns it): prefs $1F 0 = on, 1 = off, from the next Power ON / Continue.
TwinPick:
	EOR.B	#1,DirPrefs+$1F
	SEQ	PSGTwinOn
	RTS
	ENDC
	IFEQ	NO_CDMOFF
; CdMusPick: the CD music tick (Intuition turns it): prefs $1E 0 = on, 1 = off, from the next Insert.
CdMusPick:
	EOR.B	#1,DirPrefs+$1E
	RTS
	ENDC
	IFEQ	NO_TONE
; TonePick0-2: Sound tone (prefs $1D: 1 Bright, 0 Soft, 2 Warm), from the next Power ON / Continue.
TonePick0:
	MOVE.B	#1,DirPrefs+$1D
	RTS
TonePick1:
	CLR.B	DirPrefs+$1D
	RTS
TonePick2:
	MOVE.B	#2,DirPrefs+$1D
	RTS
	ENDC
	ENDC
	IFEQ	PalMenuOff
MenuPal:
	DC.L	PalPick0		; (RTG) Console
	DC.L	PalPick1		; (RTG) Straight RGB
	IFNE	PalBoth
	DC.L	ControlRET		; -----
	DC.L	PalPick2		; AGA Console
	DC.L	PalPick3		; AGA Straight RGB
; PalPick0-3: prefs $10 bits 0-1 RTG colours (RtgMkCol), bits 2-3 AGA colours (AgcCons): 1 Console,
; 2 Straight RGB, from the next Power ON / Continue.
PalPick0:
	AND.B	#$0C,DirPrefs+$10
	OR.B	#1,DirPrefs+$10
	RTS
PalPick1:
	AND.B	#$0C,DirPrefs+$10
	OR.B	#2,DirPrefs+$10
	RTS
PalPick2:
	AND.B	#$03,DirPrefs+$10
	OR.B	#1<<2,DirPrefs+$10
	RTS
PalPick3:
	AND.B	#$03,DirPrefs+$10
	OR.B	#2<<2,DirPrefs+$10
	RTS
	ELSE
	IFNE	PalRun
; PalPick0/1: this run's colours, 1 Console, 2 Straight RGB, from the next Power ON / Continue: on RTG (RtgWant)
; prefs $10 bits 0-1 (RtgMkCol), on AGA bits 2-3 (AgcCons); the other display's choice stays.
PalPick0:
	MOVEQ	#1,D0
	BRA.S	PalPickR
PalPick1:
	MOVEQ	#2,D0
PalPickR:
	TST.B	RtgWant
	BNE.S	.r
	LSL.B	#2,D0
	AND.B	#$03,DirPrefs+$10
	OR.B	D0,DirPrefs+$10
	RTS
.r:	AND.B	#$0C,DirPrefs+$10
	OR.B	D0,DirPrefs+$10
	RTS
	ELSE
; PalPick0/1: RTG colours (prefs $10: 1 Console, 2 Straight RGB), from the next Power ON / Continue (RtgMkCol).
PalPick0:
	MOVE.B	#1,DirPrefs+$10
	RTS
PalPick1:
	MOVE.B	#2,DirPrefs+$10
	RTS
	ENDC
	ENDC
	ENDC
	ELSE
PunterosMenu:
	DC.L	MenuProject
	DC.L	MenuCartridges
	DC.L	MenuOptions
	DC.L	0,0

MenuProject:
	DC.L	About			; About
	DC.L	HelpPage		; Help Page
	DC.L	ControlRET		; -----
	DC.L	SubMenuScreen		; Menu Screen
	DC.L	ControlRET		; Cheat Mode
	DC.L	ControlRET		; -----
	DC.L	SubMenuVRAM		; Save VRAM
	DC.L	ControlRET		; -----
	DC.L	SavePrefs		; Save Prefs
	DC.L	ControlRET		; -----
	DC.L	ControlSalir		; Quit
	DC.L	ControlRET		; -----
SubMenuVRAM:
	DC.L	ControlRET		; Screen
	DC.L	ControlRET		; Strites
	DC.L	ControlRET		; -----
SubMenuScreen:
	DC.L	SETPAL			; Set PAL
	DC.L	SETNTSC			; Set NTSC
	DC.L	ControlRET
MenuCartridges:
	DC.L	Insert			; Insert Cartridge
	DC.L	Eject			; Eject  Cartridge
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Load Freezed
	DC.L	ControlRET		; Save Freezed
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Load RAM-Battery
	DC.L	ControlRET		; Save RAM-Battery
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Clear RAM-Battery
	DC.L	ControlRET		; -----
MenuOptions:
	DC.L	ControlRET		; JoyStick 2 ON
	DC.L	ControlRET		; Swap JoyPorts
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Black Border
	DC.L	ControlRET		; No illogical moves
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Auto-Load Battery
	DC.L	ControlRET		; Auto-Save Battery
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Ask for Reset
	DC.L	ControlRET		; Overwrite
	DC.L	ControlRET		; -----
	IFEQ	ScanOff
	DC.L	SubMenuScan		; RTG scanlines (sub-items: each needs its entry)
SubMenuScan:
	DC.L	RtgScanSet0		; Off
	DC.L	RtgScanSet1		; Hard 25%
	DC.L	RtgScanSet2		; Hard 50%
	DC.L	RtgScanSet3		; Hard 75%
	IFEQ	NO_BLENDLV
	DC.L	RtgScanSet5		; Blended light
	ENDC
	DC.L	RtgScanSet4		; Blended
	IFEQ	NO_BLENDLV
	DC.L	RtgScanSet6		; Blended strong
	ENDC
	DC.L	ControlRET
	ENDC


; <=-------------------------------------------------------=>
; <=-------------------------------------------------------=>
; <=-------------------------------------------------------=>

	ENDC

	CNOP	0,8
MCeros:	DS.L	16

; <=-------------------------------------------------------=>

; =------------------------------------------=> Datos de Ventanas:

	CNOP	0,4

iValues=-20
iKeys=-16
iWnd=-12
iGadgets=-8
iCNT=-4

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	MainMenuValues
	DC.L	0
	DC.L	MainMenuWnd
	DC.L	MainMenuGadgets
	DC.L	MainMenu_CNT-1
MainMenuPunts:
	DC.L	GD_Insert,Insert
	DC.L	GD_PowerON,PowerON
	DC.L	GD_Continue,Continue
	DC.L	GD_Exit,ControlSalir
	DC.L	GD_JoyType,ImpJoyType
	DC.L	GD_HelpPage,HelpPage
	IFEQ	NO_MENU2
	DC.L	GD_JoyPort,ImpJoyType
	IFEQ	NO_SGX
	DC.L	GD_Console,SgxSel
	ENDC
	IFEQ	DispOff
	DC.L	GD_INTER,DispSel
	IFEQ	ScanOff
	DC.L	GD_Refresh,ScanSel
	ENDC
	ENDC
	ENDC
	DC.L	0,0
MainMenuValues:
	DC.W	GD_JoyType,0
	DC.W	GD_JoyPort,0
	DC.W	GD_ScrMode,0
	IFEQ	NO_MENU2
	DC.W	GD_INTER,0
	DC.W	GD_Refresh,0
	IFEQ	NO_SGX
	DC.W	GD_Console,0
	ENDC
	ENDC
	DC.W	-1,-1


; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	QuitKeys
	DC.L	QuitWnd
	DC.L	QuitGadgets
	DC.L	Quit_CNT-1
QuitPunts:
	IFEQ	NO_QUITASK
	DC.L	GD_QuitYes,QuitSi
	DC.L	GD_QuitNo,ControlSalir
	ENDC
;	DC.L	GD_QuitYes,ControlSalir
;	DC.L	GD_QuitNo,NoQuit
	DC.L	0,0
QuitKeys:
	DC.L	$40,ControlSalir
	DC.L	-1,-1

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	ImpErrorKeys
	DC.L	ImpErrorWnd
	DC.L	ImpErrorGadgets
	DC.L	ImpError_CNT-1
ImpErrorPunts:
	DC.L	GD_Econtinue,ControlSalir
	DC.L	0,0
ImpErrorKeys:
	DC.L	$40,ControlSalir
	DC.L	-1,-1

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	HelpPageKeys
	DC.L	HelpPageWnd
	DC.L	HelpPageGadgets
	DC.L	HelpPage_CNT-1
HelpPagePunts:
	DC.L	GD_HPcontinue,ControlSalir
	DC.L	0,0
HelpPageKeys:
	DC.L	$40,ControlSalir
	DC.L	-1,-1

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	CheatKeys
	DC.L	CheatWnd
	DC.L	CheatGadgets
	DC.L	Cheat_CNT-1
CheatPunts:
	DC.L	GD_PokeAddress,ControlRET
	DC.L	GD_PokeValue,ControlRET
;	DC.L	GD_Poke,DoPoke
;	DC.L	GD_CheatSeaVal,CheatSearch
;	DC.L	GD_CheatComVal,CheatCompare
;	DC.L	GD_CheatMore,CheatMore
	DC.L	GD_PokeExit,ControlSalir
	DC.L	0,0
CheatKeys:
	DC.L	-1,-1

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	AboutKeys
	DC.L	AboutWnd
	DC.L	AboutGadgets
	DC.L	About_CNT-1
AboutPunts:
	DC.L	GD_AboutCont,ControlSalir
	DC.L	GD_AboutExit,ControlSalir
	DC.L	0,0
AboutKeys:
	DC.L	$40,ControlSalir
	DC.L	-1,-1

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

	DC.L	0
	DC.L	0
	DC.L	MC68020Wnd
	DC.L	MC68020Gadgets
	DC.L	MC68020_CNT-1
MC68020PUNTS:
	DC.L	GD_magacontinue,ControlSalir
	DC.L	GD_magaExitWB,MC68020SALIR
	DC.L	0,0

; -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

; =------------------------------------------<=

	CNOP	0,8
DatsEnginePic:
	DC.W	28,09
	DC.W	325,51
	DC.W	3
	DC.L	GGLogo
	DC.B	7,0
	DC.L	0

	CNOP	0,8
DatsJoyTypePic:
	DC.W	0,0
	DC.W	47,16
	DC.W	3
DirJoyTypePic:	DC.L	GBTeclado
	DC.B	7,0
	DC.L	0

; -----------------------------------

; =------------------------------------------=> Include de GadToolsBox
	CNOP	0,8
	INCLUDE	"GadToolsBox.asm"
; =------------------------------------------<=


; =------------------------------------------=> Sección gráfica de prueba.
	IFND	NF_Menu
	SECTION	Gfx,data_c

	CNOP	0,8
GGLogo: INCBIN	"res/AmiPC-Engine_Logo.raw"
	CNOP	0,8
GBTeclado:INCBIN "res/Teclado.raw"
	CNOP	0,8
GBJoyStick:INCBIN "res/JoyStick.raw"
	CNOP	0,8
GBJoypad:INCBIN	"res/Joypad.raw"
	CNOP	0,8
GBCD32:	INCBIN	"res/CD32.raw"

	CNOP	0,8
BUSYGFX:
	dc.w	$0000,$0000
	dc.w	$0400,$07C0
	dc.w	$0000,$07C0
	dc.w	$0100,$0380
	dc.w	$0000,$07E0
	dc.w	$07C0,$1FF8
	dc.w	$1FF0,$3FEC
	dc.w	$3FF8,$7FDE
	dc.w	$3FF8,$7FBE
	dc.w	$7FFC,$FF7F
	dc.w	$7EFC,$FFFF
	dc.w	$7FFC,$FFFF
	dc.w	$3FF8,$7FFE
	dc.w	$3FF8,$7FFE
	dc.w	$1FF0,$3FFC
	dc.w	$07C0,$1FF8
	dc.w	$0000,$07E0
	dc.w	$0000,$0000
	dc.w	$0000,$0000
	dc.w	$0000,$0000

	ENDC
; =------------------------------------------<=
