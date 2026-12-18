"""Additional test after seeing the pairwise-difference baseline."""
import json
from collections import Counter
from finite import World, Archive, panel, trial


def change():
    results = {}
    for when in (5,6,7,8,12):
        c = Counter()
        for seed in range(64):
            w = World('triangular',42400+seed)
            a = Archive()
            old = []
            for i in range(when):
                planes = w.full(w.make())
                a.finish(planes)
                old.append(planes)
            if when == 12:
                w.mode='independent'
            for j in range(1 if when!=12 else 4):
                t = w.make()
                try:
                    n,ok = trial(w,t,a.space,3)
                except ValueError:
                    c['conflict'] += 1
                else:
                    c['correct' if ok else 'wrong'] += 1
                    c['T_lessons'] += n
                # Fresh feedback is received after the prediction, never before.
                new = w.full(t)
                a.finish(new)
                old.append(new)
                assert [a.recover(k) for k in range(len(old))] == old
                assert trial(w,t,a.space,3,True)[1]
                c['recovered_after_full_feedback'] += 1
        results[when] = c
    return results


if __name__=='__main__':
    print(json.dumps(dict(triangular=panel('triangular'),risk=change()),indent=2))
