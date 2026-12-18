"""Read three learned equations in the original symbols. No generator parameters."""
from finite import World, Archive, xor


def explain(space, addr):
    cols = [(r,x) for r in 'ABC' for x in (4,2,1)]
    def signature(r,x):
        return space.project(addr[r][x]^addr[r][0])
    for target in (4,2,1):
        solutions = []
        for mask in range(1<<len(cols)):
            part = [k for i,k in enumerate(cols) if (mask >> i)&1]
            if xor(signature(*k) for k in part)==signature('T',target):
                solutions.append(part)
        assert len(solutions)==1
        print(f'dT({target:03b}) = '+' XOR '.join(f'd{r}({x:03b})' for r,x in solutions[0]))


if __name__=='__main__':
    w = World('triangular',41200)
    archive = Archive()
    for _ in range(12):
        archive.finish(w.full(w.make()))
    explain(archive.space,w.addr)
