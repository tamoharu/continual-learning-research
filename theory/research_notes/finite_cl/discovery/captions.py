"""Causal coding of speaker flags from anonymous caption flags. No QA labels."""
import json
import math
import re
import hashlib
from pathlib import Path
from itertools import combinations
from struct import pack, unpack
from collections import defaultdict

BASE = Path(__file__).resolve().parent
DATA = BASE.parents[2]/'data/prepared/events.json'
PEOPLE = ('Alice','Katrina','Lucia','Shure','Tasha')
PERM = (2,4,0,1,3)
SPEAKER = re.compile(r'^发言：\s*([A-Za-z]+)\s*[:：]')
MASKS = [sum(1<<i for i in ids) for n in (0,1,2,5) for ids in combinations(range(5),n)]
COUNT = sum(4 << m.bit_count() for m in MASKS)
OFFSET = {}
p = 0
for m in MASKS:
    OFFSET[m] = p
    p += 4 << m.bit_count()
def index(x, m):
    return sum(((x>>i)&1) << (m & ((1<<i)-1)).bit_count() for i in range(5) if m & (1<<i))
KEYS = [[OFFSET[m] + 4*index(x,m) for m in MASKS] for x in range(32)]


class Coder:
    def __init__(self, counts=None):
        self.counts = [0]*COUNT if counts is None else list(counts)
        self.logp = []
        for m in MASKS:
            start = OFFSET[m]
            self.logp.append(sum(math.lgamma(self.counts[i]+.5)+math.lgamma(self.counts[i+1]+.5)
                        -math.lgamma(self.counts[i]+self.counts[i+1]+1)-math.log(math.pi)
                        for i in range(start,start+(4<<m.bit_count()),2)))

    def predict(self,x,prev):
        probs = []
        for base in KEYS[x]:
            i = base+2*prev
            n0,n1 = self.counts[i:i+2]
            probs.append((n1+0.5)/(n0+n1+1))
        peak = max(self.logp[:-1])
        weights = [math.exp(z-peak) for z in self.logp[:-1]]
        mix = sum(p*w for p,w in zip(probs,weights))/sum(weights)
        return probs,mix

    def update(self,x,prev,y,probs):
        for j,base in enumerate(KEYS[x]):
            self.counts[base+2*prev+y] += 1
            self.logp[j] += math.log(probs[j] if y else 1-probs[j])


def events(data):
    last,prev = None, [0]*5
    for row in data:
        lines = row['text'].splitlines()
        seen = '\n'.join(l for l in lines if l.startswith('画面：'))
        speakers = {m[1] for line in lines if (m:=SPEAKER.match(line))}
        x = sum(1<<i for i,p in enumerate(PERM) if PEOPLE[p] in seen)
        y = [int(name in speakers) for name in PEOPLE]
        if (row['day'],row['start'])!=last:
            prev = [0]*5
        yield row['day'], x, prev, y
        prev,last = y,(row['day'],row['end'])


def save(models):
    return b''.join(pack('<'+'H'*COUNT,*m.counts) for m in models)


def restore(state):
    return [Coder(unpack('<'+'H'*COUNT,state[i:i+2*COUNT])) for i in range(0,len(state),2*COUNT)]


def demo():
    data = json.loads(DATA.read_text())
    stream = iter(events(data))
    models = [Coder() for _ in range(5)]
    train=0
    for e in stream:
        day,x,prev,y=e
        if day>4:
            first=e
            break
        train+=1
        for i,model in enumerate(models):
            ps,_ = model.predict(x,prev[i])
            model.update(x,prev[i],y[i],ps)
    state=save(models)
    reloaded=restore(state)
    assert save(reloaded)==state
    for a,b in zip(models,reloaded):
        assert max(abs(u-v) for u,v in zip(a.logp,b.logp))<1e-6
    best_one = [max(range(1,6),key=lambda j:m.logp[j])-1 for m in models]
    out = {'data_sha256':hashlib.sha256(DATA.read_bytes()).hexdigest(),
           'channels':PERM,'expected':[PERM.index(i) for i in range(5)],'single_column':best_one,
           'mix_best_mask':[MASKS[max(range(16),key=lambda j:m.logp[j])] for m in models],
           'train':train,'test':len(data)-train,'state_bytes_including_full':len(state)}
    from itertools import chain
    collectors=defaultdict(lambda: defaultdict(list))
    for day,x,prev,y in chain([first],stream):
        for i,(frozen,online) in enumerate(zip(reloaded,models)):
            ps,p = frozen.predict(x,prev[i])
            ops,op = online.predict(x,prev[i])
            matched=PERM.index(i)
            pred={'lag':ps[0],'mix':p,'same':ps[1+matched],'shift':ps[1+(matched+1)%5],
                  'full':ps[-1],'best_one':ps[1+best_one[i]],'online_mix':op,
                  'online_lag':ops[0],'online_same':ops[1+matched]}
            for name,prob in pred.items():
                loss=-math.log2(prob if y[i] else 1-prob)
                for subset in ('all','day'+str(day),'speaker'+str(i)):
                    collectors[subset][name].append(loss)
            online.update(x,prev[i],y[i],ops)
    out['bits']={s:{k:round(sum(v)/len(v),6) for k,v in scores.items()}
                 for s,scores in collectors.items()}
    out['total_bit_saving_vs_lag']=round(sum(collectors['all']['lag'])-sum(collectors['all']['mix']),2)
    return out


if __name__=='__main__':
    print(json.dumps(demo(),indent=2))
