# SPDX-License-Identifier: MIT
"""Random event coordinates and nesting, testing repeated calls."""
from random import Random
from subprocess import run
import os

rng = Random(int(os.getenv('PROP_SEED','12649')))
count = int(os.environ.get('PROP_CASES','5000'))
actions={'PROCEDURE':'declarations','FIRST':'entry','STOP':'exit','GOBACK':'exit'}
valid = [*actions,'MOVE','IF','PERFORM','ADD','DISPLAY','CONTINUE','COMPUTE','SUBTRACT']
rows = []
expected = []
for i in range(count):
    tag = rng.choice(valid+['UNKNOWN','END','','COPY','DISPLAYX'])
    d = rng.choice([0,1,15,16,17,9999])
    y = rng.choice([0,1,rng.randint(1,4096),4096,4097])
    x = rng.choice([0,1,rng.randint(1,255),255,256])
    if not tag or not (0 < y <= 4096 and 0 < x <= 255):
        status='06'
    elif d>16 or (tag in ['IF','PERFORM'] and d==16):
        status='04'
    elif d and tag in ('PROCEDURE','FIRST'):
        status='06'
    elif tag not in valid or (d and actions.get(tag)=='exit'):
        status='05'
    else:
        status='00'
    rows.append(f'{tag:32}{y:04}{x:03}{d:04}')
    action=actions.get(tag,'') if status=='00' else ''
    expected.append(f'{status}{action:12}')
result=run(['build/bin/ciprop'],input='\n'.join([str(count),*rows,'']),text=True,
           capture_output=True,check=True,timeout=10)
for case,want,got in zip(rows,expected,result.stdout.splitlines(),strict=True):
    assert want==got,(case,want,got)
print(f'{count} event properties passed')
