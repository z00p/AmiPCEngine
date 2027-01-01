AmiPCEngine @VERSION@
=====================

A PC Engine / TurboGrafx-16 and SuperGrafx emulator for AGA Amigas,
by Juan Antonio Gomez Galvez and z00p, in 68020+ assembly.

SuperGrafx support is new in this version, so please report anything
that goes wrong (section 10).

AmiPCEngine takes over the machine while a game runs and drives the
Amiga's custom chips directly (or a Picasso96 screen, see RTG below).
Esc returns to the menu.

You need HuCard images (.pce or .sgx files) of your own. None are
included. They have to be copies you may legally have, for example
dumps of cards you own, or homebrew games whose authors allow it.


Contents
--------
  1. Requirements
---------------
- An AGA Amiga (A1200, A4000) with AmigaOS 3.0 or later and a fast
  CPU: an A1200 with a PiStorm, a fast 68060, or a machine of that
  class. On a 68030 or a stock 68020 the games run far below full
  speed, so they are not supported.
- Without AGA (an A500 or A2000 with a PiStorm, for example) it runs
  on RTG only: Picasso96 and a 16-bit screen mode. The Display
  setting stays on RTG.
- Without a 68020, or with neither AGA nor RTG, the program says
  "Needs 68020+ and AGA or RTG!".
- Speed, on an A1200 with a PiStorm (12 November 2026, eight test
  games, 1500 to 2400 frames each): all eight at full speed on RTG;
  on AGA seven at full speed and HuZERO in play at 99%.
  Not tested on a real 68060 card or other fast machines.
- Memory: about 630 KB of chip RAM and 1.3 MB of other RAM for the
  program (from the sizes in the executable), and the game on top.
  The RTG screen, or the AGA picture, takes over 1 MB more from fast
  RAM. If memory runs short on AGA, the program falls back to a
  simpler picture with one set of sprite colours (as in 1.4).
- For RTG: Picasso96 and a 16-bit screen mode. The menu uses an 8-bit
  mode of at least 640x212 (640x480 is best). 960x540 is the first
  choice for play, because it is an exact 2x on a 1080p display.
- Optional: xpkmaster.library, to load XPK-packed cartridge files.
- Optional, for AHI sound (Sound menu, Output: AHI): AHI 4.x or later
  (ahi.device) with a driver, such as Emu68's HDMI audio driver on a
  PiStorm, or WinUAE's own.
- While a game runs, the program takes over the whole machine and the
  system is frozen. Leave with Esc, not with a reset.


2. Installation
---------------
Copy the AmiPCEngine drawer to your hard disk or CF/SD card, anywhere.
Keep the files together. "Save Prefs" writes S:AmiPC-Engine.prefs.
The drawer has to be writable: the Saves drawer holds the games'
backup RAM and the States drawer the save states.

The Homebrew drawer inside is where the Insert requester opens. It is
empty. Put your .pce files in it, or browse to them anywhere else.


3. Running it: AGA and RTG
--------------------------
Double-click one of the icons in the AmiPCEngine drawer:

  AGA              the Amiga's own (AGA) video output, with the PC
                   Engine's own colours: the picture is drawn in fast
                   RAM with every sprite palette and the full width,
                   and copied into an 8-plane AGA screen, scrolling by
                   hardware where the game scrolls. The screen is
                   NTSC (60 Hz) unless Screen says PAL.
  RTG              the same program with the ToolType RTG: the picture
                   goes to a Picasso96 screen (for example a PiStorm's
                   HDMI output). The menu opens there too, so no
                   15 kHz screen is needed: on a 1920x1080 Picasso96
                   mode (else 1280x720) at that size, with a large
                   font and redrawn pictures; without those modes at
                   double height. The line Menu = Classic in a text
                   file AmiPCEngine.config in the drawer gives the
                   menu as before.

Both play the sound on Paula, or through AHI if you choose Output: AHI
in the Sound menu (see AHI below). Versions 3.0 and 3.1 had a separate
RTG AHI program for this. If you unpack 3.2 over 3.1, delete the old
RTG AHI icon yourself. Its AHIMODE ToolType now works on the AGA and
RTG icons.

Up to 1.4 the program was called AmiPCEngine and its RTG icon
AmiPCEngine RTG. If you unpack 2.0 over 1.4, delete those two icons
(and the Debug ones) by hand, and use the new name in Shell scripts
and game launchers.

The RTG screen gives every one of the 16 sprite palettes, the full
width of the picture, and no flicker from drawing while the picture is
shown. If Picasso96 or a suitable mode is missing, or there is not
enough memory, the program carries on in AGA mode.

ToolTypes (in the icon's Information window):
  RTG        use the Picasso96 screen
  SCANLINES=OFF|25|50|75|BLENDLIGHT|BLEND|BLENDSTRONG
             RTG only, at 2x or more: every other screen row darkened
             by 25, 50 or 75 percent, or blended: the dark row is the
             mix of the lines above and below it, at 75 percent
             brightness for BLENDLIGHT, 50 for BLEND and 25 for
             BLENDSTRONG. OFF is the default. The same setting is the
             menu's Scanlines gadget (ghosted on AGA); it is kept by
             Save Prefs. A SCANLINES ToolType or Shell word wins over
             the saved prefs.
  RTGMODE=AUTO|<width>x<height>|<mode ID>
             RTG only: the Picasso96 screen mode for play. AUTO (the
             default) picks one itself from the 16-bit modes: 960x540
             (an exact 2x on a 1080p display), then 640x480, then the
             smallest mode that holds the picture at 2x, then one
             that holds it at 1x. RTGMODE=800x600 takes the 16-bit
             mode of that size, RTGMODE=$50041100 the mode with that
             ID (hex). The mode has to be 16-bit and at least 352x240.
             The picture is scaled by the largest whole number that
             fits and centred. The same choice is the menu's Display
             gadget; it is kept by Save Prefs. An RTGMODE ToolType or
             Shell word wins over the saved prefs. If the mode can't
             be opened, the automatic choice is used instead.
  CDMUSIC=<percent>
             CD games: the CD music's level in the sound mix, as a
             percentage of the disc's own level, 0 to 400. The
             default is 200. Loud tracks may clip at 200 or more.
  AHIMODE=AUTO|<mode ID>|OFF
             plays the sound through AHI on the mode given: AUTO
             is AHI Prefs' default mode, AHIMODE=$001F0012 the mode
             with that ID (in hex), and OFF plays on Paula. The
             ToolType overrides the Sound menu's Output and AHI
             mode; without it, the Sound menu decides.
  PLAINNTSC  on a PAL Amiga, the NTSC screen is the chipset's own
             NTSC frame, as in 2.1: games run 0.9% slow. Without it
             (the default) the program sets up a 262-line frame at
             the PC Engine's rate. Use it only for a display or an
             emulator that shows a black screen otherwise (WinUAE
             did, until its NTSC box was ticked).

From a Shell: AGA RTG   (the word RTG, as the ToolType)
              AGA RTG SCANLINES=50
              AGA RTG RTGMODE=800x600
              AGA CDMUSIC=150

Starting a game straight away (from a Shell, a script or a game
launcher such as Lupa):

  AGA [HuCard] [AGA|RTG] [ONEGAME] [MENU] [SGX]
      [PROFILE=030|FAST|AUTO]

  HuCard     the file to load: the first word that isn't one of
             these, or a "quoted" name (with spaces). It is loaded as
             Insert would and started at once.
  AGA / RTG  the display for this run, over the RTG ToolType.
  ONEGAME    leaving the game (Esc, Help, or both CD32 shoulder
             buttons, with Play in six-button games) quits the
             program, after the game is saved, so you go straight
             back to the launcher. A HuCard that can't be loaded
             shows the error, then quits.
  MENU       load the HuCard but stay in the menu.
  SGX        (4.0) run the HuCard as a SuperGrafx game. The five
             SuperGrafx games are recognised without it.
  PROFILE=   accepted for launchers that use it; this program has
             one profile (030 still runs, with return code 5).

  For example:
    AGA "Work:PC Engine/Homebrew/HuZERO.pce" RTG ONEGAME

A HuCard project icon whose default tool is the AGA program (with its
full path) works the same way, and its ToolTypes may hold RTG, AGA,
ONEGAME, MENU and SGX.

Return codes (for scripts and launchers): 0 normal, 5 ran with a
fallback (RTG asked for but not available, or PROFILE=030), 10 the
HuCard could not be loaded (with ONEGAME), 20 this Amiga can't run
the program (no 68020, or neither AGA nor RTG).

The screen starts in NTSC (60 Hz), the PC Engine's own rate, unless
the menu's Screen gadget (or your saved prefs) says PAL. PAL (50 Hz)
is there for TVs and monitors that won't take 60 Hz: the games run at
5/6 speed, sound and music too, and on RTG text a game redraws in
mid-frame can look rough. (Up to 2.2 the AGA screen was always NTSC.)

On a PAL Amiga the NTSC screen runs a programmed frame of 262 lines
at 59.90 Hz, close to the PC Engine's 59.83 Hz. (The chipset's own
NTSC frame on a PAL Amiga is 59.28 Hz, and up to 2.1 games ran 0.9%
slow.) An NTSC Amiga uses its own NTSC frame, which is already right.

AHI (since 3.0; in the Sound menu since 3.2): choose Output: AHI in
the Sound menu and HuCards, CD and Arcade Card games play their sound
through AHI instead of Paula, from the next Power ON or Continue.
Paula is the default. AHI mode... opens AHI's own requester to pick
the mode; if you don't pick one, AHI Prefs' default mode is used. On
a PiStorm A1200 with Emu68's HDMI audio driver, the sound comes out
of the HDMI port with the picture. All six channels are mixed in
stereo at 48 kHz, each with its own left/right balance, and CD music
plays at the disc's own 44.1 kHz. Tone > Warm works over HDMI too:
the program copies the A1200's treble filter in its own mix.

The sound falls back to Paula if ahi.device is missing, if the mode
won't open, or if the mode is one of AHI's own Paula modes (those
can't work while a game has taken over the machine, so the program
uses Paula directly). The menu's screen title tells you which you'll
get: "Sound: AHI: <mode name>", or "Sound: Paula" and the reason.

AHI takes about 1.5 to 2.5% more of a PiStorm A1200's time per frame
than Paula, and a CD game's music needs twice the RAM. The music is
only loaded at 44.1 kHz if Output: AHI is already chosen when you
insert the disc, so choose it first. If the music won't fit in RAM at
44.1 kHz with 4 MB to spare, it's loaded at 22 kHz instead.

AHI on the AGA screen hasn't been tested. With a PiStorm's HDMI sound
(the Emu68 HDMI modes) you only hear it if the AGA picture also goes
out through that HDMI port, for example with a Flamethrower, so a
requester warns you when you pick one of those modes on AGA. Other AHI
drivers, such as WinUAE's or a sound card's, play as normal without
the warning.

The AGA picture is 336 pixels wide, so wide games such as R-Type fit,
and 232 lines high: the bottom 8 lines of a 240-line game are cut. RTG
shows all of them.


4. The menu
-----------
Insert         opens a file requester on the Homebrew drawer. Pick a
               .pce or .sgx file. A 512-byte copier header is skipped. XPK
               files are unpacked if xpkmaster.library is there.
               A .cue file loads a CD-ROM game (see CD-ROM in 7).
Power ON       starts the game from the beginning.
Continue       goes back into the game you left with Esc.
Exit           back to Workbench, after "Are you sure to Quit?"
               (Yes / No; No goes back to the menu, and Continue
               still goes back into the game). Project > Quit and
               the close gadget ask the same.
Help Page      a summary of the keys and pads.
Backup RAM     the game's save file: "No save file yet", "Save file
               found", "Save file loaded" or "Game saved".
Console        (4.0) the selector next to the ROM size: PC Engine or
               SuperGrafx, for the next Power ON. Insert sets it for
               you (see SuperGrafx in section 7). If you change it,
               the game has to start again, so Continue is greyed
               out. The selector is greyed out when no game is in,
               and for CD games.
Screen         NTSC (60Hz, the default) or PAL (50Hz, 5/6 speed), for
               the next Power ON or Continue (see section 3).
Display        AGA, or on RTG the mode the game is shown in (such as
               RTG 960x540). Pick mode... opens a screen mode
               requester with the 16-bit Picasso96 modes; Automatic
               goes back to the automatic choice (see RTGMODE in
               section 3). A new mode applies at the next Power ON or
               Continue. To switch between AGA and RTG, start the
               other icon.
Scanlines      RTG only (Off, Hard 25%, Hard 50%, Hard 75%, Blended
               light, Blended, Blended strong), see SCANLINES in
               section 3. A new setting applies at the next Power ON
               or Continue.
Joy-Control    the pad on each port, see section 5.
Colours menu   how the PC Engine's colours are shown on the display
               in use, from the next Power ON or Continue. RTG and
               AGA each keep their own choice: set RTG's from the RTG
               icon and AGA's from the AGA icon.
               Console / Straight RGB
                                 Console: mixed the way the console's
                                 own video output does it, a little
                                 less saturated, blue a little weaker
                                 (on AGA rounded to its 12-bit
                                 colours). Straight RGB: each level
                                 as it is, as in 2.6. The defaults
                                 are RTG Console and AGA Straight RGB.
Project menu   About, Help Page, Save Prefs, Quit (right mouse button).
Cartridges     Insert Cartridge, Eject Cartridge.
States menu    (3.0; CD games 3.1) Save state 1-4, Load state 1-4: see
               Save states below.
Sound menu     how the PC Engine's six sound channels are played (see
               Sound in section 7), from the next Power ON or
               Continue.
               Centred in both speakers
                                 ticked (the default): a HuCard's
                                 centred channel also plays on a free
                                 voice on the other side, so it is
                                 heard in the middle. Not ticked: in
                                 one speaker only, as in 2.5.1.
               CD music          ticked (the default): a CD game's
                                 music is loaded with the disc. Not
                                 ticked: the CD music is left out,
                                 silent, and needs no Fast RAM;
                                 sound effects and ADPCM speech stay.
                                 From the next Insert of a .cue.
               Output: Paula     (3.2) ticked by default: the sound
                                 plays on the Amiga's own sound chip.
               Output: AHI       (3.2) the sound plays through AHI
                                 (see AHI in section 3).
               AHI mode...       (3.2) opens AHI's requester to choose
                                 the mode Output: AHI uses.
                                 Both AHI items are greyed out if
                                 ahi.device isn't installed.
Tone menu      Bright (unfiltered), Soft (4.5 kHz), Warm (A1200
               filter): Soft, the default, cuts the treble of a CD
               game's sound mix a little; Warm turns on the Amiga's
               own audio filter (the one tied to the power light)
               while a game plays, HuCard or CD. On a HuCard, Soft
               sounds as Bright.

Save Prefs keeps the Screen, Display (the RTG mode), Scanlines,
Joy-Control, Colours (RTG and AGA), Sound (Centred in both speakers,
CD music, Output, AHI mode) and Tone settings and the drawer the
requester was last in.

On OS 3.5 and later (chooser.gadget) the Screen, Display, Scanlines
and port settings open a list to pick from. Without chooser.gadget,
as on OS 3.1, each click steps to the next setting.

Games that save to backup RAM keep their saves: one 8 KB file per
game in a Saves drawer next to the emulator, named after the ROM.
It's written when you go back to the menu with Esc or Help, and
only if the game changed something, so go back to the menu before
you switch off. The emulator's drawer has to be writable. Delete a
game's file to start it from scratch.

Save states: the States menu's Save state 1-4 keeps the game as it was
when you left it with Esc, the whole machine and its backup RAM, in
the States drawer next to the program, named after the ROM or the .cue
(<game>.st1 to .st4). Play first: Power ON, then Esc. Load state lists
only the slots that hold a file; the state then waits in the menu, and
Continue starts it (Power ON, Insert or Eject drop it). A state made
for another game, a damaged file or one from a newer version is
refused with a message, and nothing changes. A load also puts the
game's backup RAM back as it was in the state; before that is first
written to the Saves drawer, the old save file is kept as
<game>.bup.old. CD games (3.1) save the CD unit too, where the music
and ADPCM were, the CD RAM and the Arcade Card's 2 MB (packed): a
state file is about 450 KB, about 1 MB for a game that fills the card
(Strider), and saving one needs about 2.5 MB of free memory for a
moment. A state is refused for another disc or another System Card.
A HuCard's state only loads on the console it was saved on: if you see
"State of another console!", change the console selector first.


5. Controllers and keys
-----------------------
The PC Engine pad has a d-pad, buttons I and II, Select and Run. The
menu's Help Page calls II "A" and I "B".

Keyboard (always on, whatever the ports are set to)
  Cursor keys            d-pad
  Left Shift, L Amiga    button II
  Space, Left Alt        button I
  Del                    Select
  Return, Help           Run
  Esc                    back to the menu

Joy-Control in the menu sets what is plugged into each port. Port 2
is the joystick port, port 1 the mouse port (unplug the mouse, or
leave port 1 on None). With port 1 on None, port 2 and the keyboard
both control the same PC Engine pad. With a pad set on both ports, the game
sees a multitap with two pads: port 2 is player 1 (with the
keyboard), port 1 is player 2. Two-player games such as Bomberman
'94 and the VS modes of fighting games then have a pad each.
  None              nothing read on that port
  Joystick          stick = d-pad, fire 1 = II, fire 2 = I, and a
                    third fire button (pin 5), where there is one,
                    = Run
  CD32 pad          a CD32 pad or adapter, see below
  CD32 (KTRL+)      the same, with the pad clocked the other way
                    round. The KTRL CD32+ and the Mega Multi adapter
                    in CD32 mode want it; the first KTRL CD32 and
                    most adapters want CD32 pad. Try the other one
                    when a pad misses or mixes up buttons.
The first start has port 1 on None and port 2 on Joystick.

A CD32 pad works as a PC Engine pad with two or six buttons, picked
by the game: the emulator watches how the game reads the pad. Nearly
every game reads it as a two-button pad:
  red = II, blue = I, green = Select, yellow = Run, Play = Run (most
  CD32 adapters send Start as Play), left shoulder = Select, right
  shoulder = Run; both shoulders together = back to the menu.
Games made for the six-button pad (Avenue Pad 6), such as Street
Fighter II' and Art of Fighting, get one, a fraction of a second after
they start reading it that way:
  red = II, blue = I, green = III, yellow = IV, left shoulder = V,
  right shoulder = VI, Play = Run, Del on the keyboard = Select; both
  shoulders and Play together = back to the menu.
The real pad has a 2/6 switch, as games not made for it misread it
in six-button mode; here that choice is made for you.

PadCheck, in the AmiPCEngine drawer, is a small Amiga program that
reads the two joystick ports as the emulator does in a game, with the
Workbench still running: the stick and fire buttons, and the CD32 read
both ways. Hold the buttons one by one and it shows what arrives, and
it says which Joy-Control setting suits the pad. Other pad testers go
through the OS (lowlevel.library, Poseidon), so they show pads that
the emulator can't read in a game, USB pads above all. On some
systems they also show a pad in a joystick port a second time, as a
third or fourth port, as if it were a USB pad, with no USB pad
plugged in. Close them while PadCheck runs: two programs reading a
CD32 pad in one frame make it unsteady.

Pad test: PadTest.pce and PadTest6.pce in the Homebrew drawer are
small HuCards of our own. Each lists the PC Engine buttons with the
CD32 pad and joystick buttons that drive them, and a box that turns
green while the game sees the button held. PadTest reads the pad as
nearly all games do (two buttons), PadTest6 as games made for the
six-button pad do (III to VI as well). If a button flickers or does
nothing in a game, run them, try the other CD32 setting (CD32 pad or
CD32 (KTRL+)), and send a photo of the screen with the name of your
pad or adapter.

Juan's built-in debugger (keys P, T and S) is not in this program.


6. Speed problems
-----------------
If a game runs slowly on your machine, please report it (section 10).
Builds that draw timing rows on the screen are available on request.


7. What works and what does not
-------------------------------
Tested
  * Our own test set: public domain and homebrew games (PCE Invaders,
    HuZERO, Tongueman's Logic, HuCNoid, Bug Hunt, Island Adventure,
    Krunch, Flipit, UWOL and more), each run for 600 frames or more,
    and 30 commercial HuCards, run in WinUAE and checked against the
    Mesen emulator. Not every game was played through.
  * An A1200 with a PiStorm (RTG over HDMI, and AGA) for speed,
    picture and sound.
  * Not tested: a real 68060 card or other fast machines, ECS or OCS,
    a CD32, RTG boards other than the PiStorm's.
  Not all games work.

SuperGrafx (4.0)
  The SuperGrafx is a PC Engine with a second graphics chip. Five games
  need one: 1941 - Counter Attack, Aldynes, Battle Ace, Daimakaimura
  and Madou King Granzort.
  * Insert recognises these five, and any file whose name ends in
    .sgx, and sets the console selector (next to the ROM size) to
    SuperGrafx. If it doesn't recognise your copy, set the selector
    yourself.
  * Leave other games on PC Engine. Some of them, such as Space
    Harrier, don't expect the second chip.
  * SuperGrafx games run on RTG and AGA. On an A1200 with a PiStorm we
    played all five and Darius Plus on RTG, with Paula sound, and
    Aldynes and Darius Plus on AGA. We measured the speed of all six
    on AGA and of the five on RTG, in the opening stages: all ran at
    full speed. On AGA, 1941 and Granzort skip a picture now and then
    in busy scenes. We haven't played any of them to the end.
  * SuperGrafx games need more Fast RAM than PC Engine games. If there
    isn't enough, the program says "Not enough memory: SuperGrafx!".
  * Darius Plus runs on both consoles and starts as a PC Engine game.
    Choose SuperGrafx, then Power ON, for less flicker.

CD-ROM
  CD-ROM and Super CD-ROM games load from a CUE sheet with BIN (2352-
  byte sectors) or ISO (2048) files: pick the .cue with Insert, or
  give it on the command line. A CHD image has to be converted first,
  on a PC with MAME's chdman:
    chdman extractcd -i game.chd -o game.cue -ob game.bin
  * The System Card is needed: cd_bios.rom or syscard3.pce next to the
    .cue, or syscard3.pce or cd_bios.rom in the AmiPCEngine drawer.
    Use System Card 3.0 (it also runs Super CD-ROM games). A US card
    dump is turned round on loading.
  * The disc is read into RAM before the game starts, each file once
    from start to end: the data tracks (a few MB up to about 30 MB)
    and the CD music, at about half its size in the BIN file (its
    full size with Output: AHI, see section 3). Gradius
    II (a 520 MB BIN) takes about 40 seconds over a network share on
    a PiStorm A1200. Use a machine with plenty of Fast RAM: when it
    runs out, the rest of the music stays silent.
  * A small copy without the CD music loads in seconds and needs much
    less Fast RAM: cdshrink makes one on a PC, keeping the sound
    effects and ADPCM speech (Gate of Thunder: 533 MB to 26 MB). It is
    in the PC Tools drawer, with cdshrink.txt on how to use it.
  * CD music and ADPCM speech play. A CD game sends all its sound,
    the PSG too, through the software mix, on AGA and RTG. The music
    level is the CDMUSIC ToolType.
  * Each CD game has its own save file in the Saves drawer, named
    after its .cue. A disc without one starts from the shared
    "CD-ROM System" file that 2.2 used for all CD games, so 2.2
    saves carry over.
  * Gradius II, Star Parodier, Gate of Thunder and Rainbow Islands
    play with music and speech on a PiStorm A1200; Castlevania -
    Rondo of Blood, Valis II and Fighting Street in WinUAE.
  * ADPCM speech matches the Mesen emulator's sample for sample in
    Gate of Thunder.
  * Arcade Card: CD games get an Arcade Card with its 2 MB, so
    the games that need one run, with System Card 3.0 as above. Art of
    Fighting (Ryuuko no Ken) and Strider Hiryuu play on a PiStorm
    A1200. It needs 2 MB more Fast RAM while a CD game runs.

Not supported (there is no code for them)
  * The sprite collision flag, and the sprite overflow flag in PC
    Engine games.
  * USB pads and keyboards (Poseidon or other USB stacks). The emulator
    stops the OS while a game runs and reads the two joystick ports
    directly, so a USB stack can't run during play. Use a pad in a
    joystick port: a CD32 pad, or a joystick-port adapter for other
    pads (Joy-Control, Joystick setting). PadCheck shows what the
    emulator sees (section 5).

Sound
  HuCards: six PSG channels play on the Amiga's four voices, each with
  the game's own waveform at its pitch, volume and balance, and the
  LFO's vibrato. Noise (drums, explosions) and DDA samples (voices and
  drums in Soldier Blade and Parodius Da!) are played. Limits:
  * Amiga voices are hard left or right. A centred PC Engine channel
    also takes a free voice on the other side, so it is heard in the
    middle (Sound menu, Centred in both speakers); while all four
    voices are busy it comes out of one side.
  * With five or six channels playing, the loudest three keep a voice
    each and the others are mixed in software onto the fourth, so no
    note goes missing.
  CD games: all six channels, the CD music and ADPCM speech are mixed
  in software at 22 kHz and played in 14 bits, centred channels in
  the middle. The level is set automatically, with a soft limiter on
  the loudest peaks.
  * No LFO in the mix (channel 2 is silent while it is on); no tones
    above about 14 kHz.
  * DDA samples are played a frame or two late. On a PAL screen they
    play about 1/6 low, like the game. Below full speed they are
    stretched (up to 1.5x), and then break up.
  With Output: AHI, HuCards are mixed in software, as CD games are,
  and played in stereo with each channel's own balance and the LFO's
  full range; in a test set they came within 1 dB of the Mesen
  emulator. The LFO is played for CD games too, so the LFO limit
  above applies to Paula only.

Known faults
  * Parodius Da!: after PLAY SELECT the ship is picked with button I,
    not Run (as on the real console).
  * Games 256 pixels wide look narrow on an RTG screen at plain 2x.
  * Beer Girl Stadium: a few sprite colours differ from Mesen.
  * Street Fighter II': the card takes 2.5 MB of Fast RAM.
  * R-Type on AGA: thin dark streaks under some enemies in places.
    They don't affect play.


8. History
----------
  1997   Juan Antonio Gomez Galvez starts AmiPC-Engine. The first
         "Version Alpha", about 1997, is "abandoned due the Amiga AGA
         limitations" (his words, in his later readme).
  2011   Version 0.1, on Aminet.
  2020   Version 0.3, a preview, on Aminet on 30 June, for his friend
         Carlos Peris's birthday: 4 of the 6 sound channels, one
         sprite palette, and "68060 at 50mhz" as the minimum for real
         speed.
  2021   Version 0.5 (June 1st, 2021): the version in the sources and
         in the About box. It was never released.
  2026   Juan sent his sources. This community update, released with
         his permission, is built from them. It finishes what he
         started: all
         six sound channels, DDA samples, every sprite palette on an
         RTG screen, and full speed on an A1200 with a PiStorm.
         Version 1.0 came out on 31 October, 1.1 on 2 November,
         1.2 on 3 November, 1.3 on 4 November, 1.4 on 9 November,
         2.0 on 12 November, 2.1 on 14 November, 2.2 on 16
         November, 2.3 on 18 November, 2.4 on 21 November, 2.5
         on 23 November, 2.5.1 on 26 November, 2.6 on 28
         November, 2.7 on 3 December, 3.0 on 10 December, 3.1 on
         12 December, 3.2 on 14 December, 3.2.1 on 25 December
         and a preview of 4.0 on 30 December. 4.0 followed on
         1 January 2027.

In short, the changes from v0.5: the HuC6280 timer, the right CPU
speed, many game fixes, a new sound engine, an RTG screen and a faster
CPU core. The list is in CHANGES.txt.

Juan's earlier Aminet packages were misc/emu/pcengine_01.lha and
misc/emu/AmiPCEngine.lha; his v0.3, misc/emu/amipc-engine.lha,
replaced the latter in 2020 and stays on Aminet as it is.


9. Credits
----------
  AmiPC-Engine           Juan Antonio Gomez Galvez (GUS Entertainment)
  Versions 1.0 to 4.0    z00p
  Web and menu graphics  Multivac
  CD32 pad reading       Afrotechmods / FAmiga
  With thanks to         Zener and Sandman, and reassembler for his
                         guidance and direction
  Built with             Devpac III (HiSoft) and GadToolsBox (Jaba
                         Development) for the menu code; this release
                         is assembled with vasm.



10. Trademarks, licence, reporting problems
-------------------------------------------
PC Engine is a trademark of NEC and Hudson Soft, and TurboGrafx-16 of
NEC. This program is not affiliated with or endorsed by them.

AmiPCEngine is freeware by Juan Antonio Gomez Galvez (GUS
Entertainment). Versions 1.0 to 4.0, by z00p, are community updates
made and published with his permission.

Please report a game that misbehaves with its name, whether you used
AGA or RTG, PC Engine or SuperGrafx, your machine (CPU, accelerator or
emulator, and the RTG board or mode) and what you saw:
  https://github.com/z00p/AmiPCEngine/issues