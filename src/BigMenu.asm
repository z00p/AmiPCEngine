; BigMenu.asm: the big RTG menu (NO_BIGMENU=0), as AmiGameBoy 2.5's and AmiMasterGear's: the
; GadToolsBox menu opened in the output-sized Picasso96 mode, 1920x1080 (then 1280x720), with the
; shared kit rtgmenu.s (MIT, rtgmenu.LICENSE): the 640x212 layout in a 4:3 area (1440x1080 /
; 960x720) at the top, straight under the title bar, positions and sizes scaled by X 9/4, Y 9/2 at
; 1080 (X 3/2, Y 3 at 720); frames, bevels and text drawn at the screen's own size in the Pixel
; font (rmfont_18x36 / rmfont_12x24, rtg-framework tools/menufont.py, z00p); the logo and the four
; Joy type pictures redrawn at that resolution (src/data/hires_*.bin: the logo by
; tools/bigmenu_art.py, the Joy type pictures are AmiGameBoy's: the same four pictures in all
; three). The menu's tick and Amiga key are drawn to the font's size. The selectors (cycle gadgets
; and their chooser.gadget lists) are trimmed to the text's height (RmnTrimCycles).
; Intuition and GadTools still draw and run everything: before SetupScreen this file makes
; the menu's numbers and font bigger (the screen tags, the window table, the NewGadget tables, the
; IntuiText chains, the Insert requester's place, the font, the pictures). The menu's drawing calls
; already go through RTG.asm's Tall* helpers: with the big menu on, TallBevel draws through
; bm_bevel (the bevel at its scaled place and size) and TallImage through bm_drawimage; TallNG and
; TallIText have nothing to do (their tables are scaled here). Only the menu: the game keeps its
; own screens (RTG.asm, the AGA display).
;
; Used where the menu would go on RTG (RtgStart, RTG wanted): instead of the tall menu (TALLLINES).
; Settings in PROGDIR:AmiPCEngine.config (plain text, lines "Key = Value", any case):
;   Menu = Classic	the menu as before (the tall menu on a 424+ line mode, else 640x212)
; No 1920x1080 or 1280x720 P96 mode, or a screen of it that cannot open, or the menu's tables not as
; expected: the menu as before, untouched.
;
; Hooks: RtgStart calls bm_init (DOS is safe there: the Workbench start-up message was taken and
; the prefs read before it); TallBevel and TallImage branch to bm_bevel and bm_drawimage when
; bm_on; Quitar calls bm_exit after CloseDownScreen; GadToolsBox.asm calls bm_tgadd after each OpenWindow and
; bm_tgfree after each CloseWindow (the title bar gadgets, NO_TITLEGAD=0).
; BigMenuDbg (test): PROGDIR:bigmenu.log rewritten at each step (step, ModeID, width, height,
; depth, X and Y scales, font height): 0 entered, 1 config read, 2 libraries, 3 mode, 4 scales,
; 5 test screen, 7 font, 8 tables scaled, $0C title bar gadgets made, $10 first picture drawn,
; $20 Quit; then the last title bar gadget made: left / top, width / height, flags / activation,
; type / the window's width.
; BigMenu720 (test): the 720 fallback straight away.

	IFND	BigMenuDbg
BigMenuDbg=0
	ENDC
	IFND	BigMenu720
BigMenu720=0
	ENDC

BMSTEP	MACRO
	IFNE	BigMenuDbg
	move.l	#\1,bm_dbg
	jsr	bm_dbgw
	ENDC
	ENDM

BM_LH		=212			; the layout's height for RmnSetup
BM_DBGN		=12			; BigMenuDbg: longs in the log line
BM_WINS		=(ImpErrorHeight+2-MainMenuLeft)/8	; window Left/Top/Width/Height, contiguous
	IFNE	(ImpErrorHeight+2-MainMenuLeft)-BM_WINS*8
	FAIL	"window table not contiguous"
	ENDC

	SECTION	BigMenuCode,CODE
bm_init:
	movem.l	d0-d7/a0-a6,-(sp)
	sf	bm_on
	BMSTEP	0
	bsr	bm_config		; "Menu = Classic"?
	BMSTEP	1
	tst.b	bm_classic
	bne	.x
	bsr	bm_tagsok		; the screen and window tags as expected?
	beq	.x
	move.l	4.w,a6
	lea	bm_gfxn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,RmnGfx
	beq	.close
	lea	bm_intn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)
	move.l	d0,RmnInt
	beq	.close
	lea	bm_p96n(pc),a1
	moveq	#2,d0
	jsr	-552(a6)
	move.l	d0,RmnP96
	beq	.close
	BMSTEP	2
	IFNE	BigMenu720
	move.l	#720,d0			; test: the 720 fallback straight away
	ELSE
	move.l	#1080,d0
	ENDC
.trysz:	move.l	d0,bm_want		; 1080, then 720 when 1080 has no mode or no screen
	jsr	RmnFind			; d0 ModeID, d1/d2 size, d3 depth
	movem.l	d0-d3,bm_mode
	tst.l	d0
	beq	.nosize
	BMSTEP	3
	move.w	#640,d4
	move.w	#BM_LH,d5
	moveq	#2,d6			; the 4:3 area
	jsr	RmnSetup
	tst.l	d0
	beq	.nosize
	BMSTEP	4
	movem.l	bm_mode,d0-d3
	jsr	RmnTryOpen		; enough board memory?
	tst.l	d0
	bne	.nosize
	BMSTEP	5
	bsr	bm_font			; every topaz 8 of the menu is the Pixel font
	tst.l	d0
	beq	.close
	BMSTEP	7
; from here on the menu is big
	st	bm_on
	bsr	bm_marks		; the menu's tick and Amiga key at the font's size
	IFEQ	TgOff
	bsr	bm_tginit		; the windows' close / depth gadgets: ours (bm_tgadd)
	ENDC
	move.w	RmnFontH,d0
	move.w	d0,bm_fy		; the font's height
	addq.w	#3,d0
	move.w	d0,RmnBar1		; window tops: under the big screen title bar
	move.w	#11,RmnBar0
	move.w	DriPens+6,RmnShine	; SHINEPEN, SHADOWPEN
	move.w	DriPens+8,RmnShadow
	movem.l	bm_mode,d0-d3		; the screen
	move.l	d1,ScreenTags+20	; SA_Width
	move.l	d2,ScreenTags+28	; SA_Height
	move.l	d3,ScreenTags+36	; SA_Depth
	move.l	d0,ScreenTags+68	; SA_DisplayID
	lea	MainMenuLeft,a0		; the windows
	moveq	#BM_WINS,d0
	moveq	#8,d1
	moveq	#1,d2
	jsr	RmnRects
	lea	bm_ngads(pc),a2		; the gadgets
	moveq	#30,d1
	moveq	#0,d2
.ng:	move.l	(a2)+,d0
	beq.s	.ngx
	move.l	d0,a0
	move.l	(a2)+,d0
	jsr	RmnRects
	bra.s	.ng
.ngx:	lea	MainMenuNGads,a0	; the main window's selectors: no taller than the text needs
	lea	MainMenuGTypes,a1
	moveq	#MainMenu_CNT,d0
	moveq	#30,d1
	jsr	RmnTrimCycles
	lea	bm_itexts(pc),a0	; the texts
	jsr	RmnITexts
	lea	InsTags,a0		; the Insert requester (its tags)
	bsr	bm_asl
	lea	bm_imgs(pc),a2		; the pictures
.im:	move.l	(a2)+,d0
	beq.s	.imx
	move.l	d0,a0
	movem.w	(a2)+,d0-d2
	bsr	bm_hires		; a redrawn copy for this size?
	bne.s	.im
	jsr	RmnImage		; else the original in blocks
	bra.s	.im
.imx:	BMSTEP	8
	bra.s	.x
.nosize:
	cmp.l	#1080,bm_want
	bne.s	.close
	move.l	#720,d0
	bra	.trysz
.close:	bsr	bm_libs			; classic: nothing changed
.x:
	IFNE	BigMenuDbg
	bsr	bm_dbgw
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- the screen tags where bm_init writes them, the main window's last tag and the
; LayoutMenus tags as built -> NE: as expected
bm_tagsok:
	cmp.l	#$80000023,ScreenTags+16	; SA_Width
	bne.s	.no
	cmp.l	#$80000024,ScreenTags+24	; SA_Height
	bne.s	.no
	cmp.l	#$80000025,ScreenTags+32	; SA_Depth
	bne.s	.no
	cmp.l	#$80000032,ScreenTags+64	; SA_DisplayID
	bne.s	.no
	moveq	#1,d0
	rts
.no:	moveq	#0,d0
	rts

; ---- the menu's font (GadToolsBox's topaz8 TextAttr pointed at it) -> D0 = 1 done, 0 none (classic)
bm_font:
	movem.l	d1/a0-a2,-(sp)
	moveq	#8,d0			; the Pixel font made for this cell
	jsr	RmnScY
	lea	bm_pix24,a2
	cmp.w	#36,d0
	bcs.s	.p
	lea	bm_pix36,a2
.p:	lea	topaz8,a0
	lea	bm_pixn(pc),a1
	jsr	RmnFontBlob
	movem.l	(sp)+,d1/a0-a2
	rts

; ---- the menu's checkmark and Amiga-key images for the font's cell (RmnMarks), given to the
; main window (WA_Checkmark, WA_AmigaKey) and to LayoutMenus (GTMN_Checkmark, GTMN_AmigaKey) by a
; TAG_MORE in the two tag lists: the Sound and Tone menus' ticks. Ink BARDETAILPEN, paper
; BARBLOCKPEN (the menu's DriPens). Anything unexpected: the system's.
bm_marks:
	movem.l	d0-d2/a0-a1,-(sp)
	cmp.l	#$80080031,MTags1	; GTMN_TextAttr, the LayoutMenus tags as built
	bne	.x
	cmp.l	#$80000093,MainMenuSC+8	; WA_NewLookMenus, the main window's last tag
	bne	.x
	tst.l	MainMenuSC+16
	bne	.x
	moveq	#8,d0
	jsr	RmnScY
	lea	bm_mk24,a0
	cmp.w	#36,d0
	bcs.s	.s
	lea	bm_mk36,a0
.s:	move.w	DriPens+18,d0		; BARDETAILPEN
	move.w	DriPens+20,d1		; BARBLOCKPEN
	lea	bm_mkbuf,a1
	move.w	#BMK_BUFSZ,d2
	jsr	RmnMarks
	tst.l	d0
	beq	.x
	move.l	MTags1+4,bm_mtags+4
	move.l	#2,MTags1		; TAG_MORE
	move.l	#bm_mtags,MTags1+4
	move.l	MainMenuSC+12,bm_wtags+4
	move.l	#2,MainMenuSC+8
	move.l	#bm_wtags,MainMenuSC+12
.x:	movem.l	(sp)+,d0-d2/a0-a1
	rts

; ---- an ASL tag list of the menu's (A0): the left, top, width and height it gives, scaled as a
; window's (into the 4:3 area, the top under the big title bar)
bm_asl:	movem.l	d0-d1/a0,-(sp)
.t:	move.l	(a0)+,d1
	beq.s	.x
	move.l	(a0)+,d0
	cmp.l	#$80080003,d1		; ASLFR_InitialLeftEdge
	bne.s	.t1
	jsr	RmnScX
	add.w	RmnOX,d0
	bra.s	.put
.t1:	cmp.l	#$80080004,d1		; ASLFR_InitialTopEdge: under the bar as the windows
	bne.s	.t2
	sub.w	RmnBar0,d0
	bpl.s	.t1a
	moveq	#0,d0
.t1a:	jsr	RmnScY
	add.w	RmnBar1,d0
	add.w	RmnOY,d0
	bra.s	.put
.t2:	cmp.l	#$80080005,d1		; ASLFR_InitialWidth
	bne.s	.t3
	jsr	RmnScX
	bra.s	.put
.t3:	cmp.l	#$80080006,d1		; ASLFR_InitialHeight
	bne.s	.t
	jsr	RmnScY
.put:	move.l	d0,-4(a0)
	bra.s	.t
.x:	movem.l	(sp)+,d0-d1/a0
	rts

; ---- A0 = one of the menu's pictures (planar data) -> NE: its redrawn copy for this size is
; RmnDrawImage's (RmnImageUse); EQ: none (RmnImage then). Keeps every register.
bm_hires:
	movem.l	d0-d1/a0-a2,-(sp)
	moveq	#4,d1			; 1080: 2 x 4 blocks
	cmp.l	#$00020004,RmnBX	; RmnBX, RmnBY
	beq.s	.sz
	moveq	#8,d1			; 720: 1 x 2
	cmp.l	#$00010002,RmnBX
	bne.s	.no
.sz:	lea	bm_hrtab,a2
.f:	move.l	(a2),d0
	beq.s	.no
	cmp.l	a0,d0
	beq.s	.use
	lea	12(a2),a2
	bra.s	.f
.use:	move.l	(a2,d1.w),a1
	jsr	RmnImageUse
	tst.l	d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d0-d1/a0-a2
	rts

; close the libraries (classic menu, or at the end)
bm_libs:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	lea	RmnGfx,a0
	moveq	#4-1,d1			; RmnGfx, RmnInt, RmnP96, RmnDisk
.l:	move.l	(a0),d0
	beq.s	.n
	clr.l	(a0)
	move.l	a0,-(sp)
	move.l	d0,a1
	jsr	-414(a6)		; CloseLibrary
	move.l	(sp)+,a0
.n:	addq.l	#4,a0
	dbf	d1,.l
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; ---- TallBevel with the big menu on: a GadToolsBox bevel (A0 = RastPort, A1 = DrawBevelBoxA's
; tags, A6 = GadToolsBase, D0/D1 = layout x, y + the window border D4/D5, D2/D3 = layout w, h)
; drawn by GadTools at its scaled place and size (thin lines, the screen's own).
bm_bevel:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d3,d7			; d7 = h
	move.w	d4,RmnBl		; the window's border
	move.w	d5,RmnBt
	sub.w	d4,d0			; d0 = x
	sub.w	d5,d1
	move.w	d1,d5			; d5 = y
	move.w	d2,d1
	jsr	RmnSpX
	move.w	d1,d2			; d2 = w'
	jsr	RmnScX
	add.w	RmnBl,d0
	move.w	d0,d4			; d4 = x'
	move.w	d5,d0
	move.w	d7,d1
	jsr	RmnSpY
	move.w	d1,d3			; d3 = h'
	jsr	RmnScY
	add.w	RmnBt,d0
	move.w	d0,d1			; d1 = y'
	move.w	d4,d0
	ext.l	d0
	ext.l	d1
	ext.l	d2
	ext.l	d3
	jsr	-120(a6)		; DrawBevelBoxA
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- TallImage with the big menu on: the menu's DrawImage calls (A6 = Intuition): A0 = RastPort,
; A1 = Image, D0 = x in the window, D1 = y in the window + the screen font's height (the menu's
; convention). The picture's redrawn (or scaled) copy at the scaled place inside the window's
; border; the 4:3 side borders drawn again (cheap); the menu strip's labels in one column
; (RmnMenuAlign).
bm_drawimage:
	movem.l	d0-d3/a0-a2,-(sp)
	move.l	MainMenuWnd,d0
	beq.s	.na
	move.l	d0,a0
	move.l	MainMenuMenus,d0
	beq.s	.na
	move.l	d0,a1
	jsr	RmnMenuAlign
.na:	movem.l	(sp),d0-d3/a0-a2	; the arguments again
	IFNE	BigMenuDbg
	cmp.l	#$10,bm_dbg
	bcc.s	.logd
	BMSTEP	$10
.logd:
	ENDC
	move.l	Scr,a0
	jsr	RmnBorders
	moveq	#0,d2
	move.b	36(a0),d2		; sc_WBorLeft = the window's BorderLeft
	moveq	#0,d3
	move.b	35(a0),d3		; sc_WBorTop
	add.w	bm_fy,d3
	addq.w	#1,d3			; the window's BorderTop (title bar)
	sub.w	d2,d0			; x inside the border
	sub.w	d3,d1			; y inside it: y + font = y + 8 at 1x, so y - 1 - WBorTop
	move.l	16(sp),a0		; the RastPort
	jsr	RmnDrawImage
	movem.l	(sp)+,d0-d3/a0-a2
	rts

; ---- after CloseDownScreen (hook in Quitar): the pictures, the font, the libraries
bm_exit:
	tst.b	bm_on
	beq.s	.x
	BMSTEP	$20
	IFEQ	TgOff
	bsr	bm_tgend		; the title bar gadgets' class
	ENDC
	jsr	RmnFreeAll
	bsr	bm_libs
	sf	bm_on
.x:	rts

	IFEQ	TgOff
; ---- The title bars' close and depth gadgets (NO_TITLEGAD=0). Intuition's own (sysiclass) are as
; tall as the big font's title bar but keep their normal width: thin slivers. With the big menu on,
; the windows open without them (bm_tginit takes WFLG_CLOSEGADGET / WFLG_DEPTHGADGET out of their
; tags) and get their own after OpenWindow (bm_tgadd): buttongclass gadgets of the system types
; (GA_SysGType GTYP_CLOSE / GTYP_WDEPTH, in front of the drag bar, so Intuition runs them as its
; own) with an image class drawn here at the title bar's size: a raised bevel, the close square,
; the depth pair; FILLPEN in the active window, BACKGROUNDPEN in the others; 1.25 x the bar's
; height wide. A window with a close gadget gets leading spaces in its title. Freed after
; CloseWindow (bm_tgfree), the class at the end (bm_tgend).
BM_TGN		=8			; the windows (bm_tgwin)
BM_TGOSZ		=20			; a window's entry: window, 2 images, 2 gadgets (close, depth)
BM_TGTSZ		=128			; a window's title buffer
BM_TGWHICH	=$80004E01		; the image's attribute: 0 close, 1 depth

; in bm_init, the menu big: the windows' close / depth flags out of their tags (kept in bm_tgf)
bm_tginit:
	movem.l	d0-d2/a0-a2,-(sp)
	move.b	#3,bm_tglx		; bevel lines 3 across, 2 down at 1080
	move.b	#2,bm_tgly
	cmp.l	#1080,bm_want
	beq.s	.l
	move.b	#2,bm_tglx		; 2 x 1 at 720
	move.b	#1,bm_tgly
.l:	lea	bm_tgwin(pc),a0
	lea	bm_tgf,a1
	moveq	#BM_TGN-1,d2
.w:	move.l	4(a0),a2		; the window's tags
	clr.b	(a1)
.t:	move.l	(a2)+,d0
	beq.s	.n
	move.l	(a2)+,d1
	cmp.l	#$8000006B,d0		; WA_Flags
	bne.s	.t
	and.b	#$0C,d1			; WFLG_CLOSEGADGET, WFLG_DEPTHGADGET
	IFEQ	NO_MAINDEPTH
	bclr	#2,d1			; no depth gadgets: the main window is alone on its screen, and
	ENDC				; the others sit inside it, so theirs could only hide them behind
					; it for good (a modal one then leaves the menu stuck)
	move.b	d1,(a1)
	and.l	#~$0C,-4(a2)
.n:	addq.l	#8,a0
	addq.l	#1,a1
	dbf	d2,.w
	movem.l	(sp)+,d0-d2/a0-a2
	rts

	IFEQ	CtrOff
; ---- the centred texts (bm_ctrt): each one's LeftEdge so that its real width in the menu's font
; (IntuiTextLength) sits centred on its box's middle (Juan's 640 layout, scaled). Scaled as they
; were, the About lines came out off centre by different amounts.
bm_ctr:
	movem.l	d0-d2/a0-a2/a6,-(sp)
	move.l	_IntuitionBase,a6
	lea	bm_ctrt(pc),a2
.l:	move.l	(a2)+,d0
	beq.s	.x
	move.l	d0,a0
	moveq	#0,d0
	move.w	(a2)+,d0		; 2 x the box's middle (box left x 2 + its width)
	jsr	RmnScX
	asr.l	#1,d0
	move.l	d0,d2
	move.l	a0,-(sp)
	jsr	-330(a6)		; IntuiTextLength (this text only)
	move.l	(sp)+,a0
	asr.l	#1,d0
	sub.l	d0,d2
	bpl.s	.s
	moveq	#0,d2
.s:	move.w	d2,4(a0)		; it_LeftEdge
	bra.s	.l
.x:	movem.l	(sp)+,d0-d2/a0-a2/a6
	rts
bm_ctrt:				; IntuiText, 2 x its box's middle (the Render routines' bevels)
	dc.l	AboutText0
	dc.w	2*9+306
	dc.l	AboutText1
	dc.w	2*9+306
	dc.l	AboutText2
	dc.w	2*9+306
	dc.l	AboutText3
	dc.w	2*9+306
	IFEQ	NO_REL10
	dc.l	AboutTextZ
	dc.w	2*9+306
	ENDC
	dc.l	AboutText4
	dc.w	2*9+306
	dc.l	AboutText5
	dc.w	2*9+306
	dc.l	AboutText6
	dc.w	2*9+306
	dc.l	AboutText7
	dc.w	2*9+306
	dc.l	AboutText8
	dc.w	2*9+306
	dc.l	AboutText9
	dc.w	2*9+306
	dc.l	AboutText10
	dc.w	2*9+306
	dc.l	MainMenuText3		; the main window's title panel
	dc.w	2*364+247
	dc.l	MainMenuText5
	dc.w	2*364+247
	dc.l	MainMenuText0
	dc.w	2*364+247
	dc.l	MainMenuText2
	dc.w	2*364+247
	dc.l	MC68020Text0
	dc.w	2*6+262
	dc.l	OverwriteText0
	dc.w	2*8+234
	dc.l	OverwriteText1
	dc.w	2*8+234
	dc.l	QuitText0
	dc.w	2*8+187
	dc.l	ImpErrorText0
	dc.w	2*7+262
	dc.l	0
	ENDC

; after OpenWindow (GadToolsBox.asm), D0 = the window: its close / depth gadgets
bm_tgadd:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	bm_on
	beq	.x
	IFEQ	CtrOff
	bsr	bm_ctr			; the centred texts (the error text changes)
	ENDC
	move.l	d0,a3			; the window
	lea	bm_tgwin(pc),a0
	moveq	#0,d7
.f:	move.l	(a0),a1			; its pointer's variable
	cmp.l	(a1),a3
	beq.s	.got
	addq.l	#8,a0
	addq.w	#1,d7
	cmp.w	#BM_TGN,d7
	bcs.s	.f
	bra	.x
.got:	lea	bm_tgf,a0
	move.b	(a0,d7.w),d6		; the gadgets it asked for
	beq	.x
	move.w	d7,d0
	bsr	bm_tgslot		; a4 = its entry (anything left in it freed)
	bsr	bm_tgclass
	beq	.x
	move.l	a3,(a4)
	moveq	#0,d5
	move.b	55(a3),d5		; wd_BorderTop: the bar's height
	move.l	d5,d4
	lsr.w	#2,d4
	add.w	d5,d4			; the width: 1.25 x
	move.l	RmnInt,a6
	btst	#3,d6			; room for the close gadget at the title's left (first:
					; SetWindowTitles draws the whole title bar again)
	beq.s	.gd
	move.l	32(a3),d0		; wd_Title
	beq.s	.gd
	move.l	d0,a0
	lea	bm_tgt,a5
	move.w	d7,d0
	mulu	#BM_TGTSZ,d0
	add.l	d0,a5
	move.l	a5,a1
	moveq	#0,d1
	move.w	bm_fy,d1
	lsr.w	#1,d1			; the Pixel font's width: half its height
	moveq	#0,d0
	move.w	d4,d0
	divu	d1,d0
	addq.w	#1,d0			; spaces
	move.w	#BM_TGTSZ-2,d2
	sub.w	d0,d2			; the title's room
	subq.w	#1,d0
.sp:	move.b	#" ",(a1)+
	dbf	d0,.sp
.cp:	move.b	(a0)+,(a1)+
	dbeq	d2,.cp
	clr.b	BM_TGTSZ-1(a5)
	move.l	a3,a0
	move.l	a5,a1
	sub.l	a2,a2
	subq.l	#1,a2			; the screen title as it is
	jsr	-276(a6)		; SetWindowTitles
.gd:	btst	#3,d6
	beq.s	.dp
	moveq	#0,d3
	bsr	.mk			; close
.dp:	btst	#2,d6
	beq.s	.st
	moveq	#1,d3
	bsr	.mk			; depth
.st:	BMSTEP	$0C
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; D3 = 0 close, 1 depth; A3 = the window, A4 = its entry, D4/D5 = width/height, A6 = Intuition
.mk:	lea	bm_tgit,a2
	move.l	d4,4(a2)		; IA_Width
	move.l	d5,12(a2)		; IA_Height
	move.l	d3,20(a2)		; which
	move.l	bm_tgcls,a0
	sub.l	a1,a1
	jsr	-636(a6)		; NewObjectA
	tst.l	d0
	beq	.mkx
	move.l	d3,d1
	lsl.w	#2,d1
	move.l	d0,4(a4,d1.w)		; the image
	lea	bm_tggt,a2
	move.l	#$80030001,(a2)		; GA_Left 0 (close)
	moveq	#0,d1
	tst.w	d3
	beq.s	.lf
	move.l	#$80030002,(a2)		; GA_RelRight -(w - 1) (depth)
	moveq	#1,d1
	sub.l	d4,d1
.lf:	move.l	d1,4(a2)
	move.l	d4,20(a2)		; GA_Width
	move.l	d5,28(a2)		; GA_Height
	move.l	d0,36(a2)		; GA_Image
	move.l	#$80,d1			; GTYP_CLOSE
	tst.w	d3
	beq.s	.ty
	moveq	#$40,d1			; GTYP_WDEPTH
.ty:	move.l	d1,60(a2)		; GA_SysGType
	sub.l	a0,a0
	lea	bm_tgbn(pc),a1
	jsr	-636(a6)		; NewObjectA (buttongclass)
	move.l	d3,d1
	lsl.w	#2,d1
	tst.l	d0
	bne.s	.ok
	move.l	4(a4,d1.w),a0		; no gadget: no image either
	clr.l	4(a4,d1.w)
	jsr	-642(a6)		; DisposeObject
	bra.s	.mkx
.ok:	move.l	d0,12(a4,d1.w)		; the gadget
	move.l	a3,a0
	move.l	d0,a1
	moveq	#0,d0			; in front of the drag bar
	moveq	#1,d1
	sub.l	a2,a2
	jsr	-438(a6)		; AddGList
	move.l	d3,d1
	lsl.w	#2,d1
	move.l	12(a4,d1.w),a0
	IFNE	BigMenuDbg
	movem.l	4(a0),d0-d2		; the last gadget: left, top, width, height, flags, activation
	movem.l	d0-d2,bm_dbg+4*8
	move.w	16(a0),d0		; its type, the window's width
	swap	d0
	move.w	8(a3),d0
	move.l	d0,bm_dbg+4*11
	ENDC
	move.l	a3,a1
	sub.l	a2,a2
	moveq	#1,d0
	jsr	-432(a6)		; RefreshGList
.mkx:	rts

; after CloseWindow (GadToolsBox.asm): the entries whose window is no longer open, freed
bm_tgfree:
	movem.l	d0-d1/a0-a1/a4,-(sp)
	tst.b	bm_on
	beq.s	.x
	lea	bm_tgwin(pc),a0
	lea	bm_tgo,a1
	moveq	#0,d1
.l:	move.l	(a1),d0			; the window its gadgets were made for
	beq.s	.n
	move.l	(a0),a4
	cmp.l	(a4),d0			; still open?
	beq.s	.n
	move.w	d1,d0
	bsr	bm_tgslot
.n:	addq.l	#8,a0
	lea	BM_TGOSZ(a1),a1
	addq.w	#1,d1
	cmp.w	#BM_TGN,d1
	bcs.s	.l
.x:	movem.l	(sp)+,d0-d1/a0-a1/a4
	rts

; D0 = a window's number -> A4 = its entry, its gadgets and images disposed (gadgets first)
bm_tgslot:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	lea	bm_tgo,a4
	mulu	#BM_TGOSZ,d0
	add.l	d0,a4
	move.l	RmnInt,a6
	lea	12(a4),a1
	bsr.s	.d
	lea	16(a4),a1
	bsr.s	.d
	lea	4(a4),a1
	bsr.s	.d
	lea	8(a4),a1
	bsr.s	.d
	clr.l	(a4)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
.d:	move.l	(a1),d0
	beq.s	.dx
	clr.l	(a1)
	move.l	d0,a0
	move.l	a1,-(sp)
	jsr	-642(a6)		; DisposeObject
	move.l	(sp)+,a1
.dx:	rts

; the image class (made once) -> D0 (NE)
bm_tgclass:
	movem.l	d1/a0-a2/a6,-(sp)
	move.l	bm_tgcls,d0
	bne.s	.x
	move.l	RmnInt,a6
	sub.l	a0,a0
	lea	bm_tgicn(pc),a1		; a subclass of imageclass
	sub.l	a2,a2
	moveq	#4,d0			; its data: which
	moveq	#0,d1
	jsr	-678(a6)		; MakeClass
	move.l	d0,bm_tgcls
	beq.s	.x
	move.l	d0,a0
	move.l	#bm_tgdisp,8(a0)	; cl_Dispatcher.h_Entry
.x:	movem.l	(sp)+,d1/a0-a2/a6
	tst.l	d0
	rts

; at the end (bm_exit): every entry freed, then the class
bm_tgend:
	movem.l	d0-d1/a0-a1/a4/a6,-(sp)
	moveq	#0,d1
.l:	move.w	d1,d0
	bsr	bm_tgslot
	addq.w	#1,d1
	cmp.w	#BM_TGN,d1
	bcs.s	.l
	move.l	bm_tgcls,d0
	beq.s	.x
	move.l	d0,a0
	move.l	RmnInt,a6
	jsr	-714(a6)		; FreeClass
	tst.l	d0
	beq.s	.x
	clr.l	bm_tgcls
.x:	movem.l	(sp)+,d0-d1/a0-a1/a4/a6
	rts

; the class's dispatcher (A0 = class, A1 = message, A2 = object): OM_NEW keeps "which",
; IM_DRAW / IM_DRAWFRAME draw; the rest goes to imageclass
bm_tgdisp:
	move.l	(a1),d0
	cmp.l	#$101,d0		; OM_NEW
	beq.s	.new
	cmp.l	#$202,d0		; IM_DRAW
	beq	.draw
	cmp.l	#$206,d0		; IM_DRAWFRAME
	beq	.draw
	move.l	24(a0),a0		; cl_Super
	move.l	8(a0),-(sp)		; its h_Entry
	rts
.new:	movem.l	a3-a5,-(sp)
	move.l	a0,a3
	move.l	a1,a4
	move.l	24(a0),a0
	move.l	8(a0),a5
	jsr	(a5)			; imageclass makes it: D0
	tst.l	d0
	beq.s	.nx
	move.l	d0,a0
	moveq	#0,d1
	move.w	32(a3),d1		; cl_InstOffset
	add.l	d1,a0
	clr.l	(a0)
	move.l	4(a4),d1		; ops_AttrList
	beq.s	.nx
	move.l	d1,a1
.tg:	move.l	(a1)+,d1
	beq.s	.nx
	cmp.l	#BM_TGWHICH,d1
	bne.s	.tn
	move.l	(a1),(a0)
.tn:	addq.l	#4,a1
	bra.s	.tg
.nx:	movem.l	(sp)+,a3-a5
	rts

; frame: -2 background, -4 shine, -6 shadow, -8 ink, -10 w, -12 h, -14 pressed, -16 which,
; -18 / -20 bevel lines across / down, -22 / -24 the depth pair's offset
.draw:	movem.l	d2-d7/a2-a6,-(sp)
	link	a5,#-24
	move.l	16(a1),d0		; impd_DrInfo
	beq	.dx
	move.l	d0,a3
	move.l	4(a3),a3		; dri_Pens
	moveq	#0,d1
	move.w	32(a0),d1		; cl_InstOffset
	move.l	(a2,d1.l),d0
	move.w	d0,-16(a5)		; which
	move.l	12(a1),d0		; impd_State
	moveq	#0,d1
	cmp.l	#1,d0			; IDS_SELECTED
	beq.s	.s1
	cmp.l	#6,d0			; IDS_INACTIVESELECTED
	bne.s	.s0
.s1:	moveq	#1,d1
.s0:	move.w	d1,-14(a5)
	move.w	5*2(a3),d2		; FILLPEN: the active window
	cmp.l	#5,d0
	bcs.s	.ac
	cmp.l	#7,d0
	bhi.s	.ac
	move.w	7*2(a3),d2		; BACKGROUNDPEN: an inactive one (IDS_INACTIVE*)
.ac:	move.w	d2,-2(a5)
	move.w	3*2(a3),d3		; SHINEPEN
	move.w	4*2(a3),d4		; SHADOWPEN
	move.w	d3,-4(a5)
	move.w	d4,-6(a5)
	tst.w	-14(a5)
	beq.s	.ik
	move.w	d3,d4
.ik:	move.w	d4,-8(a5)		; ink: shadow (pressed: shine)
	moveq	#0,d0
	move.b	bm_tglx,d0
	move.w	d0,-18(a5)
	move.b	bm_tgly,d0
	move.w	d0,-20(a5)
	move.l	4(a1),a4		; the RastPort
	move.w	(a2),d4
	add.w	8(a1),d4		; x0
	move.w	2(a2),d5
	add.w	10(a1),d5		; y0
	move.w	4(a2),d6
	move.w	d6,-10(a5)
	add.w	d4,d6
	subq.w	#1,d6			; x1
	move.w	6(a2),d7
	move.w	d7,-12(a5)
	add.w	d5,d7
	subq.w	#1,d7			; y1
	move.l	RmnGfx,a6
	move.w	-2(a5),a3		; the background
	move.w	d4,d0
	move.w	d5,d1
	move.w	d6,d2
	move.w	d7,d3
	bsr	bm_tgrf
	move.w	-4(a5),a3		; top and left: shine (pressed: shadow)
	tst.w	-14(a5)
	beq.s	.r1
	move.w	-6(a5),a3
.r1:	move.w	d4,d0
	move.w	d5,d1
	move.w	d6,d2
	move.w	d5,d3
	add.w	-20(a5),d3
	subq.w	#1,d3
	bsr	bm_tgrf
	move.w	d4,d0
	move.w	d5,d1
	move.w	d4,d2
	add.w	-18(a5),d2
	subq.w	#1,d2
	move.w	d7,d3
	bsr	bm_tgrf
	move.w	-6(a5),a3		; bottom and right: shadow (pressed: shine)
	tst.w	-14(a5)
	beq.s	.r2
	move.w	-4(a5),a3
.r2:	move.w	d4,d0
	move.w	d7,d1
	sub.w	-20(a5),d1
	addq.w	#1,d1
	move.w	d6,d2
	move.w	d7,d3
	bsr	bm_tgrf
	move.w	d6,d0
	sub.w	-18(a5),d0
	addq.w	#1,d0
	move.w	d5,d1
	move.w	d6,d2
	move.w	d7,d3
	bsr	bm_tgrf
	move.w	-10(a5),d0		; the centre: d4, d5
	lsr.w	#1,d0
	add.w	d0,d4
	move.w	-12(a5),d0
	lsr.w	#1,d0
	add.w	d0,d5
	tst.w	-16(a5)
	bne	.depth
	moveq	#0,d6			; close: a square, an ink frame, light inside
	move.w	-12(a5),d6
	mulu	#3,d6
	divu	#10,d6			; half its side
	move.w	-8(a5),a3
	move.w	d4,d0
	sub.w	d6,d0
	move.w	d5,d1
	sub.w	d6,d1
	move.w	d4,d2
	add.w	d6,d2
	subq.w	#1,d2
	move.w	d5,d3
	add.w	d6,d3
	subq.w	#1,d3
	bsr	bm_tgrf
	move.w	-4(a5),a3		; inside: shine (pressed: the background)
	tst.w	-14(a5)
	beq.s	.c1
	move.w	-2(a5),a3
.c1:	move.w	d4,d0
	sub.w	d6,d0
	add.w	-18(a5),d0
	move.w	d5,d1
	sub.w	d6,d1
	add.w	-20(a5),d1
	move.w	d4,d2
	add.w	d6,d2
	subq.w	#1,d2
	sub.w	-18(a5),d2
	move.w	d5,d3
	add.w	d6,d3
	subq.w	#1,d3
	sub.w	-20(a5),d3
	bsr	bm_tgrf
	bra	.dx
.depth:	moveq	#0,d6			; depth: a window behind (outline), one in front (filled)
	move.w	-10(a5),d6
	add.w	d6,d6
	divu	#5,d6			; d6 = its width: w 2/5
	moveq	#0,d7
	move.w	-12(a5),d7
	add.w	d7,d7
	divu	#5,d7			; d7 = its height: h 2/5
	move.w	-10(a5),d0
	lsr.w	#3,d0
	move.w	d0,-22(a5)		; the offset: w / 8, h / 8
	move.w	-12(a5),d0
	lsr.w	#3,d0
	move.w	d0,-24(a5)
	move.w	d6,d0			; the one behind at d4, d5
	lsr.w	#1,d0
	sub.w	d0,d4
	move.w	-22(a5),d0
	lsr.w	#1,d0
	sub.w	d0,d4
	sub.w	-18(a5),d4
	move.w	d7,d0
	lsr.w	#1,d0
	sub.w	d0,d5
	move.w	-24(a5),d0
	lsr.w	#1,d0
	sub.w	d0,d5
	sub.w	-20(a5),d5
	move.w	-2(a5),a2		; behind: the background inside
	bsr.s	.win
	add.w	-22(a5),d4
	add.w	-18(a5),d4
	add.w	-24(a5),d5
	add.w	-20(a5),d5
	move.w	-4(a5),a2		; in front: shine inside (pressed: the background)
	tst.w	-14(a5)
	beq.s	.w2
	move.w	-2(a5),a2
.w2:	bsr.s	.win
.dx:	unlk	a5
	movem.l	(sp)+,d2-d7/a2-a6
	moveq	#0,d0
	rts
; a window at d4, d5, d6 x d7: an ink frame, A2's pen inside
.win:	move.w	-8(a5),a3
	move.w	d4,d0
	move.w	d5,d1
	move.w	d4,d2
	add.w	d6,d2
	subq.w	#1,d2
	move.w	d5,d3
	add.w	d7,d3
	subq.w	#1,d3
	bsr.s	bm_tgrf
	move.l	a2,a3
	move.w	d4,d0
	add.w	-18(a5),d0
	move.w	d5,d1
	add.w	-20(a5),d1
	move.w	d4,d2
	add.w	d6,d2
	subq.w	#1,d2
	sub.w	-18(a5),d2
	move.w	d5,d3
	add.w	d7,d3
	subq.w	#1,d3
	sub.w	-20(a5),d3
;	fall through
; A4 = RastPort, A6 = GfxBase, A3 = the pen, D0-D3 = the rectangle (nothing when empty)
bm_tgrf:
	cmp.w	d0,d2
	blt.s	.x
	cmp.w	d1,d3
	blt.s	.x
	movem.w	d0-d3,-(sp)
	move.l	a4,a1
	move.l	a3,d0
	jsr	-342(a6)		; SetAPen
	movem.w	(sp)+,d0-d3
	move.l	a4,a1
	jsr	-306(a6)		; RectFill
.x:	rts

bm_tgwin:				; each window's pointer and its tags
	dc.l	MainMenuWnd,MainMenuWindowTags
	dc.l	HelpPageWnd,HelpPageWindowTags
	dc.l	AboutWnd,AboutWindowTags
	dc.l	MC68020Wnd,MC68020WindowTags
	dc.l	OverwriteWnd,OverwriteWindowTags
	dc.l	QuitWnd,QuitWindowTags
	dc.l	CheatWnd,CheatWindowTags
	dc.l	ImpErrorWnd,ImpErrorWindowTags
bm_tgicn:	dc.b	"imageclass",0
bm_tgbn:	dc.b	"buttongclass",0
	even
	ENDC

; ---- PROGDIR:AmiPCEngine.config -> bm_classic ("Menu = Classic"). No file, no line: the big menu.
bm_config:
	movem.l	d0-d4/a0-a2/a6,-(sp)
	sf	bm_classic
	bsr	bm_cfgread		; d3 = bytes in bm_buf
	ble	.x
	lea	bm_buf,a0
	clr.b	(a0,d3.l)		; the end
.line:	move.b	(a0),d0			; a line: blanks, the key, blanks, "=", blanks, the value
	beq	.x
	cmp.b	#" ",d0
	beq.s	.sk
	cmp.b	#9,d0
	bne.s	.key
.sk:	addq.l	#1,a0
	bra.s	.line
.key:	lea	bm_kmenu(pc),a1
	bsr.s	.word
	beq.s	.next
	move.b	(a0),d0			; "Classic"
	or.b	#$20,d0
	cmp.b	#"c",d0
	bne.s	.next
	st	bm_classic
.next:	move.b	(a0)+,d0		; to the next line
	beq.s	.x
	cmp.b	#10,d0
	bne.s	.next
	bra.s	.line
.x:	movem.l	(sp)+,d0-d4/a0-a2/a6
	rts
; A0 at a line's first word, A1 = a key -> NE: it is the key, A0 after "=" and blanks
.word:	move.b	(a1)+,d1
	beq.s	.wend
	or.b	#$20,d1
	move.b	(a0),d0
	or.b	#$20,d0
	cmp.b	d1,d0
	bne.s	.wno
	addq.l	#1,a0
	bra.s	.word
.wend:	bsr.s	.blank
	cmp.b	#"=",(a0)
	bne.s	.wno
	addq.l	#1,a0
	bsr.s	.blank
	moveq	#1,d0
	rts
.wno:	moveq	#0,d0
	rts
.blank:	cmp.b	#" ",(a0)
	beq.s	.b1
	cmp.b	#9,(a0)
	bne.s	.b2
.b1:	addq.l	#1,a0
	bra.s	.blank
.b2:	rts

; the config file into bm_buf -> D3 = its bytes (0: none, empty, or unreadable; -1: too big).
; No requesters (pr_WindowPtr -1). Keeps D0-D2/A0-A6.
bm_cfgread:
	movem.l	d0-d2/d4-d5/a0-a1/a5-a6,-(sp)
	bsr	bm_noreq
	moveq	#0,d5
	move.l	_DosBase,d0
	beq.s	.x
	move.l	d0,a6
	move.l	#bm_cfgn,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	-30(a6)			; Open
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#bm_buf,d2
	move.l	#BM_BUFSZ,d3
	jsr	-42(a6)			; Read
	move.l	d0,d5
	move.l	d4,d1
	jsr	-36(a6)			; Close
	cmp.l	#BM_BUFSZ,d5		; full: maybe more, too big
	bcs.s	.x
	moveq	#-1,d5
.x:	bsr	bm_req
	move.l	d5,d3
	movem.l	(sp)+,d0-d2/d4-d5/a0-a1/a5-a6
	rts

; no DOS requesters while the config is read (pr_WindowPtr -1), then as it was
bm_noreq:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a0
	move.l	$b8(a0),bm_winptr	; pr_WindowPtr
	moveq	#-1,d0
	move.l	d0,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
bm_req:	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)
	move.l	d0,a0
	move.l	bm_winptr,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFNE	BigMenuDbg
; test: PROGDIR:bigmenu.log = step, ModeID, width, height, depth, X, Y, font height (hex)
bm_dbgw:
	movem.l	d0-d7/a0-a6,-(sp)
	movem.l	bm_mode,d0-d3
	movem.l	d0-d3,bm_dbg+4
	move.l	RmnSXn,bm_dbg+4*5	; SXn, SXd
	move.l	RmnSYn,bm_dbg+4*6	; SYn, SYd
	moveq	#0,d0
	move.w	RmnFontH,d0
	move.l	d0,bm_dbg+4*7
	lea	bm_dbg,a0
	lea	bm_dbgt,a1
	moveq	#BM_DBGN-1,d2
.l:	move.l	(a0)+,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d3
	and.b	#15,d3
	add.b	#"0",d3
	cmp.b	#"9",d3
	bls.s	.d
	addq.b	#7,d3
.d:	move.b	d3,(a1)+
	dbf	d1,.h
	move.b	#" ",(a1)+
	dbf	d2,.l
	move.b	#10,-1(a1)
	move.l	_DosBase,a6
	move.l	#bm_dbgname,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	-30(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#bm_dbgt,d2
	moveq	#BM_DBGN*9,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	jsr	-36(a6)
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
bm_dbgname:	dc.b	"PROGDIR:bigmenu.log",0
	even
	ENDC

bm_ngads:
	dc.l	MainMenuNGads,MainMenu_CNT,HelpPageNGads,HelpPage_CNT
	dc.l	AboutNGads,About_CNT,MC68020NGads,MC68020_CNT
	dc.l	OverwriteNGads,Overwrite_CNT,QuitNGads,Quit_CNT
	dc.l	CheatNGads,Cheat_CNT,ImpErrorNGads,ImpError_CNT,0
bm_itexts:
	dc.l	MainMenuText0,HelpPageText0,AboutText0,MC68020Text0,OverwriteText0
	dc.l	QuitText0,CheatText0,ImpErrorText0,0
bm_imgs:				; planar data, width, height, depth
	dc.l	GGLogo
	dc.w	325,51,3
	dc.l	GBTeclado
	dc.w	47,16,3
	dc.l	GBJoyStick
	dc.w	47,16,3
	dc.l	GBJoypad
	dc.w	47,16,3
	dc.l	GBCD32
	dc.w	47,16,3
	dc.l	0
bm_gfxn:	dc.b	"graphics.library",0
bm_intn:	dc.b	"intuition.library",0
bm_p96n:	dc.b	"Picasso96API.library",0
bm_pixn:	dc.b	"rmpixel.font",0	; the Pixel font, made at run time (never on disk)
bm_cfgn:	dc.b	"PROGDIR:AmiPCEngine.config",0
bm_kmenu:	dc.b	"Menu",0		; the config's word
	even
	include	"rtgmenu.s"

	SECTION	BigMenuData,DATA
bm_on:		dc.b	0		; the menu is big
bm_classic:	dc.b	0		; "Menu = Classic"
bm_fy:		dc.w	8		; the menu font's height
	cnop	0,4
bm_mode:	dc.l	0,0,0,0		; ModeID, width, height, depth
bm_want:	dc.l	0		; the height asked: 1080, then 720
bm_winptr:	dc.l	0
	IFEQ	TgOff
bm_tglx:	dc.b	3		; the title bar gadgets' bevel lines: across, down
bm_tgly:	dc.b	2
	cnop	0,4
bm_tgit:	dc.l	$80020003,0,$80020004,0,BM_TGWHICH,0,0	; IA_Width, IA_Height, which
bm_tggt:	dc.l	$80030001,0,$80030003,0,$80030005,0,$80030007,0	; GA_Left / GA_RelRight, GA_Top, GA_Width, GA_Height
	dc.l	$8003000A,0,$8003001A,1,$80030016,1,$8003001E,0,0	; GA_Image, GA_TopBorder, GA_RelVerify, GA_SysGType
	ENDC
	include	"rtgmenu_data.s"
	cnop	0,4
bm_pix36:	incbin	"data/rmfont_18x36.bin"	; rtg-framework tools/menufont.py (z00p)
	cnop	0,4
bm_pix24:	incbin	"data/rmfont_12x24.bin"
	cnop	0,4
bm_mk36:	incbin	"data/rmmark_18x36.bin"	; the menu's tick and Amiga key (menufont.py)
	cnop	0,4
bm_mk24:	incbin	"data/rmmark_12x24.bin"
bm_mtags:	dc.l	$80080031,0		; GTMN_TextAttr (the menu's)
	dc.l	$80080041,RmnChkImg	; GTMN_Checkmark
	dc.l	$80080042,RmnKeyImg	; GTMN_AmigaKey
	dc.l	0
bm_wtags:	dc.l	$80000093,0		; WA_NewLookMenus (the menu's)
	dc.l	$8000006D,RmnChkImg	; WA_Checkmark
	dc.l	$80000094,RmnKeyImg	; WA_AmigaKey
	dc.l	0
	cnop	0,4
bm_hrtab:				; the picture, its redraw at 1080, at 720
	dc.l	GGLogo,bm_hlogo1,bm_hlogo7
	dc.l	GBTeclado,bm_hkey1,bm_hkey7
	dc.l	GBJoyStick,bm_hstick1,bm_hstick7
	dc.l	GBJoypad,bm_hpad1,bm_hpad7
	dc.l	GBCD32,bm_hcd1,bm_hcd7
	dc.l	0
	cnop	0,4			; tools/bigmenu_art.py; rtg-framework tools/agbart (z00p)
bm_hlogo1:	incbin	"data/hires_pcelogo_1080.bin"
bm_hkey1:	incbin	"data/hires_teclado_1080.bin"
bm_hstick1:	incbin	"data/hires_joystick_1080.bin"
bm_hpad1:	incbin	"data/hires_joypad_1080.bin"
bm_hcd1:	incbin	"data/hires_cd32_1080.bin"
bm_hlogo7:	incbin	"data/hires_pcelogo_720.bin"
bm_hkey7:	incbin	"data/hires_teclado_720.bin"
bm_hstick7:	incbin	"data/hires_joystick_720.bin"
bm_hpad7:	incbin	"data/hires_joypad_720.bin"
bm_hcd7:	incbin	"data/hires_cd32_720.bin"
	even

	SECTION	BigMenuBss,BSS
	IFNE	BigMenuDbg
bm_dbg:		ds.l	BM_DBGN
bm_dbgt:	ds.b	BM_DBGN*9
	ENDC
BM_BUFSZ	=2048
bm_buf:		ds.b	BM_BUFSZ+2
	IFEQ	TgOff
bm_tgcls:	ds.l	1		; the image class
bm_tgo:		ds.b	BM_TGN*BM_TGOSZ	; each window's gadgets and images
bm_tgt:		ds.b	BM_TGN*BM_TGTSZ	; each window's title with room for the close gadget
bm_tgf:		ds.b	BM_TGN		; each window's close / depth flags (WFLG_*)
	ENDC
	SECTION	BigMenuChip,BSS_C
BMK_BUFSZ	=1024			; the tick and Amiga key, 2 planes each (720 bytes at 1080)
bm_mkbuf:	ds.b	BMK_BUFSZ
