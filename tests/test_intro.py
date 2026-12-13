"""Check the assembled opening jingle against its generated two-voice score."""
from pathlib import Path
from test_power import CPU, labels

music=Path('src/gen/game/start-music.bin').read_bytes()
assert len(music)==252*6

def sid_frame(cpu):
    sid=labels['SID1']
    return bytes(cpu.m[sid+offset] for offset in (0,1,4,7,8,11))

for hz in (50,60):
    cpu=CPU()
    cpu.set('power_refresh',hz)
    cpu.run('intro_start')
    assert cpu.get('game_ready')==1 and cpu.get('intro_active')==1
    assert sid_frame(cpu)==music[:6]
    frames=0
    while cpu.get('intro_active'):
        cpu.run('intro_frame')
        frames+=1
        tick=frames*60//hz
        if tick<252:
            assert sid_frame(cpu)==music[tick*6:(tick+1)*6],(hz,frames,tick)
        assert frames<=hz*5
        assert cpu.get('game_ready')==1
        assert cpu.get('game_frame')==0 and cpu.get('movement_clock')==0
    assert frames==hz*42//10
    assert all(cpu.m[labels['SID1']+offset]==0 for offset in (4,11,18))
    assert cpu.m[labels['SID1']+24]==15
    cpu.run('intro_start')
    assert cpu.get('intro_left')==252 and sid_frame(cpu)==music[:6]
    print(f'{hz} Hz: complete two-voice opening score, 4.2-second duration, READY hold, silence and restart passed')
