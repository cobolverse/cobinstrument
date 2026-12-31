# SPDX-License-Identifier: MIT
"""TC-PAGE-011. Publish an exact set of reviewed, public, immutable bytes."""
from pathlib import Path
from hashlib import sha256
import tempfile
import shutil

site=Path('site')
dest=Path('build/pages')
dest.parent.mkdir(exist_ok=True)
allow={path:digest for digest,path in (line.split('  ') for line in Path('tools/site.lock').read_text().splitlines())}
files={p.as_posix() for p in site.rglob('*') if p.is_file()}
assert set(allow)==files,'Unexpected site files. Review assets before updating the lock.'
with tempfile.TemporaryDirectory(dir='build') as tmp:
    for name,digest in allow.items():
        p=Path(name)
        raw=p.read_bytes()
        assert p.resolve().is_relative_to(site.resolve()) and not p.is_symlink()
        assert sha256(raw).hexdigest()==digest, f'Site asset changed: {name}'
        target=Path(tmp)/p.relative_to(site)
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(raw)
    if dest.exists():
        shutil.rmtree(dest)
    shutil.copytree(tmp,dest)
print('Verified and packaged',len(allow),'public files')
