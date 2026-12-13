# Frightened ghost timing

The timing in `src/power.asm` follows the normal-difficulty tables and routines in
[BleuLlama's annotated Ms. Pac-Man disassembly](https://github.com/BleuLlama/GameDocs/blob/master/disassemble/mspac.asm).

| Level | Total edible time (seconds, including flashing) |
| --- | --- |
| 1 | 6 |
| 2 | 5 |
| 3 | 4 |
| 4 | 3 |
| 5 | 2 |
| 6 | 5 |
| 7–8 | 2 |
| 9 | 1 |
| 10 | 5 |
| 11 | 2 |
| 12–13 | 1 |
| 14 | 3 |
| 15–16 | 1 |
| 17 | 0 |
| 18 | 1 |
| 19 onward | 0 |

The normal difficulty sequence is at $0068. Each six-byte entry at $0796
selects a 16-bit timer from $0861. The core loop at $08EB calls $1017 twice
per frame; $1376 decrements the timer each call, giving 120 ticks per second.
The arcade's one-tick entry is treated as zero edible time here.

The color routine at $0AC3 toggles blue/white every 14 video frames only when
the remaining timer is below $0100 (256 ticks, about 2.13 seconds). The phase
counter resets on a new pellet ($1A70) and continues during the solid blue
period. There is no independent fixed five-flash timer: one-second periods
produce three white flashes, longer periods produce five. The exact first
white frame depends on the phase of the 14-frame counter. Solid blue lasts
until the first eligible color update, rather than for a separately specified
whole number of seconds.

A virtual 60 Hz clock preserves the duration and cadence at both PAL and NTSC
refresh rates. PAL displays changes on the nearest available frame. Ghosts
remain edible during white flashes. Zero-duration pellets still trigger a
direction reversal.

Validation: `build.bat`, then `python tests/test_power.py`. The latter executes
the assembled timing routines in a small CPU interpreter and checks every
defined level at 50 and 60 Hz, timer expiry and pellet restart. This checks the
timing routines, not emulator gameplay or full frame-for-frame arcade behavior.

## Initial movement speed

Movement runs on a 33 Hz clock, a 10% increase over the user's half-speed pacing.
The normal player rate is 33 pixels per second on clear paths;
normal ghosts average 30.9375 and frightened ghosts 20.625. Dot consumption pauses
the player for one movement frame; energizers pause her for three. These rates
are 55% of the arcade's nominal 60 Hz rates. Frightened duration and flashing
continue to use their independent 60 Hz clock.
The first-level speed reference is
[Jamey Pittman's arcade speed analysis](https://www.classicarcadegaming.com/forums/index.php?topic=3142.30).

Run `python tests/test_speed.py` after building to execute the assembled movement
scheduler and verify these rates at 50 and 60 Hz, along with the frightened timer
checks. Movement calls are counted at the scheduler boundary; this does not test
maze navigation or gameplay. Later-level speed progression, frightened player
acceleration, tunnel speed and cornering remain native adaptations.

## Eating a ghost

The arcade routine at $1235 replaces the eaten ghost with a point sprite,
sets its color to $18, hides Ms. Pac-Man and schedules task $4A (ten tenths
of a second). The native version displays compact cyan point sprites in the
same position as the eaten ghost, hides both player layers and pauses gameplay
for one second. This freezes the frightened countdown and fruit movement too.
The award sequence is 200, 400, 800, 1600 per energizer; another energizer resets
it to 200. Generated score sprites reuse unused actor frames 28 through 31.
After the pause, the eaten ghost remains as eyes at its current position and
travels back to the pen. It regenerates inside, then exits as a normal ghost.

`python tests/test_ghost_score.py` executes the assembled award and pause routines,
with hardware drawing and video waits replaced by test hooks. It checks the four
awards, sprite selection, color, player hiding, pause length, restoration and
unchanged frightened countdown at both refresh rates. Visual emulator playback
has not been verified.

The point-display pause also plays a rising SID triangle sweep, approximately
180 to 1800 Hz over 0.4 seconds, starting immediately when the score appears.
Other gameplay voices are silenced during the pause, and normal sound resumes
on the next gameplay frame. This is a synthesized SID adaptation of the ghost-eaten
warp, with its own 60 Hz clock for PAL and NTSC; it does not emulate the arcade's
Namco WSG waveform hardware. The original effect is listed in
[Bandai Namco's arcade sound-effect soundtrack](https://gamemusic.bn-ent.net/release/691/).
The score tests check the assembled SID register writes, upward sweep, duration,
silencing and repeated playback for all four awards. Emulator audio has not been
auditioned.

## Fruit and returning eyes

Fruit artwork is projected three pixels left of the authored route anchor, for
both sprite layers. Pickup tests use the actual rendered position, including
this offset and the vertical bob.
Fruit selection uses the seven arcade values: 100, 200, 500, 700, 1000, 2000,
and 5000. The old eighth random bonus is no longer selected.

The arcade fruit handler at $8818 replaces the fruit with its score sprite.
The task at $19C4 ($54, twenty tenths of a second) clears the display after
about two seconds while gameplay continues. At the user's request, this remake
pauses for the first second, then leaves the white score visible for one more
second during play. This extra pause is a deliberate customization.

The [official operating manual](https://www.arcade-museum.com/manuals-videogames/M/MsPac-Man.pdf)
describes eaten ghosts losing their bodies and returning to the house as eyes.
Squared-distance steering guides eyes back through corridor links toward the
house entrance. All connected cells in all four native mazes are checked. Eyes enter the door and descend
into the house before regenerating. They cannot collide with the player during
the return trip; regenerated ghosts resume their normal colors and become
frightened again only after another energizer is eaten. Eye movement is two
pixels per native movement tick.

The game tile atlas, title atlas and actor atlas now share the already loaded bank-5 asset file to leave
room for routing and score graphics below bank-0 ROM. Extra sprite data occupies
$14C80 through $14F3F, below route RAM at $15000.

`python tests/test_returns_fruit.py` executes the assembled eyes routine from
every connected cell of every maze, checks entry and regeneration, verifies
non-colliding eyes, both fruit layers' projection, all seven stage selections,
fruit awards and the pause/display lifetime at both refresh rates. As with the
other checks, emulator visuals remain unverified.

## New-game opening music

The READY screen plays a two-voice SID arrangement of Ms. Pac-Man's opening
theme once per new game. The melody and bass notes come from $9695 and $96B6
in the annotated arcade disassembly. Note durations follow the decoder at $2D72
and frequency table at $3BB8. Both tracks last 252 nominal 60 Hz frames (4.2
seconds); the same duration is preserved at 50 Hz. The source score is checked
in as `src/assets/game/start-music.json` and converted at build time.

The game holds movement and its timers during the jingle. Escape/Run-Stop can
still return to the title screen. After the complete score, voices are silenced
and the READY screen clears before gameplay starts. Losing a life, changing
players and clearing a board use the existing ready delay without replaying
the new-game tune.

The arrangement uses SID triangle and pulse voices, with approximate pitch
conversion from the arcade WSG chip to a nominal 1 MHz SID. It preserves the
arcade notes and rhythm rather than reproducing the exact WSG timbre.
`python tests/test_intro.py` executes the assembled playback and verifies both
voice streams, the duration at both refresh rates, READY hold, final silence and
restart behavior. Emulator audio has not been auditioned.

## Ms. Pac-Man death animation

Hostile collisions now play a stationary spin and disappearance before the life
is deducted. The existing bow and medium-open body sprites rotate together
through down, left, up and right, following the arcade-style sequence. Ghosts and
fruit remain visible during the collision hold, then disappear while she spins.
Maze movement, pickups and frightened timers stay frozen throughout.

Timing follows the arcade routines at $1291 through $1375: 120 ticks holding the
collision pose, 60 on the first spinning pose, nine steps of 15 ticks, 30 on the
last pose and 95 blank ticks. At 120 ticks per second the total is about 3.67
seconds, preserved for PAL and NTSC with display-frame rounding. The native
death sound now plays during the spin instead of after respawn. This reuses the
remake's player artwork; it is not a replacement of every sprite by an arcade ROM
pixel copy.

`python tests/test_death.py` executes the assembled collision/death transition
and checks all 11 spin steps, sprite hiding, timing, final-life handling and
two-player switching at both refresh rates. Visual emulator playback has not
been verified.

## Starting position, fruit sound and top-row status

Ms. Pac-Man now starts halfway between logical columns 15 and 16: column 16,
phase 4, facing left. This moves the initial pose four pixels right while keeping
movement and pellet checks on the same maze grid. The same position is used
after losing a life.

The top row retains the score at columns 3 through 12. A small Ms. Pac-Man icon
and reserve-life count appear at columns 15 and 17; reserves exclude the player
currently on the board. The current fruit icon is at column 25, followed by LV
and the level number. On random-fruit levels the icon appears when that level's
first fruit is selected and updates when another fruit is selected. Status
refreshes after scoring, life loss, level changes and player switches.

Fruit pickup now plays a distinct two-part descending pulse chirp during its
point-display pause. It lasts 0.4 seconds at both refresh rates, using the same
SID scheduling as the ghost warp but a separate pitch contour and waveform.
The other gameplay voices remain silent during the pause.

`python tests/test_hud_start.py` checks the starting coordinates, life count,
levels through 255 and separation from the score. Fruit tests also check the
new sound's register activity and duration. Emulator visuals/audio remain
unverified.

## Ghost height, fruit removal and energizer blinking

All ghost projections, including returning eyes, are shifted down one pixel.
Player and fruit projections retain their own offsets.

Fruit pickup hides hardware sprite layers 5 and 6 as soon as the hit is detected,
before score/HUD updates. The pickup display then reuses sprite 5 for the point
value, so the moving fruit artwork is removed before the pause begins.

The official manual calls the four energizers flashing dots. Arcade routine
$0C0D toggles them every ten 60 Hz video frames; Ms. Pac-Man's $9524 routine
applies the visibility change to all four. The remake uses the same nominal
cadence with PAL scaling: about one sixth of a second per visible/hidden phase.
Palette slot 18 is reserved for the energizer glyph so blinking cannot affect
the normal dots, text, actors or maze. Blinking does not alter route/pickup data;
an invisible energizer remains edible and an eaten one stays removed.

`python tests/test_pellets_alignment.py` checks ghost projections in all four
directions and the blink cadence and palette isolation at 50/60 Hz. Fruit tests
check that both layers hide before the score update.

## Energizer audio

Power pellets now start a dedicated looping frightened warble on SID voice 2,
while dot chomps remain audible on voice 1. The frightened effect replaces the
ordinary roaming siren on its voice and the ordinary siren resumes afterward.
Ghost/fruit pickup sounds temporarily take priority during their pauses.

The pitch contour follows arcade effect $3B68 (`24 00 06 08 02 00 0A 00`) and
driver $2E29: add 6 to an eight-bit pitch each 60 Hz tick, reset the sweep every
8 ticks and raise its baseline by 2. A SID triangle approximates the WSG tone.
PAL uses a fractional 60 Hz clock. The effect resets on each energizer, stops
when frightened time expires and stays off on levels with no edible period.
This replaces the previous pitch offset applied to the ordinary roaming sound.

`python tests/test_power_sound.py` checks the assembled pitch contour, looping,
simultaneous chomp voice, six-second expiry, reset and zero-duration behavior at
both refresh rates. Emulator audio has not been auditioned.

## Pixel collision and fruit pickup rendering

Ghost contact now uses cached rendered sprite positions, including movement
between logical cells, rather than requiring identical logical tile coordinates.
The contact bounds are seven pixels either side on each axis, allowing slight visible overlap before contact. Returning eyes and
waiting ghosts retain their collision exclusions. Full 16-bit X subtraction
handles both the 255/256 boundary and objects more than 255 pixels apart.
Fruit uses the same overlap test against its actual rendered, bobbing position.

The fruit drawing routine also checks explicitly for the moving-fruit state
after pickup handling. Previously the score-display state was nonzero, allowing
the routine to redraw the fruit over the point sprite immediately after the
pause. Only the point sprite now remains until its timer expires.

`python tests/test_collision.py` exercises contact boundaries, the X high-bit
boundary, approaching hostile/edible ghosts in different tiles, and a complete
fruit draw/pickup/pause cycle to prevent the redraw regression. Emulator gameplay
has not been verified.
