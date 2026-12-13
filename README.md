# Ms. Pac-Man for MEGA65

## Play

Mount `target/ms-pacman.d81` as drive 8 in MEGA65 mode and type `BOOT` in BASIC65. Press **F1** to start. Use **joystick port 1**, cursor keys or WASD. **F3** switches between one player and alternating two players. **F5** changes the starting level. **Run/Stop** or **Escape** returns to the title; either key also skips a playing intermission.

The title and high-score table alternate every eight seconds. **Fire** or **F1** starts from either screen at the selected level. Qualifying scores get three-letter entry: move along the alphabet and press fire to pick each letter. The top five scores save to `HISCORES` on the writable game disk. See [high-score notes](docs/high-scores.md).

Each player earns **one extra life at 10,000 points**, once per game, matching the arcade's standard setting.


## Rebuild

- **Linux/macOS:** Use Python 3, 64tass 1.60.3243 and VICE's `c1541`. Run `./build.sh`. Use `TASS` and `C1541` to select the executables if they aren't on your PATH.
- **Windows:** Make Python 3 available on PATH and run `build.bat`. `64tass.exe` and `c1541.exe` are included, so nothing else needs installing. The build can be run from any working directory.

### Included tools

These Windows executables are third-party tools, both GPL-2.0. Source code, other platforms and newer versions are available from their projects:

- `c1541.exe`: the disk image tool from [VICE](https://vice-emu.sourceforge.io/), the Versatile Commodore Emulator.
- `64tass.exe`: [64tass](https://sourceforge.net/projects/tass64/), a 6502/65CE02/45GS02 cross assembler by Zsolt Kajtár (soci). It's a separate project, not part of VICE.
- The build regenerates the native assets and produces `target/ms-pacman.d81`. No local reference disk, original C64 program, ROM, emulator capture or Python package is needed to rebuild.

## Test-build scope

Frightened mode uses the arcade's normal-difficulty level timers and warning
threshold, with a virtual 60 Hz clock for PAL and NTSC. See
[arcade timing notes](docs/arcade-timing.md) for durations, sources and validation.

This build uses the four original maze layouts and pellet maps, the authored bonus routes and graphics, arcade ghost targeting and turn selection, and the three original intermission animation sequences with SID events. Ghost targets, turn priorities, look-ahead decisions, frightened routing, reversal timing and house-release counters now follow the arcade algorithms. See [ghost algorithm notes](docs/ghost-algorithms.md) for sources, tests and native differences. Movement retains the user-selected speed. Ordinary gameplay sound effects work. 


