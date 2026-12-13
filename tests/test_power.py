"""Execute the assembled frightened-mode routines after building the game."""
import re,struct
from pathlib import Path
labels={n:int(v,16) for n,v in re.findall(r'^(\w+)\s*= \$([0-9a-f]+)',Path('target/ms-pacman.lbl').read_text(),re.M)}
prg=Path('target/ms-pacman').read_bytes(); base=int.from_bytes(prg[:2],'little')
class CPU:
 def __init__(self):
  self.m=bytearray(65536); self.m[base:base+len(prg)-2]=prg[2:]; self.a=self.x=self.y=0; self.c=self.z=self.n=self.d=False; self.stack=[]; self.hooks={}
 def nz(self,v): self.z=v==0; self.n=bool(v&128); return v
 def run(self,label):
  pc=labels[label]; calls=[]
  for _ in range(50000):
   op=self.m[pc]; pc+=1
   if op==0x60:
    if not calls: return
    pc=calls.pop(); continue
   if op==0x20:
    addr=int.from_bytes(self.m[pc:pc+2],'little'); pc+=2
    if addr in self.hooks: self.hooks[addr]()
    else: calls.append(pc); pc=addr
    continue
   if op==0xda: self.stack.append(self.x); continue
   if op==0xfa: self.x=self.nz(self.stack.pop()); continue
   if op==0x5a: self.stack.append(self.y); continue
   if op==0x7a: self.y=self.nz(self.stack.pop()); continue
   if op==0x48: self.stack.append(self.a); continue
   if op==0x68: self.a=self.nz(self.stack.pop()); continue
   if op==0x8a: self.a=self.nz(self.x); continue
   if op==0x98: self.a=self.nz(self.y); continue
   if op==0xa8: self.y=self.nz(self.a); continue
   if op==0x88: self.y=self.nz((self.y-1)&255); continue
   if op==0xca: self.x=self.nz((self.x-1)&255); continue
   if op==0xe8: self.x=self.nz((self.x+1)&255); continue
   if op==0xc8: self.y=self.nz((self.y+1)&255); continue
   if op==0x4a: self.c=bool(self.a&1); self.a=self.nz(self.a>>1); continue
   if op==0x1a: self.a=self.nz((self.a+1)&255); continue
   if op==0x3a: self.a=self.nz((self.a-1)&255); continue
   if op in (0xf8,0xd8): self.d=op==0xf8; continue
   if op==0xaa: self.x=self.nz(self.a); continue
   if op==0x0a: self.c=bool(self.a&128); self.a=self.nz((self.a<<1)&255); continue
   if op in (0x18,0x38): self.c=op==0x38; continue
   if op in (0x83,0x93,0xb3,0xf3,0xd3,0x13,0x33):
    delta=int.from_bytes(self.m[pc:pc+2],'little',signed=True); pc+=2
    yes={0x83:True,0x93:not self.c,0xb3:self.c,0xf3:self.z,0xd3:not self.z,0x13:not self.n,0x33:self.n}[op]
    if yes: pc+=delta-1  # 45GS02 long branches are relative to their last operand
    continue
   if op in (0x80,0x90,0xb0,0xf0,0xd0,0x10,0x30):
    delta=self.m[pc]; pc+=1
    yes={0x80:True,0x90:not self.c,0xb0:self.c,0xf0:self.z,0xd0:not self.z,0x10:not self.n,0x30:self.n}[op]
    if yes: pc+=delta if delta<128 else delta-256
    continue
   if op in (0xa9,0xa2,0xa0,0xc0,0xc9,0xe0,0xe9,0x69,0x49,0x29): v=self.m[pc]; pc+=1
   elif op in (0xa5,0x85,0x84,0x65,0xe6,0x46,0x66): addr=self.m[pc]; pc+=1; v=self.m[addr]
   elif op==0xb1:
    ptr=self.m[pc]; pc+=1; addr=int.from_bytes(self.m[ptr:ptr+2],'little')+self.y; v=self.m[addr]
   else:
    addr=int.from_bytes(self.m[pc:pc+2],'little'); pc+=2
    if op in (0xbd,0x9d,0xbc,0xfe,0xde,0xfd,0xdd,0x7d): addr+=self.x
    if op in (0x79,0xb9,0x99,0xd9): addr+=self.y
    v=self.m[addr]
   if op==0x4c:
    if addr in self.hooks:
     self.hooks[addr]()
     if not calls: return
     pc=calls.pop()
    else: pc=addr
    continue
   if op in (0xa9,0xad,0xbd,0xb9,0xa5,0xb1): self.a=self.nz(v)
   elif op in (0xa2,0xae): self.x=self.nz(v)
   elif op in (0xa0,0xac,0xbc): self.y=self.nz(v)
   elif op==0xc9: self.c=self.a>=v; self.nz((self.a-v)&255)
   elif op in (0xe0,0xec): self.c=self.x>=v; self.nz((self.x-v)&255)
   elif op==0xc0: self.c=self.y>=v; self.nz((self.y-v)&255)
   elif op in (0xcd,0xdd,0xd9): self.c=self.a>=v; self.nz((self.a-v)&255)
   elif op in (0x8d,0x9d,0x99,0x85): self.m[addr]=self.a
   elif op in (0x8c,0x84): self.m[addr]=self.y
   elif op==0x8e: self.m[addr]=self.x
   elif op==0x1c: self.z=(self.a&v)==0; self.m[addr]=v&(~self.a&255)
   elif op==0x0d: self.a=self.nz(self.a|v)
   elif op in (0x49,0x4d): self.a=self.nz(self.a^v)
   elif op in (0x29,0x2d): self.a=self.nz(self.a&v)
   elif op==0x0e: self.c=bool(v&128); self.m[addr]=self.nz((v<<1)&255)
   elif op==0x2e:
    carry=self.c; self.c=bool(v&128); self.m[addr]=self.nz(((v<<1)|carry)&255)
   elif op==0x46: self.c=bool(v&1); self.m[addr]=self.nz(v>>1)
   elif op==0x66:
    carry=self.c; self.c=bool(v&1); self.m[addr]=self.nz((v>>1)|(128 if carry else 0))
   elif op in (0xee,0xce,0xfe,0xde,0xe6): self.m[addr]=self.nz((v+(1 if op in (0xee,0xfe,0xe6) else -1))&255)
   elif op in (0xe9,0xed,0xfd,0x69,0x6d,0x79,0x65,0x7d):
    adding=op in (0x69,0x6d,0x79,0x65,0x7d)
    if adding and self.d:
     result=(self.a>>4)*10+(self.a&15)+(v>>4)*10+(v&15)+int(self.c)
     self.c=result>=100; result%=100; self.a=self.nz((result//10)*16+result%10)
    else:
     result=self.a+v+int(self.c) if adding else self.a-v-(not self.c)
     self.c=result>=256 if adding else result>=0; self.a=self.nz(result&255)
   else: raise AssertionError(f'Unhandled opcode {op:02x} at {pc-1:04x}')
  raise AssertionError('routine did not return')
 def set(self,n,v): self.m[labels[n]]=v
 def get(self,n): return self.m[labels[n]]
seconds=[6,5,4,3,2,5,2,2,1,5,2,1,1,3,1,1,0,1]+[0]*3
# Normal-difficulty values verified against the arcade tables; see docs/arcade-timing.md.
cpu=CPU()
start=labels['power_durations']
assert list(struct.unpack_from('<18H',cpu.m,start))==[n*120 for n in seconds[:18]]
for hz in (50,60):
 for level,secs in enumerate(seconds):
  cpu=CPU(); cpu.set('power_refresh',hz); cpu.set('game_stage',level); cpu.run('power_activate')
  active=cpu.get('game_power'); assert bool(active)==bool(secs)
  frames=0; transitions=[]; prev=0
  while cpu.get('game_power'):
   cpu.run('power_update'); frames+=1
   colour=cpu.get('power_white')
   if colour!=prev: transitions.append(frames); prev=colour
   assert frames<=hz*6
  assert frames==secs*hz,(level,hz,frames)
  if secs:
   assert transitions and transitions[0]>=max(0,secs-256/120)*hz
  assert not cpu.get('power_white')
 # A fresh pellet restores the full timer and blue phase.
 cpu.set('game_stage',0); cpu.run('power_activate')
 for _ in range(hz*5): cpu.run('power_update')
 cpu.run('power_activate'); assert cpu.get('power_white')==0
 assert int.from_bytes(cpu.m[labels['power_ticks']:labels['power_ticks']+2],'little')==720
 print(f'{hz} Hz: assembled routines passed all 21 levels, expiry, flashing and pellet restart checks')
