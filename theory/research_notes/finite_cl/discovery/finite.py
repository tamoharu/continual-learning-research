"""Teacher outside the learner. Run from this directory, no extra dependencies."""
import json
import random
from collections import Counter
from itertools import product
from pathlib import Path
import subprocess
import sys
from space import Space, Archive, System

OPS = 'HABCT'
PARENT = dict(A='H', B='A', C='B', T='H')
ORDER = (0,1,2,4,3,5,6,7)
ALL = range(8)
N = 40


def xor(items):
    y = 0
    for x in items:
        y ^= x
    return y


class World:
    def __init__(self,mode,seed):
        self.rng = random.Random(seed)
        self.mode = mode
        a = list(range(N))
        self.rng.shuffle(a)
        self.addr = {r:[1<<u for u in a[j*8:j*8+8]] for j,r in enumerate(OPS)}
        self.s = self.rng.randrange(2)
        if mode=='triangular':
            self.axes = [self.rng.sample(range(3),3) for _ in range(3)]
        opts = {'copy':[1,2,4], 'mix':[3,5,6,7]}
        self.masks = [self.rng.choice(opts.get(mode,[1])) for _ in range(3)]

    def table(self,w):
        def f(i,x):
            z = x ^ (4 if self.s and x&3 == 3 else 0)
            return w[4*i] ^ xor(w[4*i+j+1] for j in range(3) if z & (4>>j))
        return {r:[f(i,x) for x in ALL] for i,r in enumerate(OPS)}

    def triangular(self, w):
        for j in range(3):
            w[17+j] = xor(w[5+4*i+self.axes[i][j]] for i in range(j+1))

    def make(self):
        w = [self.rng.randrange(8) for _ in range(20)]
        w[1] = self.rng.randrange(1,8)
        if self.mode == 'triangular':
            self.triangular(w)
        elif self.mode != 'independent':
            for j,mask in enumerate(self.masks):
                if self.mode == 'vary':
                    mask = self.rng.choice([1,2,4])
                w[17+j] = xor(w[5+4*j+k] for k in range(3) if mask & (1<<k))
        return self.table(w)

    def oracle(self):
        # Construct the linear support without passing it to the learner.
        sp = Space(N,[])
        for j in range(17 if self.mode in ('copy','mix','triangular') else 20):
            w = [int(i==j) for i in range(20)]
            if self.mode == 'triangular':
                self.triangular(w)
            elif self.mode in ('copy','mix'):
                for k,mask in enumerate(self.masks):
                    w[17+k] = xor(w[5+4*k+i] for i in range(3) if mask & (1<<i))
            t = self.table(w)
            sp.encode(sum(self.addr[r][i] for r in OPS for i in ALL if t[r][i]))
        return sp

    def event(self,t,r,x):
        a,y = self.addr[r][x],t[r][x]
        if r in PARENT:
            p = PARENT[r]
            a ^= self.addr[p][7]
            y ^= t[p][7]
        return a,y

    def full(self,t):
        # No functions, coordinates or per-operation labels enter System.
        m = System(Space(N,[1<<i for i in range(N)]))
        for r in OPS:
            for x in ORDER:
                m.teach(*self.event(t,r,x))
        return m.planes()


def local_space(sp,addr):
    out = Space(N,[])
    for group in addr.values():
        for row in sp.basis:
            out.encode(row & sum(group))
    return out


def matching(sp,addr,normalized):
    # Augment within-role knowledge with all empirically equal values or contrasts.
    local = local_space(sp,addr)
    m = System(local)
    seen = {}
    for group in addr.values():
        for q in group:
            if normalized:
                q ^= group[0]
            fingerprint = sp.project(q)
            m.teach(q ^ seen.setdefault(fingerprint,q), 0)
    free = Space(N,[])
    for j in range(len(local.basis)):
        if 1<<j in m.pivots:
            continue
        coeff = 1<<j
        for low,(row,_) in sorted(m.pivots.items(), reverse=True):
            if (row & coeff).bit_count()%2:
                coeff |= low
        free.encode(local.decode(coeff))
    return free


def trial(world,t,sp,stage,check_composition=False):
    m = System(sp)
    old = OPS[:stage+1]
    for op in old:
        for x in ORDER:
            m.teach(*world.event(t,op,x))
    count = 0
    asked = []
    for x in ORDER:
        a,y = world.event(t,'T',x)
        if m.read(a) is None:
            m.teach(a,y)
            count += 1
            asked.append(x)
    # Read out and detach, then test without the old predictor.
    ops = old+'T'
    result = {op:[m.read(q) for q in world.addr[op]] for op in ops}
    if any(result[r]!=t[r] for r in ops):
        return count,False
    if check_composition:
        for r,s,x in product(ops,ops,ALL):
            assert result[s][result[r][x]] == t[s][t[r][x]]
    return count,True


def recovered(sp,oracle):
    return len(sp.basis)==len(oracle.basis) and all(sp.reduce(r)[0]==0 for r in oracle.basis)


def panel(mode):
    curves = Counter()
    costs = {}
    errors = Counter()
    snapshots = {}
    for seed in range(64):
        w = World(mode,(41200 if mode=='triangular' else 40100)+seed)
        a = Archive()
        oracle = w.oracle()
        examples = []
        for k in range(1,13):
            planes = w.full(w.make())
            examples.append(planes) # evaluator only
            a.finish(planes)
            if recovered(a.space,oracle):
                curves[k]+=1
        a = Archive.load(a.dump())
        assert [a.recover(i) for i in range(12)] == examples
        sp = a.space
        options = dict(learned=sp, local=local_space(sp,w.addr), equal=matching(sp,w.addr,False),
                       contrast=matching(sp,w.addr,True), oracle=oracle,
                       free=Space(N,[1<<i for i in range(N)]))
        for j in range(4):
            t = w.make()
            for name,option in options.items():
                counts = []
                for stage in range(4):
                    try:
                        n,ok = trial(w,t,option,stage,name=='learned')
                    except ValueError:
                        errors[name+'_conflict']+=1
                        continue
                    errors[name+'_wrong']+=int(not ok)
                    counts.append(n)
                if len(counts)==4:
                    costs.setdefault(name,Counter())[str(counts)] += 1
            if seed==j==0:
                snapshots['stored_bytes'] = len(a.dump())
                snapshots['ranks']={name:len(v.basis) for name,v in options.items()}
                extra = w.full(t)
                pipe = json.dumps([a.dump().hex(),extra])
                a2 = Archive.load(a.dump())
                a2.finish(extra)
                result = subprocess.check_output([sys.executable,'-B','-c','''
import sys,json
from space import Archive
data,planes=json.load(sys.stdin)
a=Archive.load(bytes.fromhex(data))
a.finish(planes)
print(a.dump().hex())
'''],input=pipe,text=True,cwd=Path(__file__).parent)
                assert result.strip()==a2.dump().hex()
                assert [a2.recover(i) for i in range(13)]==examples+[extra]
    return dict(full_support=[curves[k] for k in range(1,13)], costs=costs, errors=errors, **snapshots)


if __name__=='__main__':
    report = {m:panel(m) for m in ('copy','mix','independent','vary')}
    print(json.dumps(report,indent=2))
