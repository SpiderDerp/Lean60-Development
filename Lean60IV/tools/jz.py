"""Headless jzIntv controller testing via the external Classic Game Controller serial interface."""
import os,pty,subprocess,threading,time,re,select,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
V=ROOT.parent/'Intellivision/vendor'
SDK=V/'jzintv-20200712-osx-sdl2/bin'
sym={k:int(a,16) for a,k in re.findall(r'(?m)^([0-9A-F]+) (?:var_&?|label_)(\w+)',(ROOT/'build/game.sym').read_text())}
poll=int(re.search(r'pad=CONT.*?\n([0-9A-F]{4}) .*?MVI 510,R0',(ROOT/'build/game.lst').read_text(),re.S)[1],16)
class Pad:
    def __init__(self,region,movie=False):
        self.key=255
        self.count=0
        self.master,self.slave=pty.openpty()
        self.folder=ROOT/'build'/('play-'+region)
        self.folder.mkdir(exist_ok=True)
        self.p=subprocess.Popen([SDK/'jzintv','-e',SDK/'exec.bin','-g',SDK/'grom.bin','-d',"-a0",'-r0','--cgc0='+os.ttyname(self.slave),*(['-P'] if region=='pal' else []),ROOT/'dist/Lean60.rom'],cwd=self.folder,env=dict(os.environ,SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',DYLD_FRAMEWORK_PATH=str(V/'frameworks')),stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,bufsize=0)
        threading.Thread(target=self.scan,daemon=True).start()
        self.log=open(self.folder/'run.log','wb')
        self.cmd('')
    def scan(self):
        while self.p.poll() is None:
            try:
                b=os.read(self.master,1)
                os.write(self.master,bytes([82 if b==b'\0' else self.key if b==b'\2' else 255]))
                if b==b'\2':self.count+=1
            except OSError:return
    def press(self,b):
        k=255
        for c in b:k &= ~dict(r=2,l=8,j=160,a=96,b=192,u=4)[c]
        if self.key!=k:
            self.key=k
            start=self.count
            for _ in range(3000):
                if self.count>=start+3:return
                time.sleep(.0001)
            raise RuntimeError('Controller stopped polling')
    def cmd(self,s):
        if s:self.p.stdin.write((s+'\n').encode())
        out=b''
        while not out.endswith(b'> '):
            if not select.select([self.p.stdout],[],[],4)[0]:raise TimeoutError(out[-500:])
            b=os.read(self.p.stdout.fileno(),8192)
            if not b:raise RuntimeError(out[-500:])
            out+=b
        self.log.write(out)
        return out.decode(errors='replace')
    def stop(self):
        self.p.stdin.write(b'q\n')
        try:self.p.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.p.kill()
            self.p.wait()
        self.log.close()
        os.close(self.slave)
        os.close(self.master)
    def start(self,hard=False):
        self.cmd('r 400000')
        for pc in (poll,sym['DIED'],sym['VICTORY']): self.cmd('b $%X'%pc)
        self.press('b' if hard else 'j')
        return self.cmd('r')
    def state(self):
        mem={}
        for address in ('100 40','300 30'):
            for line in self.cmd('m $'+address).splitlines():
                if re.match('^[0-9A-F]{4}:',line):
                    for i,v in enumerate(line[5:].split('#')[0].replace('*','').split()):
                        mem[int(line[:4],16)+i]=int(v,16)
        return {k:mem[sym[k]] for k in 'AREA PX PY TICK PAD POWER HP DEATHS SECONDS TOTAL FRAMES RATE CHOICE'.split()}
def route():
    keys=[]
    for line in (ROOT/'tools/route.txt').read_text().splitlines():
        n,b=line.split()
        keys.extend([b.strip('-')]*int(n))
    # First gameplay sample at FreeIntv frame 204, then one per two frames.
    # jzIntv consumes this stream at the ROM's actual controller polls.
    return keys[204::2]
def run(region,keys,movie=False,verbose=False,hard=False):
    p=Pad(region,movie)
    try:
        if movie:p.cmd('vm')
        p.start(hard)
        for i,b in enumerate(keys):
            p.press(b.replace("a","b") if hard else b)
            out=p.cmd('r')
            if f'breakpoint at ${poll:04X}' not in out:
                win=f'breakpoint at ${sym["VICTORY"]:04X}' in out
                result=p.state()
                print(region,i,'WIN' if win else 'FAIL',result,flush=True)
                if movie:
                    p.press('')
                    p.cmd('r 130000')
                    p.cmd('vs')
                    p.cmd('vm')
                return win,i,result
            if verbose and (i%100==0 or 'j' in b):print(i,b,p.state())
        raise RuntimeError('Route ended early')
    finally:p.stop()
if __name__=='__main__':
    region=sys.argv[1]
    assert region in ('ntsc','pal')
    win,i,state=run(region,route(),'movie' in sys.argv,'trace' in sys.argv,'hard' in sys.argv)
    assert win and state['RATE']==(75 if region=='pal' else 90)
    assert state['DEATHS']==state['HP']==0 and state['SECONDS']>0
