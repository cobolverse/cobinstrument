# Statement span verification

COBINSTRUMENT in src/app handles option validation, original and selected
nesting, declarations, guarded child calls, output indexing and map v2.
The CLI reads raw argument boundaries through Linux procfs. The adapter in
adapters/front/src/lib.rs reports the syntax of the generated procedure.
The COBOL checker compares original statement positions, ordered generated
nodes, scope, coordinates and expected call counts before publication.
Calls include local exception handlers. The public SDK and CIPLAN are
unchanged. No new dependency or protected-file change was required.

The integration suite in tests/integration/statements.py checks the
four modes, rejection and map cases, conditional and repeated execution,
controlled SDK failures, the attempt cap, and fixed and free source.
A separate teaching run in tests/integration/program.py checks malformed
worker output. The statement property driver independently generates
site ranges and verifies 5,000 plans. The existing planner score remains
54 of 54 mutants killed with 90% line coverage. The app's targeted
mutations test runtime behavior independently of the planner score.

On Linux with GnuCOBOL 3.2, SORTER printed PACKS 06 with five spans.
Both pinned benchmarks retained their six exact lines and exit status
with disabled, unsampled and sampled tracing. Each sampled benchmark
exported 32 spans at the default capacity. The comparison uses no
external backend. See docs/TESTING.md for the reproduction commands.

The source explorer remains program-only. A smaller SDK queue can drop
the root. Unknown stack depth suppresses further span operations.
Instrumentation outside the approved grammar needs separate evidence.
