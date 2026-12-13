"""Exercise the assembled one-time, per-player 10,000-point bonus."""
from test_power import CPU,labels

def score(c,value):
    text=f'{value:06d}'
    c.m[labels['game_score']:labels['game_score']+3]=bytes(int(text[i:i+2],16) for i in (4,2,0))
def ready():
    c=CPU();c.set('game_lives',3);c.set('power_refresh',60)
    c.hooks[labels['draw_hud']]=lambda:None
    c.hooks[labels['score_render']]=lambda:None
    return c

for value in (0,9990,9999,10000,10010,14999,20000,100000,999999):
    c=ready();score(c,value);c.x=3;c.y=7
    c.run('draw_score')
    assert c.get('game_lives')==3+(value>=10000)
    assert c.get('bonus_awarded')==int(value>=10000)
    assert c.x==3 and c.y==7
    for later in (20000,30000,999999,0,10000):
        if value<10000:continue
        score(c,later);c.run('draw_score');assert c.get('game_lives')==4

# Ordinary dots and energizers reach/cross the threshold through add_score.
for before,points in ((9990,0x10),(9970,0x50)):
    c=ready();score(c,before);c.a=points;c.run('add_score')
    assert c.get('game_lives')==4 and c.get('bonus_awarded')==1

# Ghost awards use a separate BCD path followed by draw_score in collision_check.
for chain in range(4):
    c=ready();score(c,9900);c.set('ghost_chain',chain)
    c.run('award_ghost');c.run('draw_score');assert c.get('game_lives')==4

# Fruit pickup is another separate BCD path; its pause must not award twice.
for kind in range(7):
    c=ready();score(c,9950);c.set('fruit_active',1);c.set('fruit_kind',kind)
    c.set('fruit_x',80);c.set('hws_x',109);c.set('hws_y',70)
    for name,value in (('fruit_hit_x',109),('fruit_hit_y',70),('pac_screen_x',109),('pac_screen_y',70)):
        c.set(name,value)
    c.hooks[labels['hws_off']]=lambda:None
    c.hooks[labels['fruit_eaten_pause']]=lambda:None
    c.run('fruit_hit_test');assert c.get('game_lives')==4,(kind,c.get('game_lives'))
    c.run('draw_score');assert c.get('game_lives')==4

c=ready();score(c,10000);c.run('bonus_check')
assert c.get('bonus_awarded')==1 and c.m[labels['player_lives']]==4
c.set('player_index',1);c.set('game_lives',2);score(c,10020);c.run('bonus_check')
assert c.get('game_lives')==3 and c.m[labels['bonus_awarded']+1]==1
assert c.m[labels['player_lives']+1]==3
c.set('player_index',0);c.set('game_lives',2);score(c,25000);c.run('bonus_check')
assert c.get('game_lives')==2
for name in ('fruit_hide','write_cell','draw_actors'):
    c.hooks[labels[name]]=lambda:None
c.run('reset_actors');assert list(c.m[labels['bonus_awarded']:labels['bonus_awarded']+2])==[1,1]

class Started(Exception):pass
def started():raise Started()
c.hooks[labels['hws_init']]=started
try:c.run('game_start')
except Started:pass
assert list(c.m[labels['bonus_awarded']:labels['bonus_awarded']+2])==[0,0]

for hz in (50,60):
    c=ready();c.set('power_refresh',hz);c.run('bonus_sound_start')
    frames=0;notes=set()
    while c.get('bonus_sound_left'):
        c.run('bonus_sound_frame');frames+=1
        if c.get('bonus_sound_left'):notes.add((c.m[labels['SID1']+14],c.m[labels['SID1']+15]))
    assert frames==(32*hz+59)//60 and len(notes)==4,(hz,frames,notes)
    assert c.m[labels['SID1']+18]==0
print('Bonus life: one at 10,000, all score sources, independent players, no repeat after death/board or score wrap, new-game reset, and 50/60 Hz cue passed')
