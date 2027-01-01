# SPDX-License-Identifier: MIT
"""Acceptance and differential evidence for the statement instrumentation modes."""
import json
from pathlib import Path
import re
import subprocess as sp
from tempfile import TemporaryDirectory

from program import BENCH, CLI, FREE, ROOT, compile_job, run_job

SORTER = (ROOT / 'examples/sorter.cbl').read_bytes()
BOTH = 'program,perform,display'


def instrument(raw=SORTER, fmt='fixed', targets=BOTH, exclude=None, error=0, line=0):
    with TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        inp, out = tmp / 'old', tmp / 'new'
        inp.write_bytes(raw)
        args = [CLI, '--output', out, '--instrument='+targets, '--format='+fmt, '--source', inp]
        if exclude is not None:
            args.insert(1, '--exclude-lines='+exclude)
        p = sp.run(args, timeout=8, capture_output=True)
        assert p.returncode == error and not p.stdout, (raw[:120], p)
        if error:
            assert p.stderr == f'CI-0{error} line={line}\n'.encode(), p
            assert set(tmp.iterdir()) == {inp} and inp.read_bytes() == raw
            return
        assert not p.stderr
        src = out.read_bytes()
        mapping = json.loads((tmp / 'new.map.json').read_bytes())
        assert mapping['version'] == 2 and mapping['format'] == fmt
        assert list(sorted(mapping)) == ['format', 'lines', 'program', 'sites', 'version']
        original = []
        anchors = {}
        for i, (text, row) in enumerate(zip(src.splitlines(True), mapping['lines'], strict=True), 1):
            assert row['out'] == i and row['in'] == len(original)+1
            if row['kind'] == 'source':
                original.append(text)
            else:
                assert text.startswith(b'       ') and len(text.rstrip()) <= 72
                assert text.endswith(b'\r\n') == raw.endswith(b'\r\n')
                anchors.setdefault(row['kind'], set()).add(row['in'])
        assert b''.join(original) == raw
        for site in mapping['sites']:
            assert set(site) == {'target','first','last','name'}
            assert site['name'] == site['target'].upper()+'.L'+str(site['first'])
            assert site['first'] in anchors[site['target']+'-open']
            assert site['last']+1 in anchors[site['target']+'-end']
        return src, mapping


def boundaries():
    # TC-STMT-001 The real CLI captures are checked again in make site-check.
    for name in ('sorter', 'postage'):
        ref = json.loads((ROOT / f'site/data/{name}.json').read_bytes())
        with TemporaryDirectory() as tmp:
            out = Path(tmp) / 'new'
            sp.run([CLI,'--format='+ref['format'],'--instrument=program',
                    '--source',ROOT / f'examples/{name}.cbl','--output',out],check=True)
            assert out.read_bytes() == ref['instrumented'].encode()
            assert (Path(tmp)/'new.map.json').read_bytes() == ref['mapping'].encode()
    # TC-STMT-005 TC-STMT-006 TC-STMT-007
    for bad in ('','0','-1','01','4097','12 ','1,','1,,2','12,10','10,10',','.join(map(str,range(1,34)))):
        instrument(exclude=bad,error=2)
    for bad in ('program,display,perform','perform','display','program,display,display','program,sql','program,display '):
        instrument(targets=bad,error=2)
    instrument(targets='program',exclude='10',error=2)
    for line in (1,9,11,4096):
        instrument(exclude=str(line),error=5,line=line)
    instrument(exclude='10,12,18',error=5)
    instrument(FREE,'free',error=5)
    for boundary in (b'DISPLAY "X".', b'DISPLAY "X" CONTINUE', b'DISPLAY "X"\n.',
                     b'CONTINUE DISPLAY "X"'):
        instrument(FREE.replace(b'move 37',boundary+b'\nmove 37'),'free',error=5,line=6)
    instrument(FREE.replace(b'move 37', b'DISPLAY "X".\nDISPLAY "Y"\nmove 37'),'free',exclude='6')
    # TC-STMT-009 TC-STMT-013 TC-STMT-014
    many = lambda n: FREE.replace(b'move 37',b'DISPLAY 1\n'*n+b'move 37')
    assert len(instrument(many(32),'free')[1]['sites']) == 32
    instrument(many(33),'free',error=4,line=38)
    assert len(instrument(many(33),'free',exclude=','.join(map(str,range(6,38))))[1]['sites'])==1
    result = instrument()
    assert result == instrument()
    assert [(s['first'],s['last']) for s in result[1]['sites']] == [(10,17),(12,15),(18,18)]
    instrument(result[0],error=5,line=8)
    for bad in (b'CALL "X"',b'STOP RUN',b'EXEC SQL COMMIT END-EXEC',b'COPY X.'):
        instrument(FREE.replace(b'move 37',bad+b'\nmove 37'),'free',error=5,line=6)


def compare(raw, fmt, targets=BOTH, exclude=None, status=0, **options):
    transformed, _ = instrument(raw,fmt,targets,exclude)
    with TemporaryDirectory() as directory:
        tmp=Path(directory)
        baseline=run_job(compile_job(tmp,raw,fmt,None,'original'))
        assert baseline[0]==status and not baseline[2],baseline
        output=compile_job(tmp,transformed,fmt,'sdk','generated')
        assert run_job(output)==baseline
        assert run_job(output,OTEL_TRACES_EXPORTER='console',
                       OTEL_TRACES_SAMPLER='parentbased_always_off')==baseline
        code,stdout,stderr=run_job(output,OTEL_TRACES_EXPORTER='console',**options)
        assert (code,stdout)==baseline[:2]
        assert b'PACKS ' not in stderr and b'SECRET' not in stderr
        [resource]=json.loads(stderr)['resourceSpans']
        [scope]=resource['scopeSpans']
        spans=scope['spans']
        assert len({s['traceId'] for s in spans})==1
        assert len({s['spanId'] for s in spans})==len(spans)
        assert all('attributes' not in s for s in spans)
        return spans


def graph(spans, expected):
    assert [s['name'] for s in spans]==[name for name,_ in expected],spans
    for span,(_,index) in zip(spans,expected):
        if index is None:
            assert not span.get('parentSpanId')
        else:
            parent=spans[index]
            assert span['parentSpanId']==parent['spanId']
            assert int(parent['startTimeUnixNano'])<=int(span['startTimeUnixNano'])


def runtime():
    # TC-STMT-002 TC-STMT-003 TC-STMT-004 TC-STMT-011
    inner='PERFORM.L12'
    outer='PERFORM.L10'
    show='DISPLAY.L18'
    root=('SORTER',None)
    graph(compare(SORTER,'fixed'),[(inner,2),(inner,2),(outer,4),(show,4),root])
    graph(compare(SORTER,'fixed','program,perform'),[(inner,2),(inner,2),(outer,3),root])
    graph(compare(SORTER,'fixed','program,display'),[(show,1),root])
    graph(compare(SORTER,'fixed',exclude='10'),[(inner,3),(inner,3),(show,3),root])
    graph(compare(SORTER,'fixed',exclude='12,18'),[(outer,1),root])

    # TC-STMT-008 TC-STMT-009 TC-STMT-011
    condition=FREE.replace(b'move 37',b'''IF RETURN-CODE = 2
 DISPLAY "SECRET"
ELSE
 PERFORM UNTIL RETURN-CODE = 0
  DISPLAY "NOT VISITED"
 END-PERFORM
 DISPLAY "SECRET"
   RETURN-CODE END-DISPLAY
END-IF
move 37''').replace(b'\n', b'\r\n')
    graph(compare(condition,'free',status=37),
          [('PERFORM.L9',2),('DISPLAY.L12',2),('HI',None)])
    for depth in (16,17):
        raw=FREE.replace(b'move 37', b'PERFORM UNTIL RETURN-CODE = 0\n'*depth+
                         b'DISPLAY "X"\n'+b'END-PERFORM\n'*depth+b'move 37')
        if depth==16:
            graph(compare(raw,'free',status=37),[('PERFORM.L6',1),('HI',None)])
        else:
            instrument(raw,'free',error=4,line=22)

    # TC-STMT-010 31 additional attempts regardless of loop count.
    for n in (30,31,32):
        raw=FREE.replace(b'procedure',b'01 K PIC 99 VALUE 0.\nprocedure').replace(
            b'move 37', f'PERFORM UNTIL K = {n}\n DISPLAY K\n ADD 1 TO K\nEND-PERFORM\nmove 37'.encode())
        spans=compare(raw,'free','program,display',status=37,OTEL_BSP_MAX_QUEUE_SIZE='32')
        size=min(n,31)
        graph(spans,[('DISPLAY.L8',size)]*size+[('HI',None)])
    small=compare(raw,'free','program,display',status=37,OTEL_BSP_MAX_QUEUE_SIZE='1')
    assert len(small)==1 and small[0]['name']=='DISPLAY.L8'
    for name in ('arith','packed'):
        sample=(BENCH/(name+'.cbl')).read_bytes()
        spans=compare(sample,'fixed')
        assert len(spans)==32 and spans[-1]['name']==name.upper()
        assert spans[-2]['name']=='PERFORM.L19'
        assert all(s['parentSpanId']==spans[-2]['spanId'] for s in spans[2:-2])
        print(f'{name}: original, disabled, unsampled and sampled outputs identical, 32 spans')


def failures():
    # TC-STMT-011 TC-STMT-012
    raw=SORTER.replace(b'           DISPLAY "PACKS " PACKS',
                       b'           MOVE 37 TO RETURN-CODE\n           DISPLAY RETURN-CODE')
    transformed,_=instrument(raw)
    with TemporaryDirectory() as directory:
        tmp=Path(directory)
        baseline=run_job(compile_job(tmp,raw,'fixed',None,'baseline'))
        assert baseline[0]==37
        real=compile_job(tmp,transformed,'fixed','sdk','real')
        assert run_job(real,OTEL_TRACES_EXPORTER='file',COBOTEL_FILE='/')==baseline
        stub=tmp/'stub.o'
        sp.run(['cc','-Wall','-Werror','-c',Path(__file__).with_name('statement_stub.c'),
                '-o',stub],check=True)
        exe=compile_job(tmp,transformed,'fixed',stub,'simulated')
        closed=('INIT SORTER PERFORM.L10 PERFORM.L12 END PERFORM.L12 END '
                'END DISPLAY.L19 END END FLUSH STOP')
        verdicts = {
            'popped-06':closed,
            'popped-07':closed,
            'root':'INIT SORTER FLUSH STOP',
            'outer':'INIT SORTER PERFORM.L10 DISPLAY.L19 END END FLUSH STOP',
            'inner':'INIT SORTER PERFORM.L10 PERFORM.L12 PERFORM.L12 END END DISPLAY.L19 END END FLUSH STOP',
            'depth':'INIT SORTER PERFORM.L10 PERFORM.L12 END FLUSH STOP',
        }
        for fault,expected in verdicts.items():
            code,out,err=run_job(exe,FAIL_STAGE=fault)
            assert (code,out)==baseline[:2],(fault,code,out)
            assert err.decode().split()==expected.split(),(fault,err)


        # TC-STMT-012 The register controls both the loop and its branches.
        loop=FREE.replace(b'move 37 to return-code', b"""MOVE 1 TO RETURN-CODE
PERFORM UNTIL RETURN-CODE = 4
    IF RETURN-CODE = 2
        DISPLAY "X" RETURN-CODE
    ELSE
        DISPLAY "Y" RETURN-CODE
    END-IF
    ADD 1 TO RETURN-CODE
END-PERFORM
DISPLAY RETURN-CODE""")
        reference=run_job(compile_job(tmp,loop,'free',None,'control'))
        assert reference[0]==4 and len(reference[1].splitlines())==4
        controlled,_=instrument(loop,'free')
        controlled_job=compile_job(tmp,controlled,'free',stub,'controlled')
        for fault in ['root','outer','inner','depth','popped-06','popped-07']:
            assert run_job(controlled_job,FAIL_STAGE=fault)[:2]==reference[:2]

        # Exercise mutations of emitted instructions against the failure
        # oracle. Compilation must succeed for the mutant to count.
        def mutant(src,old,new):
            assert old in src
            return compile_job(tmp,src.replace(old,new,1),'fixed',stub,'modified')
        for old,new,fault in [
            (b'IF CI-OPEN(01) = 1\n', b'IF CI-ACTIVE = 1\n','outer'),
            (b'IF CI-STARTED AND CI-HEALTH = 1',b'IF CI-STARTED','depth'),
            (b'MOVE CI-SAVED TO RETURN-CODE\n           DISPLAY RETURN-CODE',
             b'CONTINUE\n           DISPLAY RETURN-CODE','popped-06'),
        ]:
            altered=mutant(transformed,old,new)
            code,out,err=run_job(altered,FAIL_STAGE=fault)
            assert (code,out)!=baseline[:2] or err.decode().split()!=verdicts[fault].split()

        # TC-STMT-010 Failed STARTs consume the same attempt budget.
        raw=FREE.replace(b'move 37', b'DISPLAY RETURN-CODE\n'*32+b'move 37')
        baseline=run_job(compile_job(tmp,raw,'free',None,'baseline'))
        transformed,_=instrument(raw,'free')
        exe=compile_job(tmp,transformed,'free',stub,'budget')
        code,out,err=run_job(exe,FAIL_STAGE='all-children')
        assert (code,out)==baseline[:2]
        assert err.decode().split()==['INIT','HI']+[
            'DISPLAY.L'+str(n) for n in range(6,37)]+['END','FLUSH','STOP']


        reduced=compile_job(tmp,transformed.replace(b'CI-TRIED < 31',b'CI-TRIED < 30'),
                            'free',stub,'reduced')
        code,out,short=run_job(reduced,FAIL_STAGE='all-children')
        assert (code,out)==baseline[:2] and short!=err
        assert short.decode().split()==err.decode().split()[:-4]+['END','FLUSH','STOP']


if __name__ == '__main__':
    assert __debug__
    boundaries()
    failures()
    runtime()
    print('Statement acceptance suite passed')
