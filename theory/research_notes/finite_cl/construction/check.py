"""Finite checks, no external data. The teacher never enters the machine state."""
import json
import random
from itertools import product
from subprocess import check_output
import sys
from pathlib import Path
from model import Machine, execute, DIRECT, DISJOINT, ROLES, SIZE

# Independent explicit truth table of the two input transforms.
TRANSFORMS = [range(8), (0, 1, 2, 7, 4, 5, 6, 3)]
EXAMPLE = [3,5,7,4,2,1,6,4,1,2,6,2,3,5,7,5,1,3,6,2]
PROBES = (0, 1, 2, 4)
ALL = range(8)


def truth(w, shear, wiring, op, x):
    z = TRANSFORMS[shear][x]
    v = w[15 + ROLES.index(op)]
    for j, column in enumerate(wiring[op]):
        if f'{z:03b}'[j] == '1':
            v ^= w[column]
    return v


def lesson(op, x, teacher):
    parent = {'A':'H','B':'A','C':'B','T':'H'}.get(op)
    y = teacher(op, x)
    return (op, x, y ^ teacher(parent, 7), (parent, 7)) if parent else (op, x, y)


def evaluate(m, names, teacher):
    for r in names:
        for x in ALL:
            assert m.read(r,x) == teacher(r,x)
            for s in names:
                assert m.run(r+s, x) == teacher(s, teacher(r,x))


def independent_update(data, observations, wiring):
    payload = json.dumps([data.hex(), observations, wiring == DIRECT])
    return bytes.fromhex(check_output([sys.executable, '-B', '-c', '''
import json, sys
from model import Machine, DIRECT, DISJOINT
data, obs, shared = json.loads(sys.stdin.read())
m = Machine.load(bytes.fromhex(data), DIRECT if shared else DISJOINT)
for step in obs:
    m.teach(*step)
print(m.save().hex())
'''], cwd=Path(__file__).parent, input=payload, text=True))


def check_case(w, shear, wiring, restart=False):
    teacher = lambda op, x: truth(w, shear, wiring, op, x)
    m = Machine(wiring)
    counts, curves = [], []
    for stage, name in enumerate('HABC'):
        for x in PROBES + ((3,) if name == 'H' else ()):
            m.teach(*lesson(name, x, teacher))
        assert m.banks[1-shear] is None
        names = ROLES[:stage+1]
        evaluate(m, names, teacher)
        data = m.save()
        assert len(data) == SIZE
        trial = Machine.load(data, wiring)
        assert trial.save() == data
        events = [lesson('T', x, teacher) for x in PROBES]
        curve = []
        optimal = 4 - stage if wiring == DIRECT else 4
        for k in range(5):
            if k:
                trial.teach(*events[k-1])
            outs = [trial.read('T',x) for x in ALL]
            assert all(v is None or v == teacher('T',x) for x,v in enumerate(outs))
            n = sum(v is not None for v in outs)
            curve.append(n)
            evaluate(trial, names, teacher)
            if k == optimal:
                packed = trial.compile_op('T')
                assert packed < 2**13
                assert all(execute(packed, x) == teacher('T',x) for x in ALL)
                evaluate(trial, names+'T', teacher)
                if restart:
                    assert independent_update(data,events[:k],wiring) == trial.save()
                if stage == 3:
                    revised = w.copy()
                    revised[19] ^= 1
                    updated = Machine.load(trial.save(), wiring)
                    updated.replace(19, revised[19])
                    evaluate(updated, ROLES, lambda op,x: truth(revised,shear,wiring,op,x))
        counts.append(curve.index(8))
        curves.append(curve)
    assert counts == ([4,3,2,1] if wiring == DIRECT else [4]*4)
    # Full relative data without an absolute anchor never resolves an individual role.
    cut = Machine(wiring)
    for op in 'ABCT':
        for x in ALL:
            cut.teach(*lesson(op, x, teacher))
    assert all(cut.read(op,x) is None for op in ROLES for x in ALL)
    # Restoring just H after the other lessons must recover all roles.
    for x in ALL:
        cut.teach(*lesson('H',x,teacher))
    evaluate(cut, ROLES, teacher)
    original = cut.save()
    try:
        cut.teach('H', 0, teacher('H',0)^1)
    except ValueError:
        assert cut.save() == original
    else:
        raise AssertionError('conflict went undetected')
    return counts, curves


def verify_projection():
    # A relation known without either endpoint. Resetting one endpoint must
    # not turn an unknown into a fabricated assertion about the other.
    m = Machine()
    m.teach('A', 0, 2, ('H',0))
    m.teach('B', 0, 3, ('H',0))
    m.replace(15,4)
    assert m.read('H',0) == 4 and m.read('A',0) is None
    m.teach('A',0,7)
    assert m.read('B',0) == (7^2^3)


if __name__ == '__main__':
    verify_projection()
    for wiring in (DIRECT, DISJOINT):
        print('shared' if wiring == DIRECT else 'disjoint', check_case(EXAMPLE,1,wiring,True))
    rng = random.Random(20261217)
    for _ in range(64):
        w = [rng.randrange(8) for _ in range(20)]
        w[3] = rng.randrange(1,8)
        for s, wiring in product((0,1),(DIRECT, DISJOINT)):
            check_case(w,s,wiring)
    print('passed: 64 additional parameter draws x 2 transforms x 2 wirings,', SIZE, 'bytes')
