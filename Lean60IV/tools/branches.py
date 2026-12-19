"""Replay up to a branch, then deliberately miss a jump, flap or dodge."""
from core import *
from pathlib import Path
inputs=[]
for line in Path('tools/route.txt').read_text().splitlines():
    n,key=line.split()
    inputs.extend([key.replace('-','')]*int(n))
target=sys.argv[1]
cut={'spring':1257,'flight':1360,'wind':1712,'return':2242,'boss':3375,'drop':1173}[target]
for key in inputs[:218+cut]:
    step(key)
trace()
seen=False
for i in range(360):
    if target=='spring':
        step('l' if read('px')>748 else '')
        if read('vy')==65536-40:seen=True
        if seen and read('py')<544:break
    else:
        step('r' if target in ('wind','drop') and i<80 else '')
        if read('deaths'):seen=True;break
trace()
if target=='spring':
    assert seen and read('py')<544
else:
    assert seen
    if target=='drop':assert read('area')==5
    step('',200)
    assert read('area')==0 and read('ground') and read('deaths')==1 and not read('power')
    assert read('hp')==32 and read('seconds')>=57
print('PASS',target)
