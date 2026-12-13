"""Verify top-row counters and the centred initial player position."""
from test_power import CPU, labels

for stage in (0,6,7,9,10,98,99,254):
    for lives in (0,1,2,3):
        cpu=CPU();cpu.x=4;cpu.y=12
        cpu.set('game_stage',stage);cpu.set('game_lives',lives)
        cpu.set('hud_fruit_kind',min(stage,6))
        cells={}
        def row(): assert cpu.y==0
        cpu.hooks[labels['screen_row']]=row
        cpu.hooks[labels['hud_cell']]=lambda: cells.update({cpu.x:cpu.a})
        cpu.run('draw_hud')
        assert cpu.x==4 and cpu.y==12
        assert cells[15]==67 and cells[17]==34+max(0,lives-1)
        assert cells[25]==68+min(stage,6) and cells[27]==75 and cells[28]==76
        digits=''.join(str(cells[x]-34) if cells[x] else ' ' for x in (30,31,32))
        assert digits==str(stage+1).rjust(3)
        assert all(13<x<40 for x in cells)
cpu=CPU();cpu.hooks[labels['fruit_hide']]=lambda: None
cpu.hooks[labels['write_cell']]=lambda: None
cpu.hooks[labels['draw_actors']]=lambda: None
cpu.run('reset_actors')
assert cpu.get('actor_x')==16 and cpu.get('actor_phase')==4 and cpu.get('actor_dir')==2
assert cpu.get('actor_x')*8-cpu.get('actor_phase')==124
print('HUD: reserve lives, fruit, levels 1..255, register preservation and score separation passed')
print('Start: player begins four pixels farther right, midway between the central maze cells')
