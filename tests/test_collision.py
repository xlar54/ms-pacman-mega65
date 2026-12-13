"""Exercise rendered-position collision checks and the fruit redraw regression."""
from test_power import CPU,labels

def word(cpu,name,value):
    cpu.m[labels[name]:labels[name]+2]=value.to_bytes(2,'little')

for px in (0,128,250,255,256,270):
    for dx in (-256,-20,-10,-9,-8,-7,-1,0,1,7,8,9,10,20,256):
        target=px+dx
        if not 0<=target<512: continue
        for dy in (-20,-10,-9,-8,-7,0,7,8,9,10,20):
            cpu=CPU();cpu.x=3;cpu.y=5
            word(cpu,'collision_x',target)
            cpu.set('collision_y',100+dy)
            cpu.set('pac_screen_x',px&255);cpu.set('pac_screen_hi',px>>8)
            cpu.set('pac_screen_y',100)
            cpu.run('sprite_overlap')
            assert cpu.c==(abs(dx)<8 and abs(dy)<8),(px,dx,dy)
            assert cpu.x==3 and cpu.y==5

class Rendered(Exception): pass
def render(cpu,actor):
    cpu.x=actor
    for name in ('hws_place','hws_colour','place_actor_art'):
        cpu.hooks[labels[name]]=lambda: None
    def placed(): raise Rendered()
    cpu.hooks[labels['hws_on']]=placed
    try: cpu.run('draw_actor')
    except Rendered: pass
    else: raise AssertionError('actor did not render')

# Adjacent logical tiles, but overlapping sprites moving toward one another.
for frightened in (0,1):
    cpu=CPU();cpu.set('game_lives',3);cpu.m[labels['player_lives']+1]=2
    for actor,x,phase,direction in ((0,15,7,1),(1,16,6,2)):
        for name,value in (('actor_x',x),('actor_y',10),('actor_phase',phase),('actor_dir',direction)):
            cpu.m[labels[name]+actor]=value
        render(cpu,actor)
    for actor in (2,3,4):cpu.m[labels['ghost_wait']+actor]=10
    cpu.set('game_power',frightened)
    eaten=[];deaths=[]
    cpu.hooks[labels['award_ghost']]=lambda: eaten.append(1)
    cpu.hooks[labels['draw_score']]=lambda: None
    cpu.hooks[labels['ghost_eaten_pause']]=lambda: None
    cpu.hooks[labels['death_animation']]=lambda: deaths.append(1)
    cpu.hooks[labels['draw_hud']]=lambda: None
    cpu.run('collision_check')
    expected=([1],[]) if frightened else ([],[1])
    assert (eaten,deaths)==expected

# A pickup must never draw the original fruit layers again after the pause.
for hz in (50,60):
    cpu=CPU();cpu.set('power_refresh',hz);cpu.set('fruit_active',1)
    cpu.set('fruit_x',80);cpu.set('fruit_y',64)
    cpu.set('pac_screen_x',109);cpu.set('pac_screen_y',70)
    layers=[];hidden=[];score_frames=[]
    for name in ('draw_score','hws_place','hws_colour','hws_on'):
        cpu.hooks[labels[name]]=lambda: None
    cpu.hooks[labels['next_frame']]=lambda: None
    cpu.hooks[labels['place_actor_art']]=lambda: score_frames.append(cpu.a)
    cpu.hooks[labels['hws_off']]=lambda: hidden.append(cpu.x)
    cpu.hooks[labels['fruit_draw_layer']]=lambda: layers.append(cpu.x)
    cpu.run('draw_fruit')
    assert cpu.get('fruit_active')==2 and hidden==[5,6]
    assert score_frames==[50] and layers==[], 'Picked-up fruit was redrawn over its score'
    score=bytes(cpu.m[labels['game_score']:labels['game_score']+3])
    for _ in range(hz-1): cpu.run('fruit_frame')
    assert layers==[] and bytes(cpu.m[labels['game_score']:labels['game_score']+3])==score
print('Pixel overlap boundaries, 255/256 crossing, approaching ghosts and fruit redraw regression passed')
