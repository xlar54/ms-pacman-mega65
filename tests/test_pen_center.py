"""Check pen and door artwork centres and both directions of door traversal."""
from pathlib import Path
from test_power import CPU,labels

tiles=Path('src/gen/game/tiles.bin').read_bytes()
c=CPU()
def row(name,y):
    ids=c.m[labels[name]:labels[name]+8]
    return b''.join(tiles[t*64+y*8:t*64+y*8+8] for t in ids)
for name in ('pen_top','pen_middle','pen_bottom'):
    image=[row(name,y) for y in range(8)]
    occupied=[x for line in image for x,v in enumerate(line) if v]
    assert (min(occupied),max(occupied))==(4,59)
    # Overlay starts at maze column 12; maze is 256 pixels wide.
    assert 12*8+(min(occupied)+max(occupied))/2==127.5
line=row('pen_top',2)
assert line[4:24]==bytes([1])*20 and line[40:60]==bytes([1])*20
assert line[24:40]==line[24:40][::-1]

for eyes,roam in ((0,0),(2,1)):
    for y in range(71,96):
        c=CPU();c.x=1
        c.m[labels['ghost_eyes']+1]=eyes
        c.m[labels['ghost_roam']+1]=roam
        c.set('hws_x',149);c.set('hws_y',y)
        c.run('pen_door_project')
        assert c.get('hws_x')==149+min(4,(y-71)//2)
        assert c.get('hws_y')==y
    assert c.get('hws_x')+6.5==159.5
c=CPU();c.x=1;c.m[labels['ghost_roam']+1]=1
c.set('hws_x',149);c.set('hws_y',87);c.run('pen_door_project')
assert c.get('hws_x')==149
print('Pen and door centred on maze; exiting ghosts and returning eyes align with door without shifting roaming ghosts')

c=CPU()
for name in ('fruit_hide','write_cell','draw_actors'):
    c.hooks[labels[name]]=lambda:None
c.run('reset_actors')
assert c.m[labels['actor_x']+1]==16
assert c.m[labels['actor_y']+1]==8
assert c.m[labels['actor_phase']+1]==4
assert c.m[labels['actor_dir']+1]==2
centres=[]
for step in range(5):
    centres.append(29+c.m[labels['actor_x']+1]*8-c.m[labels['actor_phase']+1]+6.5)
    c.x=1;c.run('advance_actor')
assert centres==[159.5,158.5,157.5,156.5,155.5],centres
print('Blinky starts directly above door centre and moves left without a position jump')
