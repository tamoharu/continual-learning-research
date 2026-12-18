"""Tight 52-bit construction for the fixed 18-lessons curriculum only."""
# Positions 0:12 are the learned columns, 12:17 are offsets H,A,B,C,T.
COLS = ((3,4,5), (0,6,7), (8,1,9), (10,11,2), (0,1,2))
ORDER = [(0,x) for x in (0,1,2,4,3)] + [
    (r,x) for r in (1,2,3) for x in (0,1,2,4)] + [(4,0)]


def get(state, i):
    return (state >> (3*i)) & 7


def apply(state, op, x):
    if state >> 51 and x&3 == 3:
        x ^= 4
    y = get(state,12+op)
    for mask, j in zip((4,2,1), COLS[op]):
        if x & mask:
            y ^= get(state,j)
    return y


def step(state, t, observed):
    """t=0..17 is the public count of previous lessons. Declared family only."""
    op,x = ORDER[t]
    if t == 4:  # At this point the nonlinear selector is still zero.
        delta = observed ^ apply(state,0,x)
        if not get(state,3) or delta not in (0,get(state,3)):
            raise ValueError('invalid calibration')
        return state | (int(delta != 0) << 51)
    if op:
        parent = 0 if op == 4 else op-1
        observed ^= apply(state,parent,7)
    if x == 0:
        slot = 12 + op
    else:
        slot = COLS[op][{4:0,2:1,1:2}[x]]
        observed ^= get(state,12+op)
    # Each slot is assigned exactly once on the declared curriculum.
    return state | (observed << (3*slot))


def verify():
    from check import EXAMPLE, truth, lesson
    from model import Machine, DIRECT, ROLES
    from random import Random
    rng = Random(20261217)
    cases = [EXAMPLE] + [[rng.randrange(8) for _ in range(20)] for _ in range(64)]
    for w in cases:
        if not w[3]:
            w[3] = 1
        for s in (0,1):
            teacher = lambda r,x: truth(w,s,DIRECT,r,x)
            state = 0
            general = Machine()
            for t,(op,x) in enumerate(ORDER):
                event = lesson(ROLES[op],x,teacher)
                state = step(state,t,event[2])
                assert state.bit_length() <= 52
                state = int.from_bytes(state.to_bytes(7,'little'),'little')
                general.teach(*event)
                known = sum(t+1 >= when for when in (5,9,13,17,18))
                for r in range(known):
                    for i in range(8):
                        a = apply(state,r,i)
                        assert a == general.read(ROLES[r],i) == teacher(ROLES[r],i)
                        for u in range(known):
                            assert apply(state,u,a) == teacher(ROLES[u],a)
            assert [get(state,i) for i in range(17)] == w[:12] + w[15:]
            assert state >> 51 == s
    print('52-bit construction: checked 18 steps and compositions in',2*len(cases),'worlds')


if __name__ == '__main__':
    verify()
