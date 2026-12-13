"""Execute the assembled score-chain and pause code with sprite/video hooks."""
from test_power import CPU, labels

for hz in (50,60):
    cpu=CPU()
    cpu.set('power_refresh',hz)
    cpu.set('game_stage',0)
    cpu.run('power_activate')
    expected_totals=(2,6,14,30)  # hundreds: 200, 600, 1400, 3000
    for chain,total in enumerate(expected_totals):
        cpu.run('award_ghost')
        assert cpu.get('ghost_popup_art')==28+chain
        score=cpu.m[labels['game_score']+1]
        assert (score>>4)*10+(score&15)==total
        assert not cpu.d
        cpu.x=chain+1
        frames=[]
        hidden=[]
        shapes=[]
        colours=[]
        restored=[]
        def video_frame():
            sid=labels['SID1']
            frames.append((cpu.m[sid+0x12],int.from_bytes(cpu.m[sid+0x0e:sid+0x10],'little')))
        cpu.hooks[labels['next_frame']]=video_frame
        cpu.hooks[labels['hws_off']]=lambda: hidden.append(cpu.x)
        cpu.hooks[labels['place_actor_art']]=lambda: shapes.append((cpu.x,cpu.a))
        cpu.hooks[labels['hws_colour']]=lambda: colours.append((cpu.x,cpu.a))
        cpu.hooks[labels['draw_actors']]=lambda: restored.append(1)
        before=bytes(cpu.m[labels['power_ticks']:labels['power_ticks']+2])
        cpu.run('ghost_eaten_pause')
        assert len(frames)==hz
        # The effect starts immediately, rises for 0.4 seconds, and stops.
        sounding=[pitch for control,pitch in frames if control==0x11]
        assert len(sounding)==hz*2//5
        assert sounding[0]==3020 and sounding[-1]>=27322
        assert all(a<=b for a,b in zip(sounding,sounding[1:]))
        assert all(control==0 for control,_ in frames[len(sounding):])
        assert cpu.m[labels['SID1']+0x12]==0
        assert cpu.m[labels['SID1']+0x18]==15
        assert cpu.m[labels['SID1']+4]==cpu.m[labels['SID1']+0x0b]==0
        assert hidden==[0,7] and shapes==[(chain+1,28+chain)]
        assert colours==[(chain+1,3)] and restored==[1]
        assert cpu.x==chain+1 and cpu.m[labels['SPR_MC']]==0x1e
        assert bytes(cpu.m[labels['power_ticks']:labels['power_ticks']+2])==before
    cpu.set('ghost_chain',0)  # player_energizer resets the chain on each pellet
    cpu.run('award_ghost')
    assert cpu.get('ghost_popup_art')==28
    print(f'{hz} Hz: score chain, one-second pause, frozen frightened timer and 0.4-second rising warp passed')
