"""Find a route with external gamepad input. No state writes."""
from core import *
from itertools import groupby
buttons=[]
def step(b=''):
    buttons.append(b or '-')
    send(b)
for i in range(200):step()
for i in range(8):step('j')
for i in range(10):step()
def play():
    prev=-1
    hold=0
    since=0
    last=""
    n=0
    targets=[(153,328),(180,304),(156,280),(180,256),(156,240),(210,216)]
    for i in range(6000):
        a,x,y,g,p,r,hp,t,d,vy=[read(k) for k in 'area px py ground power rope hp tick deaths vy'.split()]
        if d or a>=4:trace();break
        if t!=prev:
            prev=t
            b=''
            if a==0:
                if n==0 and y==344 and x==90 and t<115:b=''
                elif y<300 and x<80:b='r' if x<48 else ''
                elif n<len(targets):
                    tx,ty=targets[n]
                    if g and y==ty:
                        n+=1
                        if n<len(targets):tx,ty=targets[n]
                    if g and (n or x>=100):b='j'
                    if n==len(targets):b=''
                    b+= 'r' if x<tx else 'l' if x>tx+1 else ''
                else:
                    b='r'
                    if not r and p and (x in range(288,292) or 384<=x<=391 or 468<=x<=474):b+='a'
                    if r and (368<=x<376 or 451<=x<459 or x>=528):b+='a'
                    if x>610:
                        tx=next((v for v in [676,732,764,804,836] if v>x or (v==x and not g)),836)
                        b=('r' if x<tx else '')+('j' if g else '')
            if a==1:
                b='l'
                if not p and x<770 and x>746 and g:b+='j'
                if p and y>526 and vy<100:b+='a'
            if a==2:
                if y<800:
                    b='r' if x<563 else ''
                    if g and x==25 and t<83:b='l'
                    elif g and not (216<=x<238 or 416<=x<438):b+='j'
                else:
                    tx=next((v for v in [524,468,428,380,340,300,260,228,188,156,124,84,68] if v<x or (v==x and not g)),68)
                    b='l' if x>tx and y>=810 else ''
                    if g:b+='j'
                    if g and x==340 and 77<t%128<107:b=''
            if a==3:
                b='r' if x<420 or not hp else ''
                if hp and x>=420 and since>=13:b+='a'
                if 431<read('enemy')<460 and g:b='j'
            since+=1
            if hold:
                b=b.strip('ja')+last
                hold-=1
            elif b.endswith(('j','a')) or b.startswith('j'):
                last='j' if 'j' in b else 'a'
                hold=3
                since=0
            if t%8==0 or 'j' in b or 'a' in b:print(i,b,end=' ');trace()
        step("".join(sorted(b)))
    for _ in range(125):step()
    assert read("area")==4 and read("hp")==0 and read("deaths")==0
play()

with open('tools/route.txt','w') as f:
    for key,run in groupby(buttons):
        print(sum(1 for _ in run),key,file=f)
