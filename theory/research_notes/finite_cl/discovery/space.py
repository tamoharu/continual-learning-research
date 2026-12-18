"""Learn a response subspace over GF(2). No opcode, source wiring or input formula."""
from dataclasses import dataclass


@dataclass
class Space:
    width: int
    basis: list

    def reduce(self, w):
        c = 0
        for i, row in enumerate(self.basis):
            if w & (row & -row):
                w ^= row
                c ^= 1 << i
        return w, c

    def encode(self, w):
        residual, c = self.reduce(w)
        if residual:
            c |= 1 << len(self.basis)
            self.basis.append(residual)  # existing axes unchanged
        return c

    def decode(self, c):
        value = 0
        while c:
            low = c & -c
            value ^= self.basis[low.bit_length()-1]
            c ^= low
        return value

    def project(self, q):
        # Linear measurement q on a new response table.
        return sum(((q & v).bit_count() % 2) << i for i, v in enumerate(self.basis))


class Archive:
    def __init__(self, width=40):
        self.space = Space(width, [])
        self.history = []

    def finish(self, planes):
        # Each plane is a complete table of a single output bit.
        self.history.append(tuple(self.space.encode(v) for v in planes))

    def recover(self, t):
        return tuple(self.space.decode(c) for c in self.history[t])

    def dump(self):
        r = len(self.space.basis)
        width = self.space.width
        data = sum(row << (width*i) for i,row in enumerate(self.space.basis))
        pos = r*width
        for codes in self.history:
            for c in codes:
                data |= c << pos
                pos += r
        return bytes((width,r)) + len(self.history).to_bytes(4,'little') + data.to_bytes((pos+7)//8,'little')

    @classmethod
    def load(cls,data):
        width,r = data[:2]
        n = int.from_bytes(data[2:6],'little')
        val = int.from_bytes(data[6:],'little')
        def take(k):
            nonlocal val
            out = val & ((1<<k)-1)
            val >>= k
            return out
        archive = cls(width)
        archive.space.basis = [take(width) for _ in range(r)]
        archive.history = [tuple(take(r) for _ in range(3)) for _ in range(n)]
        return archive


class System:
    """Equations on the unknown coefficients. No examples needed after a pivot."""
    def __init__(self, space):
        self.space = space
        self.pivots = {}

    def reduce(self, q, target=0):
        row = self.space.project(q)
        while row:
            low = row & -row
            if low not in self.pivots:
                break
            a,b = self.pivots[low]
            row ^= a
            target ^= b
        return row,target

    def read(self,q):
        row,v = self.reduce(q)
        return None if row else v

    def teach(self,q,y):
        row,v = self.reduce(q,y)
        if row:
            self.pivots[row & -row] = row,v
            return True
        if v:
            raise ValueError('contradiction')
        return False

    def planes(self):
        values = [self.read(1<<i) for i in range(self.space.width)]
        if None in values:
            raise ValueError('undetermined')
        return tuple(sum(((v>>k)&1)<<i for i,v in enumerate(values)) for k in range(3))
