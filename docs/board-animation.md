# Pen movement and maze clear

The [Midway operating manual](https://www.arcade-museum.com/manuals-videogames/M/MsPac-Man.pdf), printed page 17, states that eating the final dot stops movement, flashes the maze, and brings up the next maze. It does not specify the flash count or pen animation limits.

Those details come from the [annotated arcade disassembly](https://github.com/BleuLlama/GameDocs/blob/master/disassemble/mspac.asm):

* $0C9D, $0D08 and $0DA0 reverse waiting ghosts' vertical direction at Y=$78 and $80: an eight-pixel excursion. Sideways travel belongs to lining up with the door when leaving, rather than the waiting bounce.
* $09D8 schedules timer $54: twenty tenths of a second with movement frozen. $09E8 through $0A0C then alternate the maze colour task eight times, each with timer $42 (two tenths), giving four white flashes over 1.6 seconds. Ghosts disappear when flashing begins; Ms. Pac-Man remains with her mouth closed.

`src/board-animation.asm` implements the visual bounce separately from logical movement and normalizes both animations to a virtual 60 Hz clock. The last dot prevents further ghost movement or collision processing that frame. Maze colours are saved and restored, fruit is hidden for flashing, and the existing stage/intermission transition runs afterward.

`python tests/test_board_animation.py` checks the assembled bounce bounds, direction changes, projection, immediate movement stop, and the full palette/timing sequence at 50 and 60 Hz. The current animations have not yet been visually checked in an emulator.

The pen overlay is shifted four pixels right so its outer walls and striped door share the maze midpoint. Ghosts leaving the house move horizontally to logical column 15 before rising through the door. House sprites receive a four-pixel horizontal offset to match the doorway between logical columns 15 and 16; that offset blends away along the approach above the door. Returning eyes use the same alignment in reverse. `tests/test_pen_center.py` checks the artwork and projected positions, and the arcade movement test verifies every held ghost uses the central exit in all four mazes.
