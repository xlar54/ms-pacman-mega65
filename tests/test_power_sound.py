"""Check the assembled energizer sound against the arcade effect parameters."""
from test_power import CPU,labels

def pitch_at_tick(tick):
    if tick<8: return 6*tick
    return ((tick//8)*2+6*(tick%8+1))&255

for hz in (50,60):
    cpu=CPU();cpu.set('power_refresh',hz);cpu.set('game_stage',0)
    cpu.run('power_activate')
    assert cpu.get('sound_power_pitch')==6
    cpu.set('sound_dot',3)
    for frame in range(1,hz*6+1):
        cpu.set('game_frame',frame&255)
        cpu.run('sound_frame')
        pitch=pitch_at_tick(1+frame*60//hz)
        assert cpu.get('sound_power_pitch')==pitch,(hz,frame,pitch)
        word=round(pitch*98.304)
        assert int.from_bytes(cpu.m[labels['SID1']+7:labels['SID1']+9],'little')==word
        assert cpu.m[labels['SID1']+11]==0x11
        if frame<=3: assert cpu.m[labels['SID1']+4]==0x41
        cpu.run('power_update')
    assert not cpu.get('game_power') and cpu.m[labels['SID1']+11]==0
    cpu.run('sound_frame')
    assert cpu.m[labels['SID1']+11]==0x41  # ordinary siren resumes
    cpu.run('power_activate')
    assert cpu.get('sound_power_pitch')==6 and cpu.get('sound_power_clock')==0
    cpu.set('game_stage',16)
    cpu.run('power_activate')
    assert not cpu.get('game_power') and cpu.m[labels['SID1']+11]==0
    print(f'{hz} Hz: arcade pitch contour, looping warble, simultaneous chomps, expiry, restart and zero-duration levels passed')
