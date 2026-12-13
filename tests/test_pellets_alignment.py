"""Verify energizer blink cadence, isolated palette use and ghost Y offset."""
from math import ceil
from pathlib import Path
from test_power import CPU, labels

tiles=Path('src/gen/game/tiles.bin').read_bytes()
assert set(tiles[33*64:34*64])=={0,18}
assert 18 not in tiles[:33*64]+tiles[34*64:]
for hz in (50,60):
    cpu=CPU();cpu.set('power_refresh',hz);cpu.run('pellet_blink_init')
    before=bytes(cpu.m)
    changes=[]; previous=1
    for frame in range(1,hz*2+1):
        cpu.run('pellet_blink_frame')
        visible=cpu.get('pellet_visible')
        assert all(cpu.m[a]==(255 if visible else 0) for a in (0xd112,0xd212,0xd312))
        if visible!=previous: changes.append(frame)
        previous=visible
    assert changes==[ceil(tick*10*hz/60) for tick in range(1,13)]
    allowed={0xd112,0xd212,0xd312,labels['pellet_clock'],labels['pellet_ticks'],labels['pellet_visible']}
    assert all(a in allowed for a,(old,new) in enumerate(zip(before,cpu.m)) if old!=new)
    print(f'{hz} Hz: energizers toggle every ten arcade frames without touching route or screen data')

class Placed(Exception): pass
for actor in range(5):
    for direction in range(1,5):
        cpu=CPU();cpu.x=actor
        for name,value in (('actor_x',15),('actor_y',10),('actor_phase',3),('actor_dir',direction)):
            cpu.m[labels[name]+actor]=value
        def place(): raise Placed()
        cpu.hooks[labels['hws_place']]=place
        try: cpu.run('draw_actor')
        except Placed: pass
        else: raise AssertionError('Actor was not placed')
        wanted=10*8+6+bool(actor)+(3 if direction==3 else -3 if direction==4 else 0)
        assert cpu.get('hws_y')==wanted,(actor,direction,cpu.get('hws_y'),wanted)
print('All four ghost directions render one pixel lower; player position is unchanged')
