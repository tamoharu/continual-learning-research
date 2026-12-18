"""Unannounced change. All complete feedback arrives AFTER scoring predictions."""
import json
import copy
from collections import Counter,defaultdict
from finite import Archive, World, trial, local_space


def run():
    totals = defaultdict(Counter)
    segments, sizes, times = [], [], []
    for seed in range(64):
        w = World('triangular',43700+seed)
        archive = Archive()
        history = []  # evaluator
        # The same stability test runs from the first table.
        parts = [Archive()]
        streak = 0
        for step in range(44):
            if step==12:
                w.axes[0] = w.axes[0][1:] + w.axes[0][:1]
            t = w.make()
            if step==12:
                static = copy.deepcopy(archive.space)
                local = local_space(static,w.addr)
            if step>=12:
                candidates = {'static':static, 'pool':archive.space, 'local':local,
                              'split':parts[-1].space if streak>=4 else local}
                for name,sp in candidates.items():
                    n,ok = trial(w,t,sp,3,True)
                    for cut in ('all','early' if step<32 else 'late'):
                        c = totals[name+'_'+cut]
                        c['count']+=1
                        c['lessons']+=n
                        c['errors']+=int(not ok)
                        c['one_and_correct']+=int(n==1 and ok)
            planes = w.full(t)
            history.append(planes)
            archive.finish(planes)
            outside = any(parts[-1].space.reduce(v)[0] for v in planes)
            if outside and streak>=4:
                times.append(step)
                parts.append(Archive())
            streak = 0 if outside else streak+1
            parts[-1].finish(planes)
        for banks in ([archive],parts):
            stored = [Archive.load(a.dump()) for a in banks]
            assert [a.recover(i) for a in stored for i in range(len(a.history))]==history
        segments.append(len(parts))
        sizes.append((len(archive.dump()),sum(len(a.dump()) for a in parts)))
    return dict(metrics=totals, segment_counts=Counter(segments), cut_after=Counter(times),
                archive_bytes_pool_split=Counter(str(s) for s in sizes))


if __name__=='__main__':
    print(json.dumps(run(),indent=2))
