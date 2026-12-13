# Bonus life

The remake awards one extra life when each player's score first reaches or
passes 10,000. This matches the default shown in the [arcade DIP-switch
table](https://www.arcade-museum.com/tech-center/game-dips/mspacman) and the
[Midway operating manual](https://www.arcade-museum.com/manuals-videogames/M/MsPac-Man.pdf),
option-switch settings. The arcade also supported 15,000, 20,000 or no bonus;
those operator options are not exposed in this remake.

Arcade routine $2B33 sets a per-player flag to prevent another bonus during
the same game. The native implementation likewise keeps independent flags
for both players, preserves them across deaths and boards, and resets them
only when starting a new game. It checks the common score-display path so
dot, energizer, ghost and fruit awards all count, including awards that skip
past exactly 10,000. The life count and HUD update immediately. A short native
SID chime announces the award; this is not a reproduction of the arcade waveform.

`tests/test_bonus_life.py` executes the assembled threshold checks and all
score sources, verifies independent players and new-game reset, and checks
the chime's duration at 50 and 60 Hz. Emulator gameplay/audio verification
remains outstanding.
