"""Exhaust all old/new histories for a 7-bit memory, with public time."""
from collections import Counter
from fractions import Fraction
from math import ceil, log2


def syndrome(word):
    s = 0
    for position in range(1, 8):
        if word & (1 << (position - 1)):
            s ^= position
    return s


def nearest(word):
    s = syndrome(word)
    return word if s == 0 else word ^ (1 << (s - 1))


def check():
    # Store one of 16 codeword indices, then append three incoming bits.
    codebook = [w for w in range(128) if syndrome(w) == 0]
    assert len(codebook) == 16
    index = {w: i for i, w in enumerate(codebook)}
    losses = Counter()
    naive = Counter()
    for old in range(128):
        for new in range(8):
            state = old
            for t in range(3):
                if t == 0:
                    state = index[nearest(state)]
                state = 2 * state + ((new >> (2 - t)) & 1)
                assert state < 128
                assert state % (2 ** (t + 1)) == new >> (2 - t)
            assert state % 8 == new
            reconstructed = codebook[state >> 3]
            losses[(old ^ reconstructed).bit_count()] += 1
            naive[(old & 7).bit_count()] += 1
    total = 128 * 8
    assert losses[0] == 128 and losses[1] == total - 128
    for method, hist in [('Hamming', losses), ('overwrite', naive)]:
        errors = sum(e * count for e, count in hist.items())
        print(method, sorted(hist.items()), 'old accuracy', 1 - Fraction(errors, total * 7))
    print('new accuracy', Fraction(total, total))
    # Independent, uniform bit targets and mean error at most 10 percent.
    p = 0.1
    h = -p * log2(p) - (1 - p) * log2(1 - p)
    print('minimum necessary bits for 1000 targets at 90% accuracy', ceil(1000 * (1-h)))


if __name__ == '__main__':
    check()
