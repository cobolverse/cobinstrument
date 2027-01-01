# Testing

Run `make validate` for code checks, 40 Cutlass planner tests, 5,000
direct event cases, 5,000 generated program transformations and 5,000 statement plans, differential
integration tests and the explorer verification. Use
`PROP_SEED=12649 PROP_CASES=1 make property` to reproduce a source case.

## Differential checks

`make golden` builds the CLI and pinned SDK. It compiles originals and
generated programs under the same GnuCOBOL flags in private directories.
The assertions include all six benchmark lines, exit codes, file effects,
one real file or OTLP span, disabled and unsampled runs, failure ordering
with a return-register clobbering stub, and worker faults. Only the reviewed
terminating corpus runs. Random property cases are transformed only.

## Browser checks

`make site-check` verifies the public asset lock, recompiles teaching jobs,
reconstructs the original bytes from each line map and compares 5,000
five-event sequences between BUILDING.cob on GnuCOBOL and cobgl.
`make site-capture` writes new measured fixtures. Inspect every changed
file before updating tools/site.lock with
`find site -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum >tools/site.lock`.

With Chrome installed and playwright-core available to Node, run
`node tests/browser/site.cjs`. It serves the repository under /cobinstrument/
and runs desktop and mobile-width tests with SwiftShader and a fallback
without WebGL. See the Pages implementation notes for manual checks.

## Mutation testing

`tools/mutate.py` makes one small change at a time to `src/lib/` (swap `<`
for `<=`, `ADD` for `SUBTRACT`, `AND` for `OR`, a literal off by one, delete
a statement), runs `make test-fast` on a scratch copy, and counts which
mutants the tests kill. The score must stay at or above
`quality.mutation.min_score` in `project.yaml`.

A survivor is a behaviour no test checks. Kill it with a test, or, if no
input could tell the mutant from the original, list it in
`tests/mutation/equivalent.txt` with the reason.

## Spec traceability

`make check-specs` fails if a case in an implemented spec has no test that
names it, or a test names a case no spec defines.

## Coverage

`make coverage` (cobcov) reports line, branch and paragraph coverage and fails
under `quality.coverage.min_lines`. Coverage is a floor, not the goal:
mutation testing is the stronger check.

## Rules

- Every bug fix comes with a test that failed before the fix.
- Never delete, skip or weaken a test to get green.
- Assert exact values.


## Statement regression suite

`make golden` runs tests/integration/statements.py against SORTER, free
programs and the two pinned benchmarks. The failure stub changes the return
register on every call. The tests compare branching, loop termination,
child ancestry and operation order after failed pushes and pops. They
compile deliberately altered generated programs to verify detection of
missing restoration, unsafe parent selection, a missing session guard and
an off-by-one budget. The separate 54-mutant library score covers CICHECK.

`tests/property/sites.py` independently generates original line positions
and expected site ranges. The deterministic seed is replayable with
`PROP_SEED=12649 PROP_CASES=1 make property`.
