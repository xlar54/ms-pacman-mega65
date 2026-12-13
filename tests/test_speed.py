"""Check assembled movement scheduling; also runs the frightened timer checks."""
from test_power import CPU, labels

for hz in (50,60):
    for frightened,expected_ghost_steps in ((0,495),(1,330)):
        cpu=CPU()
        cpu.set('game_dots',1)
        cpu.set('power_refresh',hz)
        cpu.set('game_power',frightened)
        steps=[0,0]
        def player():
            steps[0]+=1
        def ghosts():
            cpu.run('ghost_movement_due')
            if cpu.c:
                steps[1]+=1
        cpu.hooks[labels['player_move']]=player
        cpu.hooks[labels['ghost_move']]=ghosts
        for frame in range(hz*16):
            cpu.run('movement_frame')
        assert steps==[528,expected_ghost_steps],(hz,frightened,steps)
        assert cpu.get('movement_clock')==0
        assert cpu.get('ghost_speed_phase')==0
    print(f'{hz} Hz: player 33 px/s, ghosts 30.9375 px/s, frightened ghosts 20.625 px/s')
