# SPDX-License-Identifier: MIT
"""TC-STMT-013 TC-STMT-014 Independent, seeded physical-line oracle."""
from concurrent.futures import ThreadPoolExecutor
from random import Random
from pathlib import Path
import sys
import os
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'integration'))
from statements import BOTH, instrument

def check(seed):
    rng = Random(seed)
    fixed = rng.randrange(2)
    fmt = 'fixed' if fixed else 'free'
    targets = rng.choice((BOTH,'program,perform','program,display'))
    rows = ['IDENTIFICATION DIVISION.','PROGRAM-ID. PROP.',
            'DATA DIVISION.','WORKING-STORAGE SECTION.','PROCEDURE DIVISION.']
    sites = []
    invalid = rng.randrange(6) == 0
    if invalid:
        targets = BOTH
    def emit(text):
        if rng.randrange(3)==0:
            rows.append('*> IF DISPLAY "STOP RUN"')
        rows.append(text)
        return len(rows)

    def add(depth):
        if depth:
            branch = rng.randrange(4)==0 and depth>1
            start=emit('IF 1 = 1' if branch else 'PERFORM UNTIL 1 = 1')
            add(depth-1)
            end=emit('END-IF' if branch else 'END-PERFORM')
            if not branch:
                sites.append((start,end,'perform'))
        else:
            start=emit(f'DISPLAY "PERFORM {seed}"')
            sites.append((start,start,'display'))

    add(rng.randint(1,5))
    if invalid:
        bad=emit('DISPLAY "X" CONTINUE')
    emit('GOBACK.')
    eligible=sorted(s for s in sites if s[2] in targets)
    omit=rng.sample(eligible,rng.randrange(len(eligible)))
    exclude=','.join(str(s[0]) for s in sorted(omit)) or None
    expected=[s for s in eligible if s not in omit]
    nl=rng.choice(['\r\n','\n'])
    raw=''.join(' '*(fixed*7+rng.randrange(7))+(s.lower() if rng.randrange(2) else s)
                +nl for s in rows).encode()
    try:
        if invalid:
            instrument(raw,fmt,targets,exclude,error=5,line=bad)
            return 0
        src,mp=instrument(raw,fmt,targets,exclude)
        assert [(s['first'],s['last'],s['target']) for s in mp['sites']]==expected
        assert src.count(b'CALL "COBOTEL"')==5+len(expected)*2
        assert src.count(b'MOVE CI-SAVED TO RETURN-CODE')==2+len(expected)*2
        return 1
    except Exception:
        print(f"Replay with PROP_SEED={seed} PROP_CASES=1 make property",file=sys.stderr)
        raise

count=int(os.environ.get('PROP_CASES','5000'))
root=int(os.environ.get('PROP_SEED','12649'))
assert 0<count<=999999 and __debug__
with ThreadPoolExecutor(4) as pool:
    valid=sum(pool.map(check,range(root,root+count)))
print(f'{count} statement properties passed, {valid} accepted, {count-valid} rejected')
