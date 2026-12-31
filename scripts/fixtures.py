# SPDX-License-Identifier: MIT
"""Capture public synthetic data or re-run and compare it with the release."""
import sys
import json
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import check_output, run

sys.path.insert(0,'tests/integration')
from program import invoke, compile_job, run_job, one_span, CLI

write='--capture' in sys.argv
site=Path('site')
assets=[]
revision=check_output(["git","rev-parse","HEAD"],text=True).strip() if write else json.loads((site/"manifest.json").read_text())["producer"]
sdk=Path('third_party/cobotel/VERSION').read_text().strip()
for name,fmt in [('sorter','fixed'),('postage','free'),('dispatch','fixed')]:
    raw=Path('examples',name+'.cbl').read_bytes()
    rows=check_output(['build/rust/release/ranges',fmt],input=raw).decode().splitlines()
    ranges=[]
    for row in rows:
        prog,kind,start,end,left,right=row.split()
        ranges.append(dict(program=prog,kind=kind,start=int(start),end=int(end),
                           offset=int(left),lastToken=int(right)))
    with TemporaryDirectory() as temp:
        tmp=Path(temp)
        original=run_job(compile_job(tmp,raw,fmt,None,'original'))
        assert original[0]==0 and not original[2]
        # A separate teaching build prints each visited statement number.
        # It is not the executable whose measured span we publish.
        trace=[]
        for line,text in enumerate(raw.splitlines(keepends=True),1):
            if any(r['start']==line for r in ranges):
                trace.append(f'           DISPLAY "VISIT {line}"\n'.encode())
            trace.append(text)
        rc,out,err=run_job(compile_job(tmp,b''.join(trace),fmt,None,'visits'))
        path=[int(s[6:]) for s in out.splitlines() if s.startswith(b'VISIT ')]
        assert not rc and not err and 0<len(path)<=512
        record=dict(name=name,format=fmt,original=raw.decode(),stdout=original[1].decode(),
                    path=path,ranges=ranges)
        if name=='dispatch':
            p=run([CLI,'--source','examples/dispatch.cbl','--output',tmp/'dest',
                   '--instrument=program','--format=fixed'],capture_output=True,timeout=8)
            assert p.returncode==5 and p.stderr==b'CI-05 line=6\n' and not (tmp/'dest').exists()
            record['diagnostic']=p.stderr.decode().strip()
        else:
            transformed,mapping=invoke(raw,fmt)
            exe=compile_job(tmp,transformed,fmt,'sdk','result')
            rc,out,err=run_job(exe,OTEL_TRACES_EXPORTER='console')
            assert (rc,out)==original[:2]
            one_span(err,name.upper())
            record.update(instrumented=transformed.decode(),mapping=mapping.decode(),otlp=json.loads(err))
    rel=f'data/{name}.json'
    dest=site/rel
    if write:
        dest.write_text(json.dumps(record,indent=2)+'\n')
    actual=json.loads(dest.read_bytes())
    if name!='dispatch':
        one_span(json.dumps(actual['otlp']).encode(),name.upper())
        # Clock and trace IDs vary between measurements.
        for row in (record,actual):
            [span]=row['otlp']['resourceSpans'][0]['scopeSpans'][0]['spans']
            for k in ('traceId','spanId','startTimeUnixNano','endTimeUnixNano'):
                span.pop(k)
    assert actual==record, name
    assets.append(dict(path=rel,bytes=dest.stat().st_size,sha256=hashlib.sha256(dest.read_bytes()).hexdigest()))

manifest=site/'manifest.json'
data=dict(version=1,project='cobinstrument',producer=revision,synthetic=True,sdk=sdk,assets=assets)
if write:
    manifest.write_text(json.dumps(data,indent=2)+'\n')
assert json.loads(manifest.read_bytes())==data
print('Exact fixtures, parser ranges, teaching transcript and sampled OTLP shape verified')
