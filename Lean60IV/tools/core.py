import ctypes as C,re,sys
core=C.CDLL("build/FreeIntv/freeintv_libretro.dylib")
lib=C.CDLL('build/pad.dylib')
lib.boot(int('movie' in sys.argv))
syms={n:int(a,16) for a,n in re.findall(r'([0-9a-fA-F]+) var_&?(\w+)',open('build/game.sym').read())}
def read(k):return lib.peek(syms[k.upper()])
def step(b='',frames=1):
    for _ in range(frames):
        send(b)
def send(b):
    lib.advance(sum(1<<i for i,k in enumerate('aj..udlrbk..ce') if k in b))
def trace():
    print(' '.join(str(read(k)) for k in 'area px py vy ground power rope hp seconds deaths tick pad'.split()),flush=True)
