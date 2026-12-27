"""Run from this directory. Pass original C64 v0.1 PRG for differential checks."""
import sys
from build import raw, labels as L, MPU, Path, disk
def call(cpu, addr):
    cpu.sp=255
    cpu.stPushWord(0x1ff)
    cpu.pc=addr
    start=cpu.processorCycles
    for _ in range(20000):
        if cpu.pc==512:return cpu.processorCycles-start
        cpu.step()
    raise AssertionError(hex(cpu.pc))
def boot():
    global a,m
    a=MPU()
    m=a.memory
    m[2048:2048+len(raw)]=raw
    call(a,L['init'])
def val(k,i=0):return m[L[k]+i]
def state():return bytes(m[L['state']:L['state']+33])
def keys(s):
    for k in s:
        m[0xc000]=128+ord(k)
        call(a,L['read'])
        m[0xc000]=0
def run():
    call(a,L['tick'])
def pilots():
 keys=''
 for i in range(2):
  threats=[j for j in range(4,8) if val('ypos',j) and (j>=6)==bool(i)]
  if not threats: continue
  j=max(threats,key=lambda j:val('ypos',j))
  target=val('xpos',j)
  direction=1 if val('drift',j)==1 else -1
  for _ in range(max(0,(val('ypos',i)-val('ypos',j))//16)):
   target+=direction
   if target in (val('low',j-4),val('high',j-4)):direction=-direction
  d=target-val('xpos',i)
  if abs(d)>1:keys+=('jl' if i else 'ad')[d>0]
  if abs(d)<=5:keys+='i' if i else 'w'
 return keys
boot()
keys('WIAL')
run()
assert state()[:2]==bytes([30,118]) and state()[10:12]==bytes([195,212])
keys('SKWI')
assert val('input')==val('input',1)==0
print('Keyboard and toggles OK')
for parity in (0,1):
    boot()
    m[L['ticks']]=parity
    for i in (2,3):
        m[L['xpos']+i]=val('xpos',4)
        m[L['ypos']+i]=val('ypos',4)+8
    run()
    assert val('points',1-parity)==1 and val('remaining')==3
boot()
for _ in range(500):
    run()
    if not val('lives'):break
assert val('lives')==0
print('Breach and alternating priority OK')
boot()
if len(sys.argv)>1:
    original=Path(sys.argv[1]).read_bytes()
    cpu=MPU()
    cpu.memory[2049:2047+len(original)]=original[2:]
    call(cpu,0x9c6)
count=0
worst=0
while val('number')<5 and count<650:
    k=pilots()
    inp=[sum(v for v,c in zip((1,2,4),group) if c in k) for group in ('adw','jli')]
    m[L['input']:L['input']+2]=inp
    if len(sys.argv)>1:
        cpu.memory[0xc84:0xc86]=inp
        call(cpu,0xa2d)
    run()
    if len(sys.argv)>1:assert bytes(cpu.memory[0xc86:0xca7])==state(),count
    d=call(a,L['draw'])
    worst=max(worst,d)
    call(a,L['draw'])
    assert not any(m[8192:16384])
    count+=1
print('Replay:',count,val('number'),val('points'),val('points',1),val('lives'),'max draw cycles',worst)
assert (count,val('number'),val('points'),val('points',1),val('lives'))==(288,5,8,8,3)
# Round-trip a DOS-order boot track as the 16-sector card reads it.
track=b''.join(disk[n*256:(n+1)*256] for n in (0,7,14,6,13,5,12,4,11,3,10,2,9,1,8,15))
assert len(disk)==143360 and track[:len(raw)]==raw
assert track[0]*256>=len(raw)
print('Boot track and payload agree')
# Simulate the ROM calls and keyboard latch for a complete session.
boot()
a.pc=2049
for rom in (0xfb36,0xfc58,0xf3e2,0xfb1e):m[rom]=0x60
def until(name,key=None,pots=None):
    if key:m[0xc000]=ord(key)|128
    limit=a.processorCycles+120000
    while a.processorCycles<limit:
        if a.pc==L[name]:return
        if a.pc==0xfb1e:a.y=pots[a.x]
        if m[a.pc:a.pc+3]==[44,16,192]:m[0xc000]=0
        m[0xc019]=128 if a.processorCycles%17030<12480 else 0
        a.step()
    raise AssertionError((name,hex(a.pc)))
def line(y):
    start=1024+(y%8)*128+(y//8)*40
    return ''.join(chr((b&127) if b>=128 else ((b&63) if b&32 else (b&63)+64)) for b in m[start:start+40])
until('poll')
until('select','X')
until('poll')
assert m[0xc000]==0
assert 'ORBITAL DEFENCE' in line(1)
assert 'F R I E N D L Y' in line(5)
assert 'SPACE  KEYBOARD' in line(8)
assert 'J K L / I' in line(11)
assert 'TOGGLE FIRE' in line(13)
assert 'THREE LEAKS' in line(18)
until('loop',' ')
assert 'SHIELD +++' in line(20) and 'WAVE 01' in line(20)
assert 'Q TITLE' in line(23)
until('tick','D')
assert val('input')==2
until('loop')
assert val('xpos')==34
until('restart','R')
until('loop')
assert val('xpos')==32 and val('lives')==3
m[L['lives']]=1
m[L['ypos']+4]=221
until('waitkey')
until('poll','Q')
until('loop','P')
m[0xc061]=128
until('tick',pots=(12,201))
assert val('input')==5 and val('input',1)==2
print('Menu, motion, restart, game over, title and paddles OK')
# Hardware mixed mode hides the bottom 32 HGR lines. Check each ship separately.
for pilot in (0,1):
    boot()
    for obj in range(8):
        if obj!=pilot:m[L['ypos']+obj]=0
    call(a,L['draw'])
    lit=[]
    for y in range(192):
        base=8192+(y//64)*40+(y%8)*1024+(y//8%8)*128
        if any(m[base:base+40]):lit.append(y)
    assert len(lit)==9 and max(lit)<160,lit
print('Both pilots fit the 160 visible scanlines')
