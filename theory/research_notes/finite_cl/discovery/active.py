"""Only reveal requested labels. Ground truth outside the learner."""
import random
from collections import Counter
import json
from finite import World, local_space, Archive, System, ALL, ORDER, OPS, PARENT


def acquire(addr, local, shared, ask, audit, rng):
    # Only the callback ask knows labels. Decide whether to ask using the row alone.
    received = []
    full = System(local)
    sparse = System(shared) if shared is not None else None
    def query(r,x):
        row = addr[r][x]
        if r in PARENT:
            row ^= addr[PARENT[r]][7]
        return row
    def get(r,x):
        q = query(r,x)
        answer = ask(r,x)
        received.append((r,x))
        full.teach(q,answer)
        return answer

    for r in 'HABC':
        for x in ORDER:
            q = query(r,x)
            if full.read(q) is None:
                y = get(r,x)
                if sparse is not None:
                    sparse.teach(q,y)
    if sparse is not None:
        for x in ORDER:
            q = query('T',x)
            if sparse.read(q) is None:
                sparse.teach(q,get('T',x))
        if audit:
            x = rng.choice([x for x in ALL if ('T',x) not in received])
            if sparse.read(query('T',x)) != get('T',x):
                sparse = None
        if sparse is not None:
            # NOT used as feedback to train shared structure.
            return sparse.planes(),len(received),False
    for x in ORDER:
        if full.read(query('T',x)) is None:
            get('T',x)
    return full.planes(),len(received),True


def test(policy):
    totals = Counter()
    for seed in range(64):
        w = World('triangular',45200+seed)
        rng = random.Random(88200+seed)
        archive = Archive()
        expected = []  # scorer only
        for _ in range(12):
            table = w.make()
            planes = w.full(table)
            archive.finish(planes)
            expected.append(table)
        local = local_space(archive.space,w.addr)
        active = archive.space
        phase = None
        streak = 0
        for t in range(64):
            if t == 32:
                w.axes[0] = w.axes[0][1:] + w.axes[0][:1]
            table = w.make()
            expected.append(table)
            def ask(r,x):
                return w.event(table,r,x)[1]
            planes,n,observed = acquire(w.addr,local,active if policy!='local' else None,
                                         ask,policy=='audit',rng)
            totals['post_lessons']+=n
            totals['counts_'+str(n)]+=1
            archive.finish(planes)
            if policy=='audit' and observed:
                if active is not None:
                    phase = Archive()
                    active = None
                    totals['alarms']+=1
                outside = any(phase.space.reduce(v)[0] for v in planes)
                streak = 0 if outside else streak+1
                phase.finish(planes)
                if streak>=4:
                    active=phase.space
                    totals['restarts']+=1
        loaded = Archive.load(archive.dump())
        for i,table in enumerate(expected):
            pred = loaded.recover(i)
            def out(r,x):
                return sum(((v & w.addr[r][x])!=0) << k for k,v in enumerate(pred))
            if i < 12:
                assert all(out(r,x)==table[r][x] for r in OPS for x in ALL)
                continue
            for r in 'HABC':
                assert all(out(r,x)==table[r][x] for x in ALL)
            bad = any(out('T',x)!=table['T'][x] for x in ALL)
            if bad:
                totals['wrong_first32' if i<44 else 'wrong_last32']+=1
            if any(out(s,out(r,x))!=table[s][table[r][x]] for r in OPS for s in OPS for x in ALL):
                totals['any_bad_composition']+=1
            totals['post_instances']+=1
    totals['initial_lessons']=64*12*40
    totals['all_lessons']=totals['initial_lessons']+totals['post_lessons']
    return totals


if __name__=='__main__':
    print(json.dumps({m:test(m) for m in ('local','trust','audit')},indent=2))
