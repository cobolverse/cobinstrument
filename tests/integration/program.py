# SPDX-License-Identifier: MIT
"""Program instrumentation acceptance and failure invariants."""
import json
import os
from pathlib import Path
import re
import subprocess as sp
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / "build/cobinstrument"
BENCH = ROOT / "third_party/cobol-bench"
SDK = Path(os.environ.get("COBOTEL_ROOT", ROOT / "build/sdk")).resolve()
FREE = b"""identification division.
program-id. Hi.
data division.
working-storage section.
procedure division.
move 37 to return-code
goback.
"""


def invoke(source, fmt='free', rc=0, args=None, path=None):
    with TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        inp = tmp/'job'
        inp.write_bytes(source)
        out = tmp/'new'
        argv = [CLI, '--source', path or inp, '--instrument=program',
                '--format='+fmt, '--output', out]
        if args is not None:
            argv = [CLI]+args
        proc = sp.run(argv, capture_output=True, timeout=8)
        assert proc.returncode == rc, (source[:200], rc, proc)
        assert not proc.stdout
        if rc:
            assert re.fullmatch(rb'CI-0%d line=\d+\n' % rc, proc.stderr), proc
            assert set(tmp.iterdir()) == {inp}
            return
        assert not proc.stderr
        mp = tmp/'new.map.json'
        for artifact in out,mp:
            assert artifact.stat().st_mode & 0o777 == 0o600
        transformed = out.read_bytes()
        meta = json.loads(mp.read_bytes())
        lines = transformed.splitlines(keepends=True)
        assert meta['version'] == 1 and meta['format'] == fmt
        assert len(lines) == len(meta['lines'])
        original = []
        anchors = {}
        for i, (row, raw) in enumerate(zip(meta['lines'],lines),1):
            assert set(row)=={'in','out','kind'}
            assert row['out']==i and row['in']==len(original)+1
            if row['kind']=='source':
                original.append(raw)
            else:
                assert len(raw.rstrip()) <= 72 and raw.startswith(b'       ')
                assert raw.endswith(b'\r\n') == source.endswith(b'\r\n')
                anchors.setdefault(row['kind'],set()).add(row['in'])
        assert b''.join(original)==source
        assert set(anchors)=={'declarations','entry','exit'}
        if meta['program']=='ARITH':
            assert anchors==dict(declarations={15},entry={17},exit={37})
        return transformed,mp.read_bytes()


def contracts():
    # TC-INST-003 TC-INST-004 TC-INST-005
    invoke(FREE.replace(b'\n',b'\r\n'))
    invoke(FREE.replace(b'move 37', b'*> stop run\ndisplay "COPY STOP RUN"\nmove 37'))
    for case in 'arith','packed':
        raw=(BENCH/(case+'.cbl')).read_bytes()
        a=invoke(raw,'fixed')
        assert a==invoke(raw,'fixed')
        invoke(a[0],'fixed',5)
    # TC-INST-008 TC-INST-009
    for args in ([],['--format=free']*6,['--source','','--output','foo','--format=pos','--instrument=sql']):
        invoke(FREE,rc=2,args=args)
    spoof=sp.run(["x"*4097,"--source","/dev/null","--format=free","--instrument=program",
                  "--output","ignored"],executable=CLI,capture_output=True,timeout=8)
    assert spoof.returncode==3 and spoof.stderr==b"CI-03 line=0\n" and not spoof.stdout
    invoke(FREE,rc=3,path='.')
    invoke(FREE,rc=3,path='/dev/null')
    # TC-INST-010 TC-INST-011
    limit=FREE + b'\n'*(4096-FREE.count(b'\n'))
    invoke(limit)
    invoke(limit+b'\n',rc=4)
    n=262144-len(FREE)
    padded=FREE+(b'*>'.ljust(255)+b'\n')*(n//256)+b'*>'.ljust(n%256-1)+b'\n'
    assert len(padded)==262144
    invoke(padded)
    for bad in [padded+b'\n',FREE[:-1],FREE+b'\0\n',FREE+b'\t\n',FREE+b'\r\n',FREE+b' '*256+b'\n']:
        invoke(bad,rc=4)
    # TC-INST-012
    for depth in [16,17]:
        invoke(FREE.replace(b'move 37',b'IF 1 = 1\n'*depth+b'CONTINUE\n'+b'END-IF\n'*depth+b'move 37'),rc=4 if depth>16 else 0)
    # TC-INST-013 TC-INST-014 TC-INST-015 TC-INST-016 TC-INST-019
    for bad in [b'GO TO CIAO',b'STOP RUN',b'EXIT PROGRAM',b'IF 1 = 1 GOBACK END-IF',b'CALL "hello"',b'CANCEL "hello"',b'EXEC SQL COMMIT END-EXEC',b'DISPLAY FUNCTION CURRENT-DATE',b'OPEN INPUT FL',b'COPY "abc".',b'>>SOURCE FORMAT FREE',b'CI-NEW.',b'DISPLAY OTEL-OP',b'CALL "$(exit 1)"']:
        invoke(FREE.replace(b'move 37',bad+b'\nmove 37'),rc=5)
    for bad in [b'',FREE.replace(b'goback.',b'.'),FREE.replace(b'\ngoback.',b' goback.'),FREE.replace(b'Hi.',b'Hi recursive.'),FREE.replace(b'Hi.',b'"Hi".'),FREE.replace(b'Hi.',b'CI-HI.')]:
        invoke(bad,rc=5)
    # TC-INST-013 TC-INST-016 Unsupported operand and record shapes.
    for operand in (b'ADDRESS OF RETURN-CODE', b'LENGTH OF RETURN-CODE',
                    b'RETURN-CODE(1:1)', b'FUNCTION TRIM("ABC")', b'SPACE'):
        invoke(FREE.replace(b'move 37',b'DISPLAY '+operand+b'\nmove 37'),rc=5)
    for declaration in (b'01 V PIC 99V9.',b'01 V PIC X(5) OCCURS 2 TIMES.',
                        b'01 V PIC X.\n 88 Y VALUE "Y".', b'01 V PIC X VALUE SPACE.',
                        b'01 V PIC X EXTERNAL.', b'01 V PIC 99 COMP-5.', b'01 V PIC S99.'):
        invoke(FREE.replace(b'procedure',declaration+b'\nprocedure'),rc=5)
    for statement in (b'ADD 1 TO RETURN-CODE ON SIZE ERROR CONTINUE END-ADD',
                      b'PERFORM HI THRU LO', b'DISPLAY "exit" UPON STDERR',
                      b'CALL RETURN-CODE', b'IF 1 = 1 CONTINUE.'):
        invoke(FREE.replace(b'move 37',statement+b'\nmove 37'),rc=5)
    fixed=(BENCH/'arith.cbl').read_bytes()
    line=b'      *'.ljust(80)
    invoke(fixed+line+b'\n','fixed')
    for prefix in (line+b' ',b' '.ljust(72)+b'X',b'      !'):
        invoke(prefix+b'\n'+fixed,'fixed',4)
    for indicator in (b'-',b'd',b'D'):
        invoke(b'      '+indicator+b'\n'+fixed,'fixed',5)
    # TC-INST-013 Each IF requires its own explicit END-IF.
    nested=FREE.replace(b"move 37",b"IF RETURN-CODE = 0 IF RETURN-CODE = 0 CONTINUE END-IF END-IF.\nmove 37")
    invoke(nested)
    invoke(nested.replace(b"END-IF END-IF",b"END-IF"),rc=5)
    prefix=FREE.replace(b"procedure", b"01 END-IF-VALUE PIC 9.\nprocedure")
    invoke(prefix.replace(b"move 37",b"IF RETURN-CODE = 0 MOVE 1 TO END-IF-VALUE.\nmove 37"),rc=5)
    # TC-INST-021
    for n in [b'A',b'A'*30,b'A'*31,b'A-']:
        invoke(FREE.replace(b'Hi.',n+b'.'),rc=5 if len(n)>30 or n.endswith(b'-') else 0)


def publication():
    # TC-INST-009 TC-INST-017 TC-INST-018
    with TemporaryDirectory() as tmp:
        tmp=Path(tmp)
        src=tmp/"source"
        src.write_bytes(FREE)
        out=tmp/"result"
        mp=tmp/"result.map.json"

        def run(rc,dest=out,source=src,fault=None):
            before={p.name:p.lstat() for p in tmp.iterdir()}
            cmd=ROOT/'build/bin/faults' if fault else CLI
            p=sp.run([cmd,'--instrument=program','--format=free','--output',dest,
                      '--source',source],env=dict(os.environ,CI_FAULT=fault or ''),
                     capture_output=True,timeout=8)
            assert p.returncode==rc and p.stderr==f'CI-0{rc} line=0\n'.encode(),p
            assert not p.stdout and set(before)=={p.name for p in tmp.iterdir()}
            for name,stat in before.items():
                now=(tmp/name).lstat()
                assert (now.st_ino,now.st_size,now.st_mtime_ns)==(stat.st_ino,stat.st_size,stat.st_mtime_ns)
            assert src.read_bytes()==FREE

        # TC-INST-008 input and output path padding is significant.
        padded=tmp/'source '
        padded.write_bytes(FREE.replace(b'Hi.',b'Padded.'))
        result=tmp/'result '
        sp.run([CLI,'--source',padded,'--format=free','--instrument=program',
                '--output',result],check=True,timeout=8)
        assert result.is_file() and not out.exists()
        assert json.loads((tmp/'result .map.json').read_bytes())['program']=='PADDED'
        # TC-INST-018 Final filename plus .map.json and NUL fits exactly.
        folder=tmp
        while len(str(folder)) < 3979:
            folder=folder/('d'*min(210,3979-len(str(folder))))
            folder.mkdir()
        longest=folder/('x'*(4085-len(str(folder))))
        assert len(str(longest))==4086
        sp.run([CLI,'--source',src,'--format=free','--instrument=program',
                '--output',longest],check=True,timeout=8)
        assert longest.is_file() and Path(str(longest)+'.map.json').is_file()
        run(7,dest=Path(str(longest)+'x'))
        for fault in ('bad-column','bad-header','bad-guard','missing-close',
                      'bad-depth','bad-order','offset','scope','crash','truncated','timeout'):
            run(6,fault=fault)
        run(7,fault='close')
        run(7,dest=src)
        run(7,dest=tmp/'missing'/'job')
        run(3,source=tmp/'missing')
        os.mkfifo(out)
        run(3,source=out)
        out.unlink()
        out.symlink_to(src)
        run(3,source=out)
        out.unlink()
        for target in out,mp:
            target.symlink_to('dangling')
            run(7)
            target.unlink()
            target.write_bytes(b'previous')
            run(7)
            assert target.read_bytes()==b'previous'
            target.unlink()


def compile_job(directory, source, fmt, kind, label):
    exe=directory/label
    file=exe.with_suffix('.cbl')
    file.write_bytes(source)
    flags=['cobc','-x','-Wall','-Werror','-O2','-'+fmt,'-o',exe]
    if kind:
        flags+=['-K','COBOTEL','-I',SDK/'src/copy']
    flags+=[file]
    if kind=='sdk':
        flags+=[SDK/'build/libcobotel.a','-lcurl']
    if isinstance(kind,Path):
        flags+=[kind]
    if kind=='stub':
        flags+=[ROOT/'build/bin/stub.o']
    sp.run(flags,check=True,cwd=directory,timeout=45)
    return exe


def one_span(data,name):
    [resource]=json.loads(data)['resourceSpans']
    [scope]=resource['scopeSpans']
    [span]=scope['spans']
    assert span['name']==name and 'attributes' not in span
    assert int(span['endTimeUnixNano'])>=int(span['startTimeUnixNano'])
    assert not any(word in data for word in (b'OTEL ATTR',b'ACC ',b'COPY ',b'.cbl'))


def run_job(exe,**settings):
    env={k:v for k,v in os.environ.items() if not k.startswith(('OTEL_','COBOTEL_'))}
    env.update(settings)
    paths=lambda: {f:(f.stat().st_mtime_ns,f.stat().st_size) for f in exe.parent.iterdir()
                   if str(f)!=settings.get('COBOTEL_FILE')}
    before=paths()
    proc=sp.run([exe],cwd=exe.parent,env=env,capture_output=True,timeout=20)
    assert before==paths()
    return proc.returncode,proc.stdout,proc.stderr


def compare(name,raw,fmt,rc):
    from http.server import BaseHTTPRequestHandler,HTTPServer
    from threading import Thread
    result,meta=invoke(raw,fmt)
    assert json.loads(meta)['program']==name
    with TemporaryDirectory() as tmp:
        tmp=Path(tmp)
        baseline=run_job(compile_job(tmp,raw,fmt,None,'original'))
        assert baseline[0]==rc and baseline[2]==b''
        exe=compile_job(tmp,result,fmt,'sdk','instrumented')
        if fmt=='fixed':
            assert len(baseline[1].splitlines())==6
            assert b''.join(baseline[1].splitlines(keepends=True)[3:])==(BENCH/(name.lower()+'.expected')).read_bytes()
        if name=='ARITH':
            # TC-INST-001
            sink=tmp/'trace'
            sink.touch(mode=0o600)
            assert run_job(exe,OTEL_TRACES_EXPORTER='file',COBOTEL_FILE=str(sink),
                           OTEL_TRACES_SAMPLER='parentbased_always_on')==baseline
            one_span(sink.read_bytes(),name)
        elif name=='PACKED':
            # TC-INST-002
            packets=[]

            class Receiver(BaseHTTPRequestHandler):
                def do_POST(self):
                    assert self.path=='/v1/traces'
                    packets.append(self.rfile.read(int(self.headers['Content-Length'])))
                    self.send_response(200)
                    self.send_header('Content-Type','application/json')
                    self.end_headers()
                    self.wfile.write(b'{}')

                def log_message(self,*args):
                    pass

            with HTTPServer(('127.0.0.1',0),Receiver) as srv:
                Thread(target=srv.serve_forever,daemon=True).start()
                try:
                    endpoint=f'http://127.0.0.1:{srv.server_port}/v1/traces'
                    assert run_job(exe,OTEL_TRACES_EXPORTER='otlp',
                                   OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=endpoint)==baseline
                finally:
                    srv.shutdown()
            [packet]=packets
            one_span(packet,name)
        else:
            # TC-INST-003 TC-INST-006 TC-INST-007 TC-INST-020
            assert run_job(exe)==baseline
            assert run_job(exe,OTEL_TRACES_EXPORTER='console',
                           OTEL_TRACES_SAMPLER='parentbased_always_off')==baseline
            assert run_job(exe,OTEL_TRACES_EXPORTER='file',COBOTEL_FILE='/')==baseline
            code,out,err=run_job(exe,OTEL_TRACES_EXPORTER='console')
            assert (code,out)==baseline[:2]
            one_span(err,name)
            stub=compile_job(tmp,result,fmt,'stub','testdouble')
            ops=['INIT','START','END','FLUSH','STOP']
            for op in ops:
                code,out,err=run_job(stub,FAIL_AT=op)
                assert (code,out)==baseline[:2]
                expected=ops[:1] if op=='INIT' else ops[:2]+ops[3:] if op=='START' else ops
                assert err.decode().splitlines()==expected


if __name__ == '__main__':
    assert __debug__, 'assertions required'
    contracts()
    for job in 'arith','packed':
        compare(job.upper(),(BENCH/(job+'.cbl')).read_bytes(),'fixed',0)
    compare('HI',FREE.replace(b'move',b'display return-code\nmove').replace(b'\n',b'\r\n'),'free',37)
    publication()
    print('Acceptance suite passed')
