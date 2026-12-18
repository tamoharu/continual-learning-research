"""Exact online learner over F_2. Input and output values are integers 0..7."""
D = 20
SIZE = (2 * (1 + D * (D + 1) // 2 + 3 * D) + 7) // 8
ROLES = 'HABCT'
DIRECT = {'H': (3,4,5), 'A': (0,6,7), 'B': (8,1,9),
          'C': (10,11,2), 'T': (0,1,2)}
DISJOINT = {**DIRECT, 'A': (12,6,7), 'B': (8,13,9), 'C': (10,11,14)}


def key(op, x, shear, wiring):
    if not 0 <= x < 8:
        raise ValueError(x)
    # x1 is the most significant bit. Only 011 and 111 change.
    z = x ^ (4 if shear and (x & 3) == 3 else 0)
    row = 1 << (15 + ROLES.index(op))
    for j, index in enumerate(wiring[op]):
        if z & (4 >> j):
            row ^= 1 << index
    return row


def reduce_row(bank, row):
    for i, pivot in enumerate(bank):
        if row & (1 << i):
            row ^= pivot
    return row


def insert(bank, row):
    """Return a new reduced basis, or None on inconsistency."""
    row = reduce_row(bank, row)
    coeff = row & ((1 << D) - 1)
    if not coeff:
        return None if row else bank
    bit = coeff & -coeff
    out = [r ^ row if r & bit else r for r in bank]
    out[bit.bit_length() - 1] = row
    return out


class Machine:
    def __init__(self, wiring=DIRECT):
        self.wiring = wiring  # fixed design, identical before/after updates
        self.banks = [[0]*D for _ in range(2)]

    def teach(self, op, x, y, other=None):
        """Observe op(x) or op(x) XOR other_op(other_x). Commit atomically."""
        if not 0 <= y < 8:
            raise ValueError(y)
        new = []
        for s, bank in enumerate(self.banks):
            a = key(op, x, s, self.wiring)
            if other is not None:
                a ^= key(*other, s, self.wiring)
            new.append(None if bank is None else insert(bank, a | (y << D)))
        if not any(b is not None for b in new):
            raise ValueError('contradictory evidence')
        self.banks = new

    def read(self, op, x):
        values = set()
        for s, bank in enumerate(self.banks):
            if bank is None:
                continue
            row = reduce_row(bank, key(op, x, s, self.wiring))
            if row & ((1 << D) - 1):
                return None
            values.add(row >> D)
        return values.pop() if len(values) == 1 else None

    def run(self, ops, x):
        """Order of execution, e.g. 'AT' calculates T(A(x))."""
        for op in ops:
            x = self.read(op, x)
            if x is None:
                break
        return x

    def compile_op(self, op):
        """Four output vectors and one bit, for stand-alone execution."""
        s, = [s for s, b in enumerate(self.banks) if b is not None]
        b = self.read(op, 0)
        if b is None:
            raise ValueError('unresolved offset')
        packed = (s << 12) | b
        for i, x in enumerate((4, 2, 1)):
            y = self.read(op, x)
            if y is None:
                raise ValueError('unresolved column')
            packed |= (b ^ y) << (3 * (i + 1))
        return packed

    def replace(self, index, value):
        """Known scope: replace ONE parameter, projecting out its previous value."""
        if not 0 <= value < 8 or not 0 <= index < D:
            raise ValueError((index, value))
        bit = 1 << index
        for s, bank in enumerate(self.banks):
            if bank is None:
                continue
            carrier = next((r for r in bank if r & bit), 0)
            result = [0]*D
            for r in bank:
                result = insert(result, r ^ carrier if r & bit else r)
            self.banks[s] = insert(result, bit | (value << D))

    def save(self):
        # Slot i has no nonzero entries before i. A 0 diagonal means empty.
        word = 0
        pos = 0
        for bank in self.banks:
            word |= int(bank is not None) << pos
            pos += 1
            for i, row in enumerate(bank if bank is not None else [0]*D):
                word |= (row >> i) << pos
                pos += D + 3 - i
        return word.to_bytes(SIZE, 'little')

    @classmethod
    def load(cls, data, wiring=DIRECT):
        if len(data) != SIZE:
            raise ValueError('bad length')
        m = cls(wiring)
        word = int.from_bytes(data, 'little')
        for s in range(2):
            live = word & 1
            word >>= 1
            rows = []
            for i in range(D):
                width = D + 3 - i
                rows.append((word % (1 << width)) << i)
                word >>= width
            m.banks[s] = rows if live else None
        return m


def execute(packed, x):
    if (packed >> 12) and (x & 3) == 3:
        x ^= 4
    y = packed & 7
    for i in range(3):
        if x & (4 >> i):
            y ^= (packed >> (3 * (i + 1))) & 7
    return y
