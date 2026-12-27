"""Two-pass 6502 assembler for this project's small source dialect."""
from pathlib import Path
import re
from py65.assembler import Assembler
from py65.devices.mpu6502 import MPU
asm=Assembler(MPU())
block=[]
for i in range(9):
    block += ['lda rowlo,x','sta $06','lda rowhi,x','sta $07']
    for b in (0,1):
        block += [f'ldy #{i*2+b}','lda ($08),y','ldy offset']
        if b:block.append('iny')
        block += ['eor ($06),y','sta ($06),y']
    block.append('inx')
code=Path('fire.s').read_text().replace('.blit','\n'.join(block)).splitlines()
labels={}
def value(t):
    t=t.strip()
    if t.startswith("<"):return value(t[1:])%256
    if t.startswith(">"):return value(t[1:])//256
    if t.startswith('$'):return int(t[1:],16)
    if t.isdigit():return int(t)
    name,_,offset=t.partition('+')
    if final:assert name in labels,name
    return labels.get(name,0x900)+int(offset or 0)
for final in [False,True]:
    raw=bytearray()
    for i,line in enumerate(code):
        pc=2048+len(raw)
        line=line.split(';')[0].strip()
        if not line:continue
        if ':' in line and not line.startswith('.text'):
            lab,line=line.split(':',1)
            if final:assert labels[lab]==pc
            else:assert lab not in labels,lab
            labels[lab]=pc
            line=line.strip()
        if not line:continue
        op,_,arg=line.partition(' ')
        if op=='.byte':raw.extend(value(x) for x in arg.split(','))
        elif op=='.text':raw.extend(ord(c)|128 for c in arg.strip('"'))
        elif op=='.zero':raw.extend(bytes(int(arg)))
        elif op=='.table':
            for j in range(168):
                y=max(0,j-8)
                row=0x2000+(y&7)*1024+(y//8%8)*128+y//64*40
                x=j*18//10+3
                raw.append(dict(lo=row%256,hi=row//256,col=x//7,shift=x%7*18)[arg])
        elif op=='.shape':
            for n in range(7):
                for b in bytes.fromhex(arg):
                    raw.extend([(b<<n)&127,b>>(7-n)])
        else:
            if arg and not arg.startswith('(') and arg!='a':
                m=re.fullmatch(r'(#?)([^,]+)(.*)',arg)
                v=value(m[2])
                if final and op in ('bcc','bcs','beq','bne','bmi','bpl'):
                    assert -128<=v-pc-2<=127,(i,line,v-pc-2)
                arg=m[1]+'$'+format(v,'02x')+m[3]
            raw.extend(asm.assemble(op+' '+arg,pc))
raw[0]=(len(raw)+255)//256
print(len(raw),'bytes,',raw[0],'sectors')
assert raw[0]<=16
Path('FIRE.bin').write_bytes(raw)
disk=bytearray(143360)
for n,s in enumerate([0,7,14,6,13,5,12,4,11,3,10,2,9,1,8,15]):
    disk[s*256:(s+1)*256]=raw[n*256:n*256+256].ljust(256,b'\0')
Path('Friendly-Fire.dsk').write_bytes(disk)
Path('monitor.txt').write_text('\n'.join('%X:'%(2048+i)+raw[i:i+38].hex(' ').upper() for i in range(0,len(raw),38))+'\n801G\n')
