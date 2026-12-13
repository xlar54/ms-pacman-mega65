"""Execute the assembled death sequence and life/turn transitions."""
from math import ceil
from test_power import CPU, labels

durations=(120,60)+(15,)*9+(30,95)
for hz in (50,60):
    for lives,other_player in ((3,0),(1,0),(3,2)):
        cpu=CPU()
        cpu.set('power_refresh',hz)
        cpu.set('game_lives',lives)
        cpu.m[labels['player_lives']+1]=other_player
        cpu.m[labels['SPR_ENABLE']]=0xff
        cpu.set('fruit_active',1)
        cpu.set('game_power',1)
        cpu.set('game_dots',100)
        frames=[];poses=[];resets=[]
        def video():
            assert cpu.get('game_lives')==lives
            frames.append((cpu.get('death_stage'),cpu.m[labels['SPR_ENABLE']]))
        def art():
            poses.append((cpu.get('death_stage'),cpu.x,cpu.a,len(frames)))
        cpu.hooks[labels['next_frame']]=video
        cpu.hooks[labels['place_actor_art']]=art
        cpu.hooks[labels['reset_actors']]=lambda: resets.append(1)
        cpu.hooks[labels['draw_hud']]=lambda: None
        cpu.run('lose_life')
        assert len(frames)==ceil(440*hz/120)
        assert len(poses)==22
        for stage in range(1,12):
            orientation=(stage-1)%4
            when=ceil(sum(durations[:stage])*hz/120)
            assert poses[(stage-1)*2:(stage-1)*2+2]==[
                (stage,0,(8,4,12,0)[orientation],when),
                (stage,7,(10,6,14,2)[orientation],when)]
        assert all(enable==0xff for stage,enable in frames if stage==0)
        assert all(enable==0x81 for stage,enable in frames if 1<=stage<12)
        assert all(enable==0 for stage,enable in frames if stage==12)
        assert cpu.get('game_lives')==lives-1
        assert resets==([1] if lives>1 and not other_player else [])
        assert cpu.get('swap_turn')==bool(other_player)
        assert cpu.get('fruit_active')==1 and cpu.get('game_dots')==100
        assert cpu.get('game_power')==1
        assert all(cpu.m[labels['SID1']+offset]==0 for offset in (4,11,18))
    print(f'{hz} Hz: collision hold, 11 spinning poses, disappearance, delayed life deduction and player switching passed')
