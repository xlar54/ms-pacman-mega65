# High scores and attract screens

The five highest six-digit scores are kept in descending order. A score must
exceed an existing row to enter the table; equal scores remain behind earlier
entries. Zero does not displace an empty row. In alternating two-player games,
each player's score is submitted when that player runs out of lives, before
control passes to the surviving player.

Qualifying scores open an A–Z alphabet with an animated Ms. Pac-Man cursor.
Joystick left/right or the equivalent keyboard controls move the cursor;
up/down also move backward/forward. Holding a direction repeats. Fire, Space
or Return selects one letter once the sprite reaches it. Three presses enter
three initials. Fire held from gameplay is ignored until released, and the
final selection cannot automatically launch another game.

The title and score table alternate every eight seconds at either 50 or 60 Hz.
Fire or F1 starts a new game from either screen using the selected level and
player count. F5 and F3 continue to change those options on both screens.

The table is saved as `HISCORES` on drive 8 using the template's `kfile` library
and loaded at startup. Missing or malformed files leave the empty table in
place. A failed write preserves the table in memory and the scores screen
displays `SCORES KEPT IN MEMORY ONLY`. A writable game disk is needed for scores
to survive a restart. Rebuilding the D81 produces a fresh disk image.

`tests/test_highscores.py` executes the assembled ranking, alphabet controls,
cursor movement, entry loop, disk staging/error handling, generated UI text,
attract clock, fire-to-start and two-player handoff. Disk KERNAL calls are
substituted in these tests; actual disk persistence and interactive play have
not yet been verified in an emulator or on hardware. The font and sprite layout
were also inspected in a rendered asset preview.
