"""Perturb fixed controller sequences without reading game state."""
from jz import route,run,ROOT
import sys
def sustained(keys,duration=3):
    out=[s.strip('jab') for s in keys]
    for i,b in enumerate(keys):
        for c in 'ajb':
            if c in b and (not i or c not in keys[i-1]):
                for j in range(i,i+duration):out[j]+=c
    return out

def jitter(keys,seed,width):
    import random
    rng=random.Random(seed)
    out=[s.strip('aj') for s in keys]
    for i,b in enumerate(keys):
        for c in 'aj':
            if c in b and (not i or c not in keys[i-1]):
                start=i+rng.randint(-width,width) if i else i
                for j in range(start,start+3):
                    if c not in out[j]:out[j]+=c
    return out

def stops(keys,i,n):
    # Change only the instant the disc is released.
    out=keys[:]
    assert out[i-1] in ('l','r') and not out[i]
    if n>0:out[i:i+n]=[out[i-1]]*n
    else:out[i+n:i]=['']*(-n)
    return out

if __name__=='__main__':
    k=route()
    region=sys.argv[1]
    print('region,case,trial,result,tick,x,y,remaining')
    import contextlib,io
    def attempt(name,trial,keys):
        with contextlib.redirect_stdout(io.StringIO()):
            ok,i,s=run(region,keys)
        assert s['RATE']==(90 if region=='ntsc' else 75)
        print(region,name,trial,'win' if ok else 'death',i,s['PX'],s['PY'],s['SECONDS'],sep=',',flush=True)
    for d in (3,4,5):attempt('hold',d,sustained(k,d))
    for width in (1,2,3):
        for seed in range(12):attempt('jitter'+str(width),seed,jitter(k,seed,width))
    for i in (147,161,184,232,490,526):
        for n in (-3,-2,2,3):attempt('disc'+str(i),n,stops(k,i,n))
