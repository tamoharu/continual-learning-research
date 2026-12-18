"""Learn a second three-bit input coordinate system using one learned operation."""
from itertools import product
from model import Machine, DIRECT
from check import EXAMPLE, TRANSFORMS, PROBES, truth, lesson, ALL


def linear(columns, x):
    a,b,c = columns
    return (a if x&4 else 0) ^ (b if x&2 else 0) ^ (c if x&1 else 0)


def calibrate(m, outputs):
    # Measurements are H in the second channel on 100,010,001.
    # No held-out role, ground truth P, or old lessons enter this function.
    b = m.read('H',0)
    table = [m.read('H',x) for x in (4,2,1)]
    if b is None or None in table:
        raise ValueError('insufficient H')
    slopes = [y ^ b for y in table]
    inv = {linear(slopes, i):i for i in ALL}
    if len(inv) != 8:
        raise ValueError('ambiguous coordinates')
    cols = tuple(inv[y ^ b] for y in outputs)
    if len(cols) != 3 or len({linear(cols,i) for i in ALL}) != 8:
        raise ValueError('singular second channel')
    return cols


def canonical(m, cols, x):
    # The two candidate nonlinear transforms are involutions.
    s, = [i for i, bank in enumerate(m.banks) if bank is not None]
    z = x ^ (4 if s and x&3==3 else 0)
    y = linear(cols,z)
    return y ^ (4 if s and y&3==3 else 0)


def check():
    base = Machine()
    teacher = lambda r,x: truth(EXAMPLE,1,DIRECT,r,x)
    for x in PROBES + (3,):
        base.teach(*lesson('H',x,teacher))
    count = 0
    for p in product(ALL,repeat=3):
        if len({linear(p,i) for i in ALL}) != 8:
            continue
        count += 1
        # The independent teacher uses its own P and explicit transform table.
        def second(op,x):
            return truth(EXAMPLE,0,DIRECT,op,linear(p,TRANSFORMS[1][x]))
        m = Machine.load(base.save())
        cols = calibrate(m, (second('H',x) for x in (4,2,1)))
        assert cols == p
        for k in range(4):
            if k:
                parent, op = 'HABC'[k-1:k+1]
                for x in PROBES:
                    m.teach(op, canonical(m,cols,x), second(op,x)^second(parent,7),
                            (parent, canonical(m,cols,7)))
            # Pack the learned coordinate map independently of the teacher.
            data = m.save() + sum(c << (3*i) for i,c in enumerate(cols)).to_bytes(2,'little')
            trial = Machine.load(data[:-2])
            saved = int.from_bytes(data[-2:],'little')
            restored = tuple((saved >> (3*i)) & 7 for i in range(3))
            curve = []
            for n in range(5):
                if n:
                    trial.teach(*lesson('T',PROBES[n-1],teacher))
                curve.append(sum(trial.read('T',x) is not None for x in ALL))
                if n == 4-k:
                    for r in 'HABC'[:k+1]:
                        for x in ALL:
                            cx = canonical(trial,restored,x)
                            assert trial.read(r,cx) == second(r,x)
                            assert trial.run(r+'T',cx) == teacher('T',second(r,x))
                            assert trial.read('T',x) == teacher('T',x)
            assert curve.index(8) == 4-k
    assert count == 168
    degenerate = Machine()
    for x in ALL:
        degenerate.teach('H',x,0)
    try:
        calibrate(degenerate,[0,0,0])
    except ValueError:
        pass
    else:
        raise AssertionError('singular H went undetected')
    print('verified',count,'invertible channel maps for the example, 4/3/2/1,',len(data),'bytes')


if __name__ == '__main__':
    check()
