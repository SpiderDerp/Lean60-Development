"""Cold boot then play from a fixed controller log. Check results after playback."""
from core import *
from pathlib import Path

route=[(int(n),b.replace('-','')) for n,b in (line.split() for line in Path('tools/route.txt').read_text().splitlines())]
def replay(hard=False):
    frames=0
    for index,(length,buttons) in enumerate(route):
        if hard:
            buttons='b' if index==1 else buttons.replace('a','b')
        step(buttons,length)
        frames+=length
    lib.snap()
    trace()
    assert read('choice')==1+hard
    assert read('area')==4 and read('deaths')==0 and read('hp')==0
    assert read('seconds')>0
    print('WIN', 'Hard' if hard else 'Easy',frames,'frames',read('total'),'seconds',flush=True)

if 'keypad' in sys.argv:
    step('',200)
    step('k',8)
    step('',170)
    trace()
    assert read('choice')==1 and read('ground')
    print('PASS keypad 1')
elif 'retry' in sys.argv:
    step('',200)
    step('j',8)
    step('',10)
    step('r',44)
    assert read('deaths')==1
    step('',210)
    trace()
    assert read('area')==0 and read('ground')
    step('u',10)
    assert read('ground') and read('py')==344
    step('ur',6)
    assert read('ground')
    step('j',6)
    assert not read('ground') and read('py')<344
    step('',100)
    step('e',30)
    step('',250)
    trace()
    assert read('deaths')==2 and read('ground')
    step('',4900)
    assert read('deaths')==2
    step('',380)
    assert read('deaths')==3 and read('seconds')>=58
    step('c',20)
    step('',40)
    step('b',8)
    step('',40)
    trace()
    assert read('choice')==2 and read('deaths')==0
    print('PASS death, disc, upper jump, Enter, timeout, Clear, Hard')
else:
    replay('hard' in sys.argv)
    if 'twice' in sys.argv:
        step('j',10)
        step('',65)
        replay(True)
