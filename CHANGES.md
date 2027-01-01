# Changes from Juan's v0.5

AmiPCEngine is built from the sources of AmiPC-Engine v0.5 (June 1st,
2021) by Juan Antonio Gomez Galvez. This file lists what has
changed since then. His v0.3 preview (Aminet, 2020) had fewer features
than v0.5.

## New in 4.0

The first full release that runs SuperGrafx games. The program is the
4.0 Preview of 30 December 2026 with a new version number.

- SuperGrafx games run on RTG and AGA: 1941 - Counter Attack,
  Aldynes, Battle Ace, Daimakaimura and Madou King Granzort. On an
  A1200 with a PiStorm, all five ran at full speed on both. On AGA,
  1941 and Granzort skip a picture now and then in busy scenes, but
  the game and the sound don't slow down.
- A new selector next to the ROM size sets the console: PC Engine or
  SuperGrafx. Insert sets it for you when it recognises one of the
  five games, or when the file name ends in .sgx. You can change it
  yourself before Power ON.
- Save states work for SuperGrafx games. A state only loads on the
  console it was saved on.
- Add SGX after the game's name in the Shell, or as a ToolType, to
  start it as a SuperGrafx game.
- Paula: drums and explosions in HuCard games sound cleaner. When a
  drum went from its hiss to its thump, the end of the hiss used to
  play on over the thump, slowed down and too loud. You can hear the
  difference in 1941, Out Run and TwinBee. The fastest hiss is also
  a little quieter, closer to the real console.
- On AGA, the menu sits in the middle of the screen when you come back
  from a 60 Hz game. It used to sit too low.
- 2.5 MB homebrew games now play their sampled sounds and speech
  properly. Some of them played noise instead.
- Darius Plus runs on both consoles and starts as a PC Engine game.
  For less flicker, set the selector to SuperGrafx, then click Power
  ON.
- On AGA, Darius Plus scrolls up and down more smoothly. Most of the
  picture used to be redrawn at every step.

## New in 3.2.1

Fixes for saves and for Insert, all of them for when something goes
wrong.

- If you paused a game, tried to insert a file that isn't a HuCard and
  then chose Continue, the game's backup RAM was saved under the other
  file's name. It could even replace another game's save. The paused
  game now stays in the menu under its own name and saves to its own
  file.
- The same goes for a CD whose .cue names a file that isn't there. If
  a CD game was paused, its disc has already left memory by then, so
  the menu now says "No Cartridge Inserted!" and Continue is greyed
  out. Insert the game again to carry on from its last save. Before,
  Continue started it without its disc.
- If a HuCard couldn't be read to the end, the menu still offered
  Continue with no game in memory. It no longer does.
- If the disk filled up while a game's backup RAM was being saved, the
  old save was lost too. The new save is now written to a separate
  file first and only replaces the old one once it's complete.
- If the disk filled up during a save state, part of a file was left
  behind in the States drawer. It's now deleted.
- RTG: each frame takes slightly less work, because the pad is no
  longer read twice.
- The message for a CD with a missing file now says "A CD file is
  missing!".

## New in 3.2

- AHI sound is now an option in the Sound menu of the AGA and RTG
  programs. Choose Output: Paula (the default) or Output: AHI, and
  use AHI mode... to pick the AHI mode. Save Prefs remembers your
  choice. The separate RTG AHI program has gone: if you unpack 3.2
  over 3.1, delete its icon yourself. An AHIMODE ToolType on the AGA
  or RTG icon overrides the menu.
- AHI on the AGA screen hasn't been tested. With a PiStorm's HDMI
  sound (the Emu68 HDMI modes) you only hear it if the AGA picture
  also goes out through that HDMI port, for example with a
  Flamethrower, so a requester warns you when you pick one of those
  modes on AGA. Other AHI drivers, such as WinUAE's or a sound
  card's, don't need the warning.
- If you pick one of AHI's own Paula modes ("Paula: ..."), the game
  now plays on Paula directly and the menu title says so. Before,
  the game hung on a black screen and Esc didn't work.
- CD games on AHI play their music at the disc's full 44.1 kHz, as
  long as you choose Output: AHI before inserting the disc. 4 MB of
  RAM is always kept free for the system; if a disc's music won't
  fit at 44.1 kHz, it loads at 22 kHz instead. On Paula, CD music is
  22 kHz as before.
- Fixed: for games whose file name is longer than 26 characters (not
  counting the extension), such as "008 Gradius II - Gofer no
  Yabou.cue", the States menu showed the wrong slots as used and
  could miss a new save. The saved states themselves were fine. This
  had been wrong since 3.0.
- Fixed: once a game had saved to backup RAM, going back to the menu
  later could show "No save file yet" if nothing new had been saved
  in the meantime. It now keeps showing "Game saved".

## New in 3.1

- Save states for CD games and Arcade Card games, in all three
  programs: the same States menu and four slots as for HuCards,
  named after the .cue. A CD state holds the CD unit (the drive, the
  CD music and ADPCM players and where they are), its 64 KB, 192 KB
  and 64 KB of RAM, the backup RAM and the Arcade Card's 2 MB, packed.
  The files are about 450 KB, about 1 MB for a game that fills the
  card (Strider). Saving needs about 2.5 MB of free memory for a
  moment. A state for another disc or another System Card is refused
  with a message, as for HuCards.
- The Arcade Card is out of beta.

## New in 3.0

- A new program, RTG AHI, plays the sound through AHI instead of
  Paula while a game runs on the RTG display: HuCards, CD and Arcade
  Card games. On a PiStorm A1200 that means the sound comes out of
  the HDMI with the picture (Emu68's HDMI audio driver). The AHI mode
  is AHI Prefs' default, or the ToolType AHIMODE=<mode ID>;
  AHIMODE=OFF, the AGA display, or a mode that won't open give
  Paula, as in the other programs. The menu's screen title says
  which one this run uses. The RTG and AGA programs are unchanged.
- RTG AHI, HuCards: all six channels in stereo, each with its own
  balance, at 48 kHz, instead of Paula's four hard-left/right
  voices. Measured against the Mesen emulator on an A1200: every
  sound-test step within 1 dB, the games within half a dB in
  loudness and a fraction of a cent in pitch. The LFO's vibrato
  covers its full range (it bottomed out at 232 Hz on Paula, the
  chip goes down to 32 Hz), and channel 1 stays audible while it
  drives it, as on the chip. Noise is band-limited, so fast noise
  no longer sounds harsh.
- RTG AHI, CD games: the CD music plays at the disc's own 44.1 kHz,
  not halved to 22 kHz (twice the RAM for the music), and stays in
  tune with the picture.
- RTG AHI: Tone > Warm works over HDMI too. On Paula, Warm is the
  A1200's own audio filter, which HDMI never passes through; the AHI
  program makes the same kind of filter in the mix.
- Save states, for HuCards: a new States menu with Save state 1-4
  and Load state 1-4. A state is the whole machine at the moment
  you pressed Esc, backup RAM too, in a States drawer next to the
  program (<game>.st1 to .st4). Load state waits in the menu;
  Continue starts it. Only the slots that hold a file are offered
  for loading, and a state from another game, a damaged file or one
  from a newer version is refused with a message, changing nothing.
  Before backup RAM is first written after a load, the old save file
  is kept as <game>.bup.old. CD games: not yet.

## New in 2.7

- Colours menu: Console or Straight RGB, for the display in use (the
  RTG icon sets RTG's choice, the AGA icon AGA's, each kept on its
  own). Console mixes the colours the way the console's own video output does (measured
  from a reference emulator): a little less saturated, blue a little
  weaker, greys and white unchanged. Straight RGB shows each level
  as it is, as in 2.6. The defaults are RTG Console and AGA Straight
  RGB. On AGA, Console is rounded to the AGA's 12-bit colours, and no
  two PC Engine colours end up the same. A new choice applies at the
  next Power ON or Continue; Save Prefs keeps both.
- RTG: sprites are drawn faster. The busiest games need about a fifth
  less time for the RTG picture (Blazing Lazers, Out Run). The
  pictures are the same.
- Exit, Project > Quit and the main window's close gadget ask "Are
  you sure to Quit?" first (Yes / No), on every menu. No goes back to
  the menu, with the game still there for Continue. ONEGAME quits
  without asking.
- Big RTG menu: full-size close and depth gadgets in the title bars,
  no depth gadget on its windows (alone on its screen, it did
  nothing), and the About lines and title panel centred.
- Insert: a file that is not a HuCard (an .lha archive, say) gives
  "Invalid Cartridge!" instead of being run as one.
- The menu's ROM line shows the card's real size (Soldier Blade
  512Kb, where it said 1024Kb).

## New in 2.6

- Sound, HuCards: with five or six channels playing, the quietest are
  mixed together onto one Amiga voice (the shared voice). Since 2.4
  that voice played 16 cents flat against the other three, which
  sounded sour, like distortion on one side. It is in tune now, and it
  no longer skips two samples now and then.
- Sound menu: "Centred in both speakers", ticked by default. A
  HuCard's centred channel also plays on a free voice on the other
  side, so it is heard in the middle. Not ticked: one speaker only, as
  in 2.5.1. Save Prefs keeps it.
- Sound, HuCards: channels keep their side and their voice more
  steadily, pitches are rounded to the nearest step, and the LFO
  (vibrato) is played, its deepest settings reaching the lowest notes
  as on the PC Engine.
- The Full channel mix for HuCards is gone (the Sound menu choice and
  the SOUNDMIX word, which is now ignored): HuCards play on Paula's
  voices. CD games still play through the mix, which now goes silent
  at the sound chip's quietest setting.
- RTG menu: on a 1920x1080 Picasso96 mode (else 1280x720) the menu
  opens at that size, with a large font and redrawn pictures. Without
  those modes it opens at double height as before. The line
  Menu = Classic in a text file AmiPCEngine.config in the drawer gives
  the old menu. The game picture is unchanged.
- Blended scanlines: the darker lines are rounded down, as in the
  other emulators, so they are a shade darker.

## New in 2.5.1

- AGA: on an NTSC screen with a CD32 pad, the lower part of the
  picture could be drawn from the wrong memory, with streaks past
  its edges (Soldier Blade from the cloud descent on). The new
  picture's display settings were still being written while the
  copper was reading them. They are now worked out ahead and put in
  place first thing in the frame.
- A file that is not a HuCard (a text file, say) picked as a HuCard
  no longer ends the emulator or upsets a network share: a file
  smaller than one 8 KB bank gets "Invalid Cartridge!", and a short
  ROM with a copier header no longer overruns its buffer.

## New in 2.5

- cdshrink, in the new PC Tools drawer: a Python script for a PC, Mac
  or Linux that makes a small copy of a CD game without the CD music.
  Data tracks stay whole and every track keeps its place on the disc,
  so the game finds its data as before; sound effects and ADPCM
  speech stay. Gate of Thunder goes from 533 MB to 26 MB and loads in
  seconds. The copy keeps the cue's name, so it shares the game's save
  file. cdshrink.txt says how to use it.
- Six-button pad (Avenue Pad 6): a CD32 pad is one for games made for
  it (Street Fighter II', Art of Fighting), with green, yellow and the
  shoulders as III to VI, Play as Run, and both shoulders with Play
  back to the menu. The pad's buttons III-VI are on a second page that
  the game turns with each CLR pulse, as on the real pad. Other games
  misread a six-button pad, so it is chosen by how the game reads the
  pad: twice a frame (one pass per page) for six buttons, once for
  two. No switch to set, unlike the real pad's 2/6 switch.
- Joy-Control has four pad types: None, Joystick, CD32 pad and CD32
  (KTRL+). Joystick reads a third fire button as Run (it was Std
  Joypad), the 6-button types went into the CD32 ones. Saved settings
  carry over. As a two-button pad, a CD32 pad's left shoulder is now
  Select and its right shoulder Run (they were I and II), so a
  three-button Mega Drive pad on the Mega Multi adapter has Run on C.
- PadCheck, a small Amiga program in the drawer: it reads the joystick
  ports as the emulator does in a game, shows what each pad sends, and
  says which Joy-Control setting to use. Other pad testers go through
  the OS and show USB pads, which the emulator can't read in a game.
- PadTest6.pce, a second pad test HuCard that reads the pad as a
  six-button game does; PadTest.pce reads it as other games do.
- CD music On/Off: a "CD music" tick in the Sound menu, kept by Save
  Prefs. Off, a CD game's music is not loaded: it stays silent and
  takes no Fast RAM (about half the BIN's size), for machines short of
  RAM. The disc is still read through once; for a quick load use
  cdshrink. From the next Insert.
- CD music: a track started without an end position plays to the end
  of its POSTGAP too, as the gap is part of the track on a disc. Small
  copies made by cdshrink keep their tracks' full length this way.
- A game can change the dot clock (VCE) and the VDC's horizontal timing
  within a frame. Art of Fighting's far view runs the fight at 7 MHz
  under a 5 MHz status bar: that part is now drawn 3/4 as wide at its
  own place, as on a TV, and the picture no longer jumps. This fixes
  the junk at the right of its status bar (2.4 known issue).
- Known issue: Art of Fighting's zoom between the near and far views is
  still jerky.
- Known issue: a file that is not a HuCard (a text file, say) picked
  as a HuCard can end the emulator and upset a network share (fixed
  in 2.5.1).

## New in 2.4

- Arcade Card (beta): CD games get an Arcade Card, as in the Mesen
  emulator: 2 MB of RAM, four ports through banks $40 to $43 and the
  registers at $1A00, the shift register and the card's ID. Art of
  Fighting (Ryuuko no Ken) and Strider Hiryuu play on a PiStorm A1200;
  Power ON starts the card again from empty. A CD game takes 2 MB
  more Fast RAM.
- Two players: with a pad set on both ports in Joy-Control, the game
  sees a multitap (TurboTap) with two pads. Port 2 is player 1 (with
  the keyboard), port 1 is player 2; the other three sockets are
  empty. With port 1 on None it is one pad, as before. Bomberman '94
  plays with two people on an A1200.
- Sound, Original stereo: with five or six channels playing, the
  loudest three keep a voice each and the others are mixed in
  software onto the fourth voice, so no note goes missing. Before,
  the quietest waited.
- The window title shows the build number.
- Known issue: Art of Fighting's story mode can show a few columns of
  junk at the top right of the status bar.
- Known issue: Art of Fighting's zoom between the near and far views is
  jerky.

## New in 2.3

- Sound: a Sound menu in the launcher, kept by Save Prefs, with two
  ways to play the PC Engine's six sound channels:
  - Original stereo (the default): the channels share Paula's four
    voices, as before, but a new note now wins a voice from one that
    has been held for a while. In Blazing Lazers' first stage the
    harmony line loses 7% of its notes instead of 57%.
  - Full channel mix: all six channels through a software mix, on AGA
    and RTG, as CD games already play. Each note's wave is averaged
    over the length of a sample, so high notes no longer alias; the
    level is set automatically, with a soft limiter on the loudest
    peaks and no DC offset. The ToolType or Shell word SOUNDMIX starts
    with it ticked.
- A Tone menu, kept by Save Prefs too: Bright (unfiltered), Soft (a
  treble cut at 4.5 kHz on the Full channel mix, the default) and
  Warm (the Amiga's own audio filter, the one tied to the power
  light, for either way of playing). Soft on Original stereo sounds
  as Bright.
- CD games: ADPCM speech is louder, at the balance Mesen gives it
  against the music.
- AGA: the Screen setting works again, so a game can be played on a
  PAL screen (50 Hz, 5/6 speed) on a TV or monitor that won't take
  60 Hz. NTSC stays the default. Since 2.0 the AGA screen was always
  NTSC.
- PLAINNTSC (ToolType or Shell word): on a PAL Amiga, the NTSC screen
  uses the chipset's own NTSC frame again, as 2.1 did (0.9% slow).
  For displays and emulators that show a black screen with 2.2's
  programmed frame; WinUAE showed black until its NTSC box was ticked.
- The AmiPCEngine drawer opens with its icons laid out: AGA and RTG,
  then Saves and Homebrew, then ReadMe.txt and CHANGES.txt, which now
  have icons of their own (they open in MultiView).
- Pad test: PadTest.pce in the Homebrew drawer, a small HuCard of our
  own. One line for each PC Engine button, with the CD32 pad and
  joystick buttons that drive it and a box that turns green while the
  game sees the button held. It reads the pad port as a game does, so
  it tests the whole path from the Amiga port to the PC Engine pad.
- CD32 pads: the read waits longer for the pad to latch its buttons,
  about 0.3 ms instead of 0.05 ms. With the shorter wait a KTRL CD32
  pad's green, yellow and Play buttons could flicker.
- CD games: each disc has its own save file in the Saves drawer,
  named after its .cue (2.2 kept one shared file for all CD games).
  A disc without a file of its own starts from 2.2's shared
  "CD-ROM System" file, so saves made with 2.2 carry over.

## New in 2.2

- CD-ROM games (beta). CD-ROM and Super CD-ROM games load from a CUE
  sheet with BIN or ISO files: pick the .cue with Insert, or give it
  on the command line or to a launcher. They run on System Card 3.0
  (syscard3.pce or cd_bios.rom next to the .cue or in the
  AmiPCEngine drawer; a US card dump is turned round on loading).
  The disc is read into RAM before the game starts, each file once
  from start to end: Gradius II (a 520 MB BIN) takes about 40
  seconds over a network share on an A1200 with a PiStorm. BIN files
  that keep 2048-byte data and 2352-byte audio sectors in one file
  (chdman) work. The menu shows the .cue's name while the disc loads.
- CD music and ADPCM speech play: a CD game sends all its sound,
  the PSG too, through a software mix, on AGA and RTG. The ToolType
  or Shell word CDMUSIC=<percent> sets the music level against the
  rest (0 to 400, default 200). ADPCM speech was checked against
  Mesen: Gate of Thunder's three speech clips match it sample for
  sample. All CD games share one save file, as the CD unit's backup
  RAM does on the console. Arcade Card games are not supported.
- Speed: on a PAL Amiga, games now run at the PC Engine's own rate.
  The NTSC screen there was the chipset's NTSC frame on the PAL
  crystal, 59.28 frames a second against the PC Engine's 59.83, so
  every game, its music and its speech ran 0.9% slow (since 1.0). It
  now runs a programmed frame of 262 lines, 59.90 frames a second.
  An NTSC Amiga was already right and is unchanged.
- Launchers: a game on the command line or in a project icon, with
  AGA, RTG, ONEGAME (leaving the game quits the program), MENU and
  PROFILE=, and return codes for scripts and launchers such as
  Lupa.
- Pads: a KTRL CD32+ pad type, for CD32 pads and adapters that want
  the pad clocked the other way round (the KTRL CD32+, the Mega
  Multi adapter in CD32 mode).
- Without AGA (an A500 or A2000 with a PiStorm, for example) the
  program runs on RTG instead of stopping with "AGA required".

## New in 2.1

- RTG: a choice of screen mode for play. The menu's Display gadget
  shows the mode in use; Pick mode... opens a screen mode requester
  with the 16-bit Picasso96 modes, and Automatic goes back to the
  automatic choice (960x540, then 640x480, then the smallest mode
  that fits). Kept by Save Prefs. The ToolType or Shell word
  RTGMODE=AUTO, RTGMODE=800x600 or RTGMODE=<mode ID in hex> does the
  same. A mode that can't be opened falls back to the automatic
  choice.
- Sound: a sampled (DDA) channel that starts again no longer plays
  a stale level from before, and a gap between samples fades to
  the middle level. Blazing Lazers' drums are clean.
- AGA: the hardware scroll values go to the copper list as
  longwords, a little less work each frame.
- Known: R-Type on AGA shows thin dark streaks under some enemies
  in places (2.0 too). They don't affect play.

## New in 2.0

- Two programs in the drawer: AGA and RTG (the same program with the
  ToolType RTG; the menu opens on the RTG screen, no 15 kHz screen is
  needed). Up to 1.4 they were AmiPCEngine and AmiPCEngine RTG.
  Unpacking over 1.4 leaves the old icons: delete them by hand, and
  use the new name in Shell scripts and game launchers. The Debug
  versions are no longer in the archive; they are available on
  request.
- AGA now shows the PC Engine's own colours. The picture is drawn as
  on RTG (every sprite palette, the full width) and copied into an
  8-plane AGA screen; only the parts that changed are copied, and
  scrolling is done by the hardware, with a fixed status bar (as in
  Parodius Da!) scrolled apart from the stage. It needs a fast
  machine: an A1200 with a PiStorm, a fast 68060 or similar. 68030
  and 68020 machines are no longer supported.
- Sound: a sampled (DDA) channel that a game switches off for a
  moment keeps its Amiga voice. Blazing Lazers' drums no longer click
  and cut into a harmony part on every beat.
- The simpler AGA picture of 1.4, still used when memory runs short:
  sprites no longer leave a ghost where they moved, fewer go missing
  (R-Type), and Street Fighter II' fights are drawn on a real A1200.
- New launcher: Screen (NTSC / PAL, on RTG) and Scanlines are gadgets
  in the window, kept by Save Prefs, and Display shows AGA or RTG.
  Each port has its own pad type (None, Joystick, CD32 Joypad, Std
  Joypad), and both ports are read. On OS 3.5 and later the settings
  open a list to pick from. The backup RAM state is shown (no save
  file yet, found, loaded, game saved). Juan's gadgets and menu items
  that did nothing are gone.

## New in 1.4

- Controls answer a frame sooner. Each emulated frame now starts at the
  PC Engine's vertical blank, so the game reads the pad first and the
  picture it draws is shown one frame (20 ms) earlier. Measured: the
  first changed picture after a press came one frame sooner in R-Type,
  Parodius Da! and Soldier Blade.
- RTG screen: each frame starts as late as is safe and the pad is read
  again just before it, a further 11 to 14 ms on an A1200 with a
  PiStorm.
- AGA screen: Parodius Da! no longer slows to about 17 frames a second
  after a bell's screen flash; tiles a game rewrites unchanged are not
  redrawn, which makes some games faster (Meteor Blaster DX, Gomola
  Speed).
- Sound: with the PAL screen setting, DDA samples keep time better, so
  they are trimmed less often (a small timing error fixed).

## New in 1.3

- More games run or look right: TaleSpin, Cyber Cross, Lode Runner:
  Lost Labyrinth, Momotarou Densetsu Gaiden and Momotarou Densetsu II,
  Power Tennis, Bikkuriman World, Benkei Gaiden and Dragon Egg! (see
  "Games that now work" below).
- Sprites are shown one frame after the game sets them, as on the
  console, so they keep in step with a scrolling background (Power
  Tennis's net no longer shows a black block when the camera moves).
- Sound: a channel keeps its Amiga voice longer, so a sound jumps
  between the left and right speakers less often.

## New in 1.2

- Backup RAM saves: a game's saves (high scores, progress) are kept in
  a Saves drawer next to the emulator, one 8 KB file per game, written
  when you go back to the menu and only if the game changed something.
- More games run or look right, from a test of every HuCard in a full
  library against Mesen: Order of the Griffon, Coryoon, Cyber Core,
  Download, Tricky Kick, Chew Man Fu, Battle Royale, Maniac Puroresu,
  Night Creatures, Psychosis, Energy, Deep Blue Kaitei Shinwa, Ganbare
  Golf Boys, Rock-On, World Circuit, Andre Panza Kick Boxing and
  Fighting Run (see "Games that now work" below).

## New in 1.1

- Street Fighter II' Champion Edition runs (its 2.5 MB mapper), and
  Populous (the 32 KB of RAM on its card).
- The Legendary Axe, Magical Chase, The Great Fumo Binning, Special
  Ninja Squad, Dungeon Explorer's panel and Parasol Stars run or look
  right, after CPU and VDC fixes (see "Games that now work" below).
- AGA: colour 0 follows the raster (HuZERO's road, Tongueman's Logic's
  gradient), and sprites go behind the background on frames where they
  all ask for it (Parasol Stars' title). No loss of speed on an A1200
  with a PiStorm.
- RTG: scanlines Blended light and Blended strong.

## Sound

- All six PSG channels are played, on the Amiga's four voices: the four
  loudest at each frame. v0.5 gave one fixed square wave to channels
  0-3 with frequency and volume only.
- Each channel plays the game's own 32-step waveform at its real pitch,
  with its volume and left/right balance (the Amiga's voices are hard
  left or right, so a centred channel comes out of one side).
- Noise on channels 5 and 6 (drums, explosions), at the game's noise
  rate.
- DDA samples (voices and drums in Soldier Blade, Parodius Da!, Bonk's
  Revenge, Air Zonk, Blazing Lazers and others) are captured as the game
  writes them and played a frame or two later. Games that write one
  sample per timer tick are captured by tick, which is much cleaner. A
  sample stream keeps its voice until it has played out, so music no
  longer cuts it short.
- Below full speed DDA samples are stretched (up to 1.5x) instead of
  breaking up.
- Limits: no LFO, no tones above about 14 kHz, quietest channels
  dropped when five or six play.

## Picture on the Amiga's own (AGA) output

- Games wider than 256 pixels (R-Type: 320 on the title, 336 in play)
  get up to 288 pixels, with the rest cut evenly from both sides.
- Sprite colours no longer overwrite background palette 15 (R-Type's
  status bar was solid blue and orange). Colour 0 shows in every
  palette.
- Colour 0 changes line by line where a game changes it (HuZERO's road,
  Tongueman's Logic's gradient). The borders go black on those frames.
- Sprites go behind the background in a frame where every visible
  sprite asks for that (Parasol Stars' clouds on the title). All
  sprites share one priority for the frame, so a mix stays in front.
- Sprites a game parks off-screen (Y beyond line 512) are no longer
  wrapped onto the screen (copies and garbled columns in Beer Girl
  Stadium and Bug Hunt).
- UWOL: the junk along the bottom is gone (the picture height follows
  the VDC).
- NTSC picture centred: it sat 19 lines low and the bottom rows (score
  and lives) fell off the screen.
- The screen starts in NTSC (60 Hz) unless saved prefs say PAL.

## RTG display (new)

- A Picasso96 screen, on with the ToolType RTG (the "AmiPCEngine RTG"
  icon) or the CLI word RTG. The frame is built in fast RAM and only
  the changed lines are copied to the screen at each Amiga vertical
  blank, so there is no drawing to chip RAM and no bitplane, copper or
  sprite DMA while a game runs.
- All 16 sprite palettes, the full width of the picture, sprite
  priority, mid-frame palette changes (striped logos).
- 960x540 is chosen first (an exact 2x of 1080p), then 640x480. 8-bit
  menu screen at double height so the menu fills the screen.
- Optional scanlines at 2x or more: every other row darkened by 25, 50
  or 75%, or blended from the lines above and below at three strengths
  (light, normal, strong). ToolType or Shell word
  `SCANLINES=OFF|25|50|75|BLENDLIGHT|BLEND|BLENDSTRONG`, or Options > RTG
  scanlines in the menu; kept by Save Prefs.
- Without Picasso96, a suitable mode or the memory, it falls back to the
  AGA screen.

## Speed

- The HuC6280 now gets its real 455 cycles per scan line (v0.5 gave it
  340, 75% of real speed), so games written in HuC, such as HuCNoid,
  no longer run at about half speed.
- Juan's debugger is no longer built in (it checked every emulated
  instruction), loops where a game polls or waits are fast-forwarded
  with the same result, and a few inner loops are cheaper. About 75%
  faster overall on a 68030/50 in WinUAE, up to 2-3 times in R-Type,
  Soldier Blade and PCE Invaders.
- On an A1200 with a PiStorm, with the RTG screen, all five test games
  ran at full speed.

## Games that now work or work better

- 1.3: a game that polls the vblank flag with its interrupt on sees it
  (Cyber Cross's title, Lode Runner: Lost Labyrinth's fade-in); LDA
  (zp) through a pointer into the I/O page reads the I/O port (TaleSpin);
  TST reads a ROM table, not the bank's write side (Momotarou Densetsu
  Gaiden and II's menu text); the vblank comes part way into a line that
  also has a raster interrupt (Power Tennis, Benkei Gaiden, Dragon Egg!);
  ROM mapped into the first 8 KB slot is read as ROM, not as I/O
  (Bikkuriman World).
- HuC6280 timer and its interrupt (v0.5 had none).
- Block transfers (TII, TDD, TIN, TIA, TAI) cross memory pages and
  reach the I/O page correctly. This fixed the text colours in
  Nantettatte Engine and Reflectron, the leftovers over Meteor Blaster
  DX's title, and Atlantean's black screen.
- Backup RAM is formatted at power on, so Atlantean gets past "failed to
  create high score file".
- CSL (slow clock) is honoured, so Soldier Blade's intro and attract
  mode run.
- Games that set the sprite and background enable bits at raster splits
  (R-Type) show their sprites.
- Parodius Da! plays on an NTSC screen at the right speed (on PAL every
  game runs at 5/6 speed).
- The vertical blank interrupt comes right after the last picture line,
  as on the console, not at a fixed line: Atlantean's raster effects no
  longer miss every other frame (the bottom of the screen jittered).
- An interrupt raised while another one is being handled is taken when
  that handler returns, not at the next line: Parodius Da!'s power meter
  no longer bounces by a line.
- Background rows follow a game that changes only the low byte of the
  horizontal scroll on every line: HuZERO's track curves as it should.
- TSB, TRB, TST and the read-modify-write instructions reach the VDC and
  the other I/O ports, with the flags the CPU really sets: Parasol
  Stars' title graphics are no longer scrambled.
- Video memory writes past the last word are lost, as on the console,
  and no longer wrap round to the start: HuZERO's road is no longer
  scrambled in play.
- 384 KB cards are mapped as the console maps them (the last 128 KB at
  banks $40-$7F): Parasol Stars runs on RTG and its enemies show on AGA.
  Other cards mirror across all the banks.
- AGA: a game changing its map size no longer leaves stale tiles on
  screen (Parasol Stars' levels).
- Street Fighter II' Champion Edition: the 2.5 MB mapper. The card needs
  2.5 MB of Fast RAM.
- Populous: the 32 KB of RAM on its card.
- The VDC's VRAM-to-VRAM DMA, its end interrupt and the end-of-SAT
  interrupt: The Legendary Axe and Magical Chase start.
- The CPU's T flag (SET): The Legendary Axe's map was missing every
  other column.
- The CPU's decimal mode, used for scores and timers.
- A raster interrupt on the vblank line and the vblank are two
  interrupts, not one: The Great Fumo Binning gets past its title.
- VRAM reads go through the VDC's read-ahead buffer: Special Ninja
  Squad's logo unpacks properly.
- Scroll writes just after a line starts count for the line before:
  Dungeon Explorer's status panel sits where it should.
- The stack wraps inside its page, as on the CPU: Tricky Kick and
  Coryoon start.
- An interrupt waiting when the game clears the I flag is taken one
  instruction later, as on the CPU: Order of the Griffon starts.
- The I/O page's data buffer: the unused bits of the I/O ports read
  back the last byte written there, as on the console. Download and
  Cyber Core start.
- With background and sprites both off, the screen shows the colour the
  console shows: Chew Man Fu's green screen is gone.
- The stack pointer at power on is set as the console sets it, so games
  that never set it themselves no longer crash at the first interrupt:
  Psychosis (Paranoia), Energy, Night Creatures, Deep Blue Kaitei
  Shinwa, Ganbare Golf Boys.
- The timer counter reads $7F just before it runs out from 0: Battle
  Royale gets past its title.
- Long block transfers take their real time, up to several frames,
  instead of one line: Maniac Puroresu starts.
- A palette colour written one byte at a time changes at once: World
  Circuit's backdrop.
- RTG: the picture is placed by the display start alone, not moved by
  the sync width, so it no longer sits off to one side in some games.
- The video chip's ports are reached whatever memory bank the game has
  paged in.
- RTG: sprites in the video chip's 2-plane mode are drawn (Fighting
  Run's portraits).

## Controllers

- Joystick mode: fire 2 was read from the wrong pin and held Right
  down, so the bat drifted right in HuCNoid. Fixed.
- CD32 pad: the d-pad and buttons were swapped. Fixed. Play is now Run
  (most CD32 adapters send Start as Play); both shoulder buttons
  together go back to the menu.

## Stability

- Games with many scroll changes in a frame (HuZERO) overran the copper
  list and corrupted memory (Software Failure 8100 0005). Fixed.
- A sprite in the bottom-right corner of the wider picture wrote past
  the emulator's tables, which could crash the Amiga later (8000 0004
  after R-Type). Fixed.
- Cleaner failures: if the RTG menu screen or the play screen cannot be
  opened the program falls back or says so in the menu.

## Menu and package

- The Insert requester opens on the Homebrew drawer next to the program
  (v0.5 used a "Cartridges" drawer).
- The version is right in the window title, the About box (which now
  also credits z00p's versions) and the `$VER` string, which still said
  v0.3. The Help Page lists the CD32 pad and joystick buttons as they
  work now.
- A PC Engine icon, an AGA and an RTG icon, a ReadMe with the keys and
  limits, and a legend for the optional debug rows.

## Build

- Assembles with vasm (Devpac-compatible mode), no code change needed.
  Debug and test code sits behind assembly switches, off by default.