"""Execute arcade-style ghost decisions against independent target/distance rules."""
from pathlib import Path
import random
from test_power import CPU,labels

def put(c,name,index,value): c.m[labels[name]+index]=value&255
def get(c,name,index=0): return c.m[labels[name]+index]
def signed(n): return n if n<128 else n-256
dirs={1:(1,0),2:(-1,0),3:(0,1),4:(0,-1)}
bits={1:1,2:2,3:4,4:8}
priority=(4,2,3,1)

for elroy,expected in ((1,64),(2,68)):
    c=CPU();c.set('ghost_elroy',elroy)
    pixels=0
    for _ in range(64):
        c.set('ghost_extra_step',0);c.run('ghost_elroy_budget')
        pixels+=1+c.get('ghost_extra_step')
    assert pixels==expected,(elroy,pixels)

for heading in dirs:
    for ghost in (1,2,3,4):
        c=CPU();c.set('ghost_period',1);c.set('which_actor',ghost)
        put(c,'actor_x',0,10);put(c,'actor_y',0,10);put(c,'actor_dir',0,heading)
        put(c,'actor_x',1,15);put(c,'actor_y',1,12)
        put(c,'actor_x',4,25);put(c,'actor_y',4,20)
        dx,dy=dirs[heading]
        if heading==4: dx=-1  # original upward overflow
        expected=(10,10)
        if ghost==2: expected=(10+4*dx,10+4*dy)
        if ghost==3: expected=(2*(10+2*dx)-15,2*(10+2*dy)-12)
        c.run('ghost_target')
        assert (signed(c.get('ghost_target_x')),signed(c.get('ghost_target_y')))==expected
c=CPU();c.set('ghost_period',1);c.set('which_actor',4)
put(c,'actor_x',0,10);put(c,'actor_y',0,10);put(c,'actor_x',4,13);put(c,'actor_y',4,14)
c.run('ghost_target');assert (c.get('ghost_target_x'),c.get('ghost_target_y'))==(0,26)

rng=random.Random(12966)
for _ in range(1200):
    c=CPU();c.set('which_actor',1)
    x,y=rng.randrange(32),rng.randrange(24);tx,ty=rng.randrange(-35,66),rng.randrange(-24,48)
    mask=rng.randrange(1,16)
    put(c,'actor_x',1,x);put(c,'actor_y',1,y)
    c.set('ghost_target_x',tx&255);c.set('ghost_target_y',ty&255);c.set('exits',mask)
    expected=min((d for d in priority if bits[d]&mask),key=lambda d:(x+dirs[d][0]-tx)**2+(y+dirs[d][1]-ty)**2)
    c.run('ghost_pick_direction');assert c.a==expected,(x,y,tx,ty,mask,c.a,expected)

table=Path('src/gen/game/ghost-random.bin').read_bytes();c=CPU();state=0
for _ in range(500):
    state=(5*state+1)&8191;c.run('ghost_rng')
    assert get(c,'ghost_rng_state')+256*get(c,'ghost_rng_state',1)==state
    assert c.a==(table[state//4]>>(2*(state%4)))&3
arcade=(1,3,2,4)
for first in range(4):
    for mask in range(1,16):
        c=CPU();c.set('exits',mask)
        def random_dir(): c.a=first
        c.hooks[labels['ghost_rng']]=random_dir
        expected=next(arcade[(first+n)%4] for n in range(4) if bits[arcade[(first+n)%4]]&mask)
        c.run('ghost_fright_choice');assert c.a==expected

for stage in (0,1,4):
    for hz in (50,60):
        c=CPU();c.set('power_refresh',hz);c.set('game_stage',stage);c.set('game_dots',150)
        c.run('ghost_ai_reset')
        events=[]
        for frame in range(1,hz*30+1):
            c.run('ghost_ai_frame')
            if c.get('ghost_reversal'): events.append(frame);c.set('ghost_reversal',0)
        assert events==([7*hz,27*hz] if stage<4 else [5*hz,25*hz]),(stage,hz,events)
        assert c.get('ghost_period')==1
        before=get(c,'ghost_clock')+256*get(c,'ghost_clock',1)
        c.set('game_power',1)
        for _ in range(hz): c.run('ghost_ai_frame')
        assert get(c,'ghost_clock')+256*get(c,'ghost_clock',1)==before

for after_death in (0,1):
    c=CPU();c.set('ghost_after_death',after_death);c.run('ghost_ai_reset');c.run('ghost_release_check')
    if after_death:
        assert [get(c,'ghost_hold',g) for g in (2,3,4)]==[1,1,1]
        for pellet in range(1,33):
            c.run('ghost_pellet_eaten');c.run('ghost_release_check')
            assert [get(c,'ghost_hold',g) for g in (2,3,4)]==[int(pellet<7),int(pellet<17),int(pellet<32)]
    else:
        assert get(c,'ghost_hold',2)==0
        for pellet in range(1,91):
            c.run('ghost_pellet_eaten');c.run('ghost_release_check')
            assert get(c,'ghost_hold',3)==int(pellet<30)
            assert get(c,'ghost_hold',4)==int(pellet<90)

# The look-ahead decision survives a later target change until arrival.
c=CPU();c.set('which_actor',1);c.set('ghost_period',1);c.set('exits',15)
for name,value in (('actor_x',10),('actor_y',5),('actor_dir',1),('ghost_roam',1)):
    put(c,name,1,value)
put(c,'actor_x',0,14);put(c,'actor_y',0,6)
def open_cell(): c.a=c.nz(15)
c.hooks[labels['read_cell']]=open_cell
c.run('ghost_plan_next')
assert (get(c,'actor_x',1),get(c,'actor_y',1),c.get('exits'))==(10,5,15)
assert get(c,'ghost_planned',1)==1
put(c,'actor_x',0,1);put(c,'actor_y',0,1)
c.run('ghost_decide');assert c.a==1
put(c,'actor_phase',1,3);c.run('ghost_reverse_all')
assert get(c,'ghost_force',1)==2 and get(c,'ghost_planned',1)==0
assert get(c,'actor_phase',1)==3 and get(c,'actor_dir',1)==1

# Opening random targets preserve the arcade's per-maze corner sets.
for maze in range(4):
    observed=set()
    for entropy in range(4):
        c=CPU();c.set('which_actor',2);c.set('game_layout',maze);c.m[0xdc04]=entropy
        c.run('ghost_target')
        observed.add((signed(c.get('ghost_target_x')),signed(c.get('ghost_target_y'))))
    expected=({(29,-3),(2,-3),(31,26),(0,26)} if maze!=2 else {(15,26),(29,-3),(2,-3),(31,26)})
    assert observed==expected

for stage,timeout in ((0,240),(4,180)):
    c=CPU();c.set('game_stage',stage);c.run('ghost_ai_reset');c.run('ghost_release_check')
    # In later boards all thresholds are zero; explicitly test a waiting ghost.
    put(c,'ghost_hold',3,1)
    for _ in range(timeout-1):c.run('ghost_release_idle')
    assert get(c,'ghost_hold',3)==1
    c.run('ghost_release_idle');assert get(c,'ghost_hold',3)==0

for maze in range(4):
    route=Path(f'src/gen/game/route{maze}.bin').read_bytes()
    c=CPU();c.set('game_layout',maze);c.set('power_refresh',60);c.set('game_dots',190)
    for name in ('fruit_hide','write_cell','draw_actors'):
        c.hooks[labels[name]]=lambda: None
    def read_cell():
        assert 0<=c.x<32 and 0<=c.y<24,(maze,c.x,c.y)
        c.a=c.nz(route[c.y*32+c.x])
    c.hooks[labels['read_cell']]=read_cell
    c.run('reset_actors');c.set('game_ready',0)
    crossed_door=set()
    for frame in range(1800):
        c.set('game_frame',frame&255)
        c.run('ghost_ai_frame')
        if frame%6==0: c.run('ghost_pellet_eaten')
        old=[(get(c,'actor_x',g),get(c,'actor_y',g)) for g in range(1,5)]
        old_roam=[get(c,'ghost_roam',g) for g in range(1,5)]
        c.run('ghost_move')
        for g,(x,y) in enumerate(old,1):
            nx,ny=get(c,'actor_x',g),get(c,'actor_y',g)
            if not old_roam[g-1] and y==10 and ny==9:
                assert x==nx==15,(maze,g,'missed door',x,nx)
                crossed_door.add(g)
            if (nx,ny)==(x,y): continue
            direction=get(c,'actor_dir',g)
            assert route[y*32+x]&bits[direction],(maze,frame,g,(x,y),(nx,ny),direction)
            assert (nx,ny)==((x+dirs[direction][0])%32,y+dirs[direction][1])
    assert all(get(c,'ghost_roam',g) for g in range(1,5)),(maze,'ghost trapped in pen')
    assert crossed_door.issuperset({2,3,4}),(maze,crossed_door)
    print(f'Maze {maze}: all ghosts leave the pen and 1800 movement updates stay on valid corridors')

print('Arcade targets, up-facing overflow, 1200 distance/tie cases, frightened recurrence/fallback, mode timing and pen counters passed')
