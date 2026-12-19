"""Flatten the Unity scene into STIC cards. Preserve the connected areas,
packing the unused vertical space between portal pairs out of the ROM."""
from pathlib import Path
import math,re
root=Path(__file__).resolve().parents[2]/'Assets'
names={re.search(r'guid: (\w+)',p.read_text())[1]:p.name.split('.')[0] for p in (root/'Prefabs').rglob('*.prefab.meta')}
grid=[[0]*128 for _ in range(124)]
def fill(x,y,w,h,v):
    for r in range(y,y+h):
        for c in range(x,x+w):
            if 0<=c<128 and 0<=r<124: grid[r][c]=v
def rnd(x): return math.floor(x+.5)
for block in (root/'Scenes/Level.unity').read_text().split('--- !u!1001 ')[1:]:
    block=block.split('--- !u!')[0]
    kind=names.get(re.search(r'm_SourcePrefab: .*?guid: (\w+)',block)[1])
    props=dict(re.findall(r'propertyPath: (.*?)\n +value: (.*)',block))
    def get(k,d=0):return float(props.get('m_Local'+k,d))
    x=get('Position.x')+8
    y=get('Position.y')
    if -115<y<-85: continue
    origin=44 if y>-4 else 52 if y>-36 else 40 if y>-85 else -9
    w,h=abs(get('Scale.x',1)),abs(get('Scale.y',1))
    if kind in ('Platform','BreakableBlock','SpikeHazard'):
        v={'Platform':1,'BreakableBlock':3,'SpikeHazard':2}[kind]
        if h>5: v=4
        if y>24 and w<1: v=5
        # Give narrow pillars a full landing card and keep spike tips below them.
        width=max(1,rnd(w))
        row=rnd(origin-y-h/2)
        if kind=='SpikeHazard' and 10<y<11: row=33
        fill(rnd(x-width/2),row,width,max(1,rnd(h)),v)
# Tile-rounding fixes at the stair landing and transitions.
fill(22,27,16,1,1)
fill(2,43,12,1,1)
fill(18,41,2,1,1)
fill(103,32,1,1,1)
fill(102,33,3,1,7)
# Leave enough air for the full height of the ship between spike tips.
for c in (57,63,70,75):
    fill(c,63,1,4,0)
fill(84,68,6,1,1)
fill(93,73,1,1,1)
fill(0,48,31,1,2)
fill(0,78,110,1,2)
fill(0,106,62,1,2)
fill(5,114,5,1,1)
fill(60,106,8,1,2)
fill(73,106,11,1,2)
fill(0,123,105,1,2)
# Gates, pickups, bounce pad, wind streaks and goal.
for x,y,v in [(36,26,6),(104,31,7),(102,67,7),(84,67,8),(93,72,9),(41,66,7),(1,95,7),(8,113,7),(6,118,7),(10,118,10),(75,118,11)]:
    fill(x,y,1,1,v)
for x in range(7,60,7):fill(x,91,1,1,12)
# Use a dark sparse background. Only foreground cards participate in collision.
palette=[0,0x807,0x80a,0x813,0x81b,0x826,0x1829,0x1837,0x83d,0x846,0x1849,0x1857,0x859]
Path('build').mkdir(exist_ok=True)
def background(x,y):
    if (x*93+y*41)%61==0:return 0x1865
    # Repeating wave based on the WebGL music visualizer.
    wave=(0,1,2,3,3,3,2,1,0,-1,-2,-3,-3,-3,-2,-1)
    if (y+wave[x%16])%15==0:return 0x918+(0 if x%3 else 1)
    return 0
with open('build/map.txt','w') as out,open('world.bas','w') as f:
    print(' SEGMENT 2\nterrain:',file=f)
    for y,row in enumerate(grid):
        print('%3d'%y,''.join(' #^=|*GPSTUC>'[v] for v in row[:110]),file=out)
        for x in range(0,128,16):
            print(' DATA '+','.join(str(palette[v] if v else (background(i,y))) for i,v in enumerate(row[x:x+16],x)),file=f)
    print(' SEGMENT 0',file=f)
with open('world.bas','a') as f:
    print(' SEGMENT 1\narena:',file=f)
    for y in range(111,122):
        for x in range(0,128,16):
            def back(i):
                if y>=118:return palette[grid[y][i]]
                if (i+y*3)%13==0:return 0x1865
                return 0
            print(' DATA '+','.join(str(back(i)) for i in range(x,x+16)),file=f)
    print(' SEGMENT 0',file=f)

with open('world.bas','a') as f:
    print(' SEGMENT 1\ntraproom:',file=f)
    for y in range(11):
        print(' DATA '+','.join(str(palette[7 if x==9 and y==1 else 2 if y==9 else 0]) for x in range(20)),file=f)
    print(' SEGMENT 0',file=f)
