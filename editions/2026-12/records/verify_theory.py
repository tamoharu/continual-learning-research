"""Check the finite examples and four synthetic discovery experiments in a temp directory."""
from pathlib import Path
from tempfile import TemporaryDirectory
from hashlib import sha256
import subprocess
import sys
import zipfile

base=Path(__file__).resolve().parent
hashes={s[66:]:s[:64] for s in (base/'sources.sha256').read_text().splitlines()}
with TemporaryDirectory() as folder:
    root=Path(folder)
    with zipfile.ZipFile(base.parent/'Theory-and-checks.zip') as z:
        for name in z.namelist():
            if not name.startswith('research_notes/finite_cl/'):
                continue
            if '..' in Path(name).parts or sha256(z.read(name)).hexdigest()!=hashes[name]:
                raise ValueError(name)
            z.extract(name,folder)
    finite=root/'research_notes'/'finite_cl'
    def output(where):
        return subprocess.check_output([sys.executable,'-B',where.name],cwd=where.parent)
    for path in ['check.py','construction/fixed.py','construction/check.py','construction/channel.py']:
        print(output(finite/path).decode(),end='')
    for stem in ('finite','shift','regimes','active'):
        script=finite/'discovery'/(stem+'.py')
        if output(script)!=script.with_suffix('.json').read_bytes():
            raise ValueError(f'{stem} differs from archived report')
        print(stem,'verified')
