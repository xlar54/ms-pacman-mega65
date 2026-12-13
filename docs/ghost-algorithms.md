# Ghost algorithms

The native implementation follows the [annotated Ms. Pac-Man arcade disassembly](https://github.com/BleuLlama/GameDocs/blob/master/disassemble/mspac.asm), especially routines $2730–$2966, $2A23, $0E36 and the Ms. Pac-Man patches at $9561 and $95C3.

* Blinky targets the player. Pinky targets four tiles ahead. Inky doubles the vector from Blinky to a point two tiles ahead of the player. Sue chases outside an eight-tile radius and retreats inside it. Pinky and Inky retain the upward-facing coordinate overflow.
* Turns minimize squared distance, exclude reversing, and resolve ties up, left, down, right. Decisions are planned one tile ahead. Scheduled reversals and energizers override the planned turn at a tile boundary.
* The opening phase uses Ms. Pac-Man's random per-maze destinations for Blinky and Pinky. The first two timed reversals switch to chase; there is no repeated generic Pac-Man scatter cycle. The mode clock pauses during frightened time.
* Frightened routing uses the arcade's 13-bit `5*n+1` recurrence and clockwise fallback from a random direction. Random state resets at each life/board.
* House release uses personal pellet counts, the post-death global counters (7/17/32), and the four-second or three-second inactivity timeout. Blinky's two late-board acceleration thresholds follow the level tables and wait for Sue's release.
* Held ghosts bounce vertically through an eight-pixel range, reversing their eye direction at the endpoints, as in arcade routines $0C9D/$0D08/$0DA0. The visual offset does not change logical corridor coordinates or release counters. Native bounce speed is 30 pixels per second, normalized across PAL and NTSC.
* Returning eyes use distance-based steering toward the house entrance, descend inside, and regenerate. Every connected native maze cell is tested for a successful return.

The selected player speed remains 33 pixels per second. Ordinary ghosts use 15/16 of that pace; Blinky's accelerated stages use 16/16 and 17/16. These are native speed ratios, not the original arcade speed-bit patterns.

The native 32-by-24 maze geometry differs from the arcade tile grid. Opening randomness uses CIA timer entropy instead of the Z80 refresh register; frightened direction lookup uses a fixed native packed table instead of arcade ROM bytes. Consequently the decision rules follow the arcade, but individual paths and random sequences will not reproduce an arcade recording frame for frame.

`tests/test_arcade_ghosts.py` executes the assembled routines against independent target calculations, distance/tie cases, random recurrence, mode clocks, pen counters, look-ahead/reversal behavior, acceleration budgets and movement through all four mazes. Returning-eye coverage is in `tests/test_returns_fruit.py`. The current changes have not yet been played in an emulator.
