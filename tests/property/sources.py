# SPDX-License-Identifier: MIT
"""Generated terminating sources, seeded reproducibly."""
from concurrent.futures import ThreadPoolExecutor
from random import Random
from pathlib import Path
import sys
import os
import json

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "integration"))
from program import FREE, invoke

root = int(os.getenv("PROP_SEED", "12649"))
count = int(os.getenv("PROP_CASES", "5000"))
assert 0 < count <= 999999


def check(seed):
    rng = Random(seed)
    name = f"P{rng.randrange(99999999)}".encode()
    body = FREE.replace(b"Hi.", name+b".")
    n = rng.randrange(17)
    code = b"IF 1 = 1\n"*n
    code += b'*> CALL "CI-ALT"\n' * rng.randrange(4)
    code += b'DISPLAY "Copy STOP RUN '+name+b'"\n'
    code += b"END-IF\n"*n
    bad = rng.randrange(5)==0
    if bad:
        code += rng.choice([b'CALL "ALT"\n',b'GOBACK\n',b'COPY ABC.\n'])
    body = body.replace(b"move 37", code+b"move 37")
    body = bytes(rng.choice([bytes([c]).upper(),bytes([c]).lower()])[0]
                 for c in body)
    fmt = rng.choice(['free','fixed'])
    nl = rng.choice([b'\n',b'\r\n'])
    body = b''.join((b' '*7 if fmt=='fixed' else b'') +
                    b' '*rng.randrange(1,10) + line + nl for line in body.splitlines())
    try:
        result = invoke(body,fmt,rc=5 if bad else 0)
        if not bad:
            assert json.loads(result[1])['program']==name.decode()
        return int(not bad)
    except Exception:
        print(f"Replay with PROP_SEED={seed} PROP_CASES=1 make property",file=sys.stderr)
        raise


with ThreadPoolExecutor(4) as pool:
    valid=sum(pool.map(check, range(root,root+count)))
print(f"{count} transformation properties passed, {valid} accepted, {count-valid} rejected")
