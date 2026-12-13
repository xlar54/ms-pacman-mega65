"""Execute score ranking, initials controls, disk staging and attract routing."""
import random
from pathlib import Path
from test_power import CPU,labels

def bcd(value): return bytes(int(s,16) for s in (f'{value:06d}'[4:],f'{value:06d}'[2:4],f'{value:06d}'[:2]))
def put(c,name,data):c.m[labels[name]:labels[name]+len(data)]=data
def table(c):return bytes(c.m[labels['hs_table']:labels['hs_table']+30])
def record(score,initials):return bcd(score)+initials.encode()

rng=random.Random(65)
for _ in range(600):
    scores=sorted([rng.randrange(1000000) for _ in range(5)],reverse=True)
    original=[record(v,chr(65+i)*3) for i,v in enumerate(scores)]
    candidate=rng.choice(scores+[0,999999,rng.randrange(1000000)])
    c=CPU();put(c,'hs_table',b''.join(original));put(c,'game_score',bcd(candidate))
    c.run('hs_insert')
    rank=next((i for i,v in enumerate(scores) if candidate>v),5)
    assert c.c==(rank<5)
    expected=original if rank==5 else (original[:rank]+[record(candidate,'AAA')]+original[rank:])[:5]
    assert table(c)==b''.join(expected),(scores,candidate,rank)
    if rank<5:assert c.get('hs_record')==rank*6
c=CPU();c.run('hs_insert');assert not c.c

# Alphabet wrapping, hold repeat, a release before fire, and exactly three picks.
c=CPU();c.set('hs_record',6)
c.hooks[labels['hs_draw_initials']]=lambda:None
c.set('joy',16);c.set('joy_new',16);c.run('hs_entry_input')
assert c.get('hs_letter_count')==0
c.set('joy',0);c.set('joy_new',0);c.run('hs_entry_input')
c.set('joy',4);c.run('hs_entry_input');assert c.get('hs_letter')==25
assert c.get('hs_cursor_target')==253
c.set('joy',0);c.run('hs_entry_input')
c.set('joy',8);c.run('hs_entry_input');assert c.get('hs_letter')==0
for _ in range(8):c.run('hs_entry_input')
assert c.get('hs_letter')==0
c.run('hs_entry_input');assert c.get('hs_letter')==1
# A fire press while the sprite is sliding must not pick the wrong letter.
c.set('joy_new',16);c.run('hs_entry_input');assert c.get('hs_letter_count')==0
for name in ('hws_place','hws_colour','place_actor_art','hws_on'):
    c.hooks[labels[name]]=lambda:None
previous=c.get('hs_cursor_x')
for _ in range(4):
    c.run('hs_cursor_frame')
    assert c.get('hs_cursor_x')-previous==2
    previous=c.get('hs_cursor_x')
assert c.get('hs_cursor_x')==c.get('hs_cursor_target')==61
for letter in (1,2,3):
    c.set('hs_letter',letter);c.run('hs_accept_letter')
assert c.get('hs_letter_count')==3
assert table(c)[9:12]==b'BCD'

# Full entry loop: held fire on arrival is ignored; separate presses pick AAA.
c=CPU();put(c,'game_score',bcd(123450));c.set('joy',16)
for name in ('sound_mute','hs_show','hs_draw_entry','key_flush','hs_draw_initials','hws_init','sound_init','hs_cursor_frame'):
    c.hooks[labels[name]]=lambda:None
inputs=iter((16,16,0,16,0,16,0,16))
def read():
    old=c.get('joy');new=next(inputs);c.set('joy',new);c.set('joy_new',new&~old)
c.hooks[labels['read_input']]=read
c.hooks[labels['next_frame']]=lambda:None
saved=[];c.hooks[labels['hs_save_disk']]=lambda:saved.append(table(c))
c.run('hs_submit')
assert saved==[record(123450,'AAA')+record(0,'---')*4]
assert c.get('hs_entry')==0 and c.m[labels['SPR_MC']]==0x1e
assert c.get('title_level')==0

# Save/load use a bounded staging block and reject malformed records.
data=b'MSH1'+record(999999,'ABC')+record(100000,'DEF')+record(12000,'GHI')+record(10,'JKL')+record(0,'---')
for payload,valid in ((data,True),(b'BAD!'+data[4:],False),(data[:4]+bytes([0xfa])+data[5:],False),(data[:7]+b'!'+data[8:],False)):
    c=CPU();c.m[0x1700:0x1722]=payload;c.run('hs_validate');assert c.c==valid
    before=table(c);imports=[]
    def load():
        assert c.get('kf_bank')==0
        assert int.from_bytes(c.m[labels['kf_start']:labels['kf_start']+2],'little')==0x1700
        c.c=False
    c.hooks[labels['kfile_load']]=load
    def imported():put(c,'hs_data',c.m[0x1700:0x1722]);imports.append(1)
    c.hooks[labels['hs_import']]=imported
    c.run('hs_load_disk')
    assert imports==([1] if valid else [])
    assert table(c)==(data[4:] if valid else before)
for failed in (False,True):
    c=CPU();put(c,'hs_data',data)
    def export():c.m[0x1700:0x1722]=c.m[labels['hs_data']:labels['hs_data']+34]
    c.hooks[labels['hs_export']]=export
    def save():
        assert bytes(c.m[0x1700:0x1722])==data
        assert c.get('kf_bank')==0
        assert int.from_bytes(c.m[labels['kf_end']:labels['kf_end']+2],'little')==0x1722
        c.c=failed
    c.hooks[labels['kfile_save']]=save
    c.run('hs_save_disk');assert c.get('hs_save_failed')==failed
    assert table(c)==data[4:]

# Capture actual UI text generation without the hardware tile writes.
c=CPU();put(c,'hs_data',data);c.set('title_level',6);c.set('title_players',2)
cells={}
def char():
    assert 32<=c.a<=95,c.a
    col,row=c.get('hs_col'),c.get('hs_row');assert 0<=col<40 and 0<=row<25
    cells[col,row]=chr(c.a);c.set('hs_col',col+1)
c.hooks[labels['hs_screen_init']]=lambda:None
c.hooks[labels['hs_putc']]=char
c.run('hs_show')
def text(row,start,count):return ''.join(cells.get((x,row),' ') for x in range(start,start+count))
assert text(3,14,11)=='HIGH SCORES'
assert text(7,13,3)=='ABC' and text(7,20,6)=='999999'
assert text(15,13,3)=='---' and text(15,20,6)=='000000'
assert text(22,18,1)=='7' and text(22,24,1)=='2'
c.set('hs_record',0);c.run('hs_draw_entry')
assert text(19,7,26)=='ABCDEFGHIJKLMNOPQRSTUVWXYZ'

for hz in (50,60):
    c=CPU();c.set('title_marquee_refresh',hz);pages=[]
    c.hooks[labels['hs_show']]=lambda:pages.append(1)
    c.hooks[labels['title_show']]=lambda:pages.append(0)
    for _ in range(hz*24):c.run('attract_frame')
    assert pages==[1,0,1]

class Launched(Exception):pass
for page in (0,1):
    c=CPU();c.set('attract_page',page);c.set('title_level',6)
    c.hooks[labels['next_frame']]=lambda:None
    c.hooks[labels['read_input']]=lambda:c.set('joy_new',16)
    def launch():raise Launched()
    c.hooks[labels['game_start']]=launch
    try:c.run('title_loop')
    except Launched:pass
    else:raise AssertionError('Fire did not start game')
    assert c.get('title_level')==6

# Each player submits their own score before the turn switches. Ordinary life
# losses do not prompt for initials, and last-dot completion takes precedence.
class FinishedFrame(Exception):pass
for dead,switch,cleared in ((0,0,False),(1,1,False),(1,0,False),(1,0,True)):
    c=CPU();c.set('game_lives',0 if dead else 2);c.set('swap_turn',switch)
    c.set('game_dots',0 if cleared else 1);calls=[]
    for name in ('player_input','ghost_ai_frame','movement_frame','draw_actors','collision_check','fruit_frame'):
        c.hooks[labels[name]]=lambda:None
    c.hooks[labels['hs_submit']]=lambda:calls.append('submit')
    def stop(name):
        def stopped():calls.append(name);raise FinishedFrame()
        return stopped
    for name in ('switch_players','title_start','next_frame','maze_clear_animation'):
        c.hooks[labels[name]]=stop(name)
    try:c.run('play_frame')
    except FinishedFrame:pass
    expected=(['maze_clear_animation'] if cleared else
              ['submit','switch_players'] if dead and switch else
              ['submit','title_start'] if dead else ['next_frame'])
    assert calls==expected,(dead,switch,cleared,calls)

print('High scores: 600 rankings/ties, three-letter entry, sliding cursor, disk staging/failures, UI, 50/60 Hz attract cycling and fire-to-start passed')
