"""Check assembled pen bounce and complete maze-clear palette/timing sequence."""
from test_power import CPU,labels

c=CPU();c.run('pen_bounce_reset')
for g in (2,3,4): c.m[labels['ghost_hold']+g]=1
positions={g:[] for g in (2,3,4)}
for tick in range(64):
    c.run('pen_bounce_tick')
    for g in positions: positions[g].append(c.m[labels['pen_offset']+g])
for g,values in positions.items():
    assert set(values)==set(range(9)),(g,values)
    assert all(abs(a-b)<=1 for a,b in zip(values,values[1:]))
assert positions[2]!=positions[3]
assert c.m[labels['pen_offset']+1]==4
for g in positions:
    c.x=g;c.set('hws_y',87);c.m[labels['pen_offset']+g]=0
    c.run('pen_bounce_project');assert c.get('hws_y')==83
    c.m[labels['pen_offset']+g]=8;c.set('hws_y',87)
    c.run('pen_bounce_project');assert c.get('hws_y')==91
    c.m[labels['ghost_hold']+g]=0;c.set('hws_y',87)
    c.run('pen_bounce_project');assert c.get('hws_y')==87

for hz in (50,60):
    c=CPU();c.set('power_refresh',hz)
    addresses=[0xd110,0xd111,0xd210,0xd211,0xd310,0xd311]
    original=tuple(range(17,23))
    for address,value in zip(addresses,original):c.m[address]=value
    frames=[];hidden=[]
    c.hooks[labels['next_frame']]=lambda:frames.append(tuple(c.m[a] for a in addresses))
    for name in ('sound_mute','draw_actors','fruit_hide'):
        c.hooks[labels[name]]=lambda:None
    c.hooks[labels['hws_off']]=lambda:hidden.append(c.x)
    c.run('maze_clear_animation')
    assert len(frames)==hz*36//10,(hz,len(frames))
    assert frames[:hz*2]==[original]*(hz*2)
    for phase in range(8):
        expected=(255,)*6 if phase%2==0 else original
        start=hz*2+phase*hz//5
        assert frames[start:start+hz//5]==[expected]*(hz//5),(hz,phase)
    assert tuple(c.m[a] for a in addresses)==original
    assert hidden==[4,3,2,1]
    assert c.get('player_start_closed')==1
    print(f'{hz} Hz: 2-second hold, four white flashes, 0.2-second half-cycles, palette restored')

c=CPU();c.set('game_dots',1);c.set('power_refresh',60);c.set('movement_clock',59)
ghost_steps=[]
c.hooks[labels['player_move']]=lambda:c.set('game_dots',0)
c.hooks[labels['ghost_move']]=lambda:ghost_steps.append(1)
c.run('movement_frame');assert not ghost_steps
print('Pen bounce bounds/directions/projection and immediate last-dot movement stop passed')
