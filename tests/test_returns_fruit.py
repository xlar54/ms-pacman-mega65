"""Exercise assembled eyes routing and fruit pickup/display behavior."""
from collections import defaultdict
from pathlib import Path
from test_power import CPU, labels

for maze in range(4):
    route=Path(f'src/gen/game/route{maze}.bin').read_bytes()
    links=defaultdict(set)
    for cell,value in enumerate(route):
        x,y=cell%32,cell//32
        for bit,dx,dy in ((1,1,0),(2,-1,0),(4,0,1),(8,0,-1)):
            if value&bit and 0<=y+dy<24:
                other=(y+dy)*32+(x+dx)%32
                links[cell].add(other)
                links[other].add(cell)
    for cell in links:
        cpu=CPU()
        cpu.set('game_layout',maze)
        cpu.x=1
        def route_cell(): cpu.a=cpu.nz(route[cpu.y*32+cpu.x])
        cpu.hooks[labels['read_cell']]=route_cell
        for name,value in (('actor_x',cell%32),('actor_y',cell//32),('actor_dir',1),('ghost_eyes',1)):
            cpu.m[labels[name]+1]=value
        for tick in range(1024):
            old=cpu.m[labels['actor_y']+1]*32+cpu.m[labels['actor_x']+1]
            cpu.run('eyes_move')
            new=cpu.m[labels['actor_y']+1]*32+cpu.m[labels['actor_x']+1]
            assert cpu.x==1
            # The final descent passes through the pen door independently of routes.
            if new!=old and cpu.m[labels['ghost_eyes']+1]!=2:
                assert new in links[old] or new==10*32+15,(maze,old,new)
            if not cpu.m[labels['ghost_eyes']+1]: break
        else: raise AssertionError(f'Ghost never returned: maze {maze}, cell {cell}')
        assert new==10*32+15
        assert cpu.m[labels['actor_phase']+1]==0
        assert cpu.m[labels['actor_dir']+1]==4
        assert cpu.m[labels['ghost_recovered']+1]==1
        cpu.run('power_activate')
        assert cpu.m[labels['ghost_recovered']+1]==0
    print(f'Maze {maze}: eyes return from all {len(links)} connected cells, enter the house and regenerate')

# Returning eyes cannot be eaten again or kill the player during their trip.
cpu=CPU()
for ghost in range(1,5): cpu.m[labels['ghost_wait']+ghost]=10
cpu.m[labels['ghost_wait']+1]=0
cpu.m[labels['ghost_eyes']+1]=1
cpu.run('collision_check')
assert cpu.m[labels['ghost_eyes']+1]==1 and cpu.get('ghost_chain')==0

for stage in range(7):
    cpu=CPU(); cpu.set('game_stage',stage); cpu.set('game_dots',150)
    cpu.hooks[labels['draw_hud']]=lambda: None
    cpu.run('fruit_check_spawn')
    assert cpu.get('fruit_kind')==stage

for x in (80,239):
    cpu=CPU(); cpu.set('fruit_active',1); cpu.set('fruit_x',x); cpu.set('fruit_y',64)
    placed=[]
    cpu.hooks[labels['fruit_hit_test']]=lambda: None
    def layer():
        placed.append((cpu.x,int.from_bytes(cpu.m[labels['hws_x']:labels['hws_x']+2],'little'),cpu.get('hws_y')))
    cpu.hooks[labels['fruit_draw_layer']]=layer
    cpu.run('draw_fruit')
    assert placed==[(5,x+26,70),(6,x+26,70)]
    assert cpu.get('fruit_hit_x')==(x+29)&255
print('Fruit: both layers shift left three pixels, pickup anchor preserved, stage selections verified')

for hz in (50,60):
    for kind,points in enumerate((100,200,500,700,1000,2000,5000)):
        cpu=CPU()
        cpu.set('power_refresh',hz)
        cpu.set('fruit_kind',kind)
        cpu.set('fruit_active',1)
        cpu.set('fruit_x',80)
        cpu.set('fruit_hit_x',109)
        cpu.set('fruit_hit_y',70)
        cpu.set('pac_screen_x',109)
        cpu.set('pac_screen_y',70)
        cpu.set('hws_x',106)  # art is shifted left three pixels from pickup anchor
        cpu.set('hws_y',70)
        frames=[]; shapes=[]; hidden=[]
        def audio_frame():
            sid=labels['SID1']
            frames.append((cpu.m[sid+18],int.from_bytes(cpu.m[sid+14:sid+16],'little')))
        cpu.hooks[labels['next_frame']]=audio_frame
        def score_update():
            assert hidden==[5,6], 'Both fruit layers must disappear before score/HUD updates'
        cpu.hooks[labels['draw_score']]=score_update
        cpu.hooks[labels['hws_place']]=lambda: None
        cpu.hooks[labels['place_actor_art']]=lambda: shapes.append((cpu.x,cpu.a))
        cpu.hooks[labels['hws_colour']]=lambda: None
        cpu.hooks[labels['hws_on']]=lambda: None
        cpu.hooks[labels['hws_off']]=lambda: hidden.append(cpu.x)
        cpu.run('fruit_hit_test')
        bcd=cpu.m[labels['game_score']:labels['game_score']+3]
        assert sum(((b>>4)*10+(b&15))*100**i for i,b in enumerate(bcd))==points
        assert len(frames)==hz and shapes==[(5,50+kind)] and hidden==[5,6]
        sounding=[pitch for control,pitch in frames if control==0x41]
        assert len(sounding)==hz*2//5 and sounding[0]==26844
        assert sounding[-1]<sounding[0] and any(a<b for a,b in zip(sounding,sounding[1:]))
        assert cpu.m[labels['SID1']+18]==0
        assert cpu.get('fruit_active')==2
        for frame in range(hz-1): cpu.run('fruit_frame')
        assert cpu.get('fruit_active')==2
        cpu.run('fruit_frame')
        assert cpu.get('fruit_active')==0 and hidden==[5,6,5,6]
    print(f'{hz} Hz: all seven fruit awards, one-second pause and two-second score lifetime passed')
