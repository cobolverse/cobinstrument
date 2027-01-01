# Program-level observability

An operator can measure a batch program without editing its original
source. cobinstrument generates private COBOL and a source map. The
operator reviews and compiles the result with the static cobotel SDK,
then selects an exporter at runtime. Optional statement spans add only a static verb and
original line number to the uppercase program label. The SDK owns sampling and export.

A rejected job has no generated output. The operator gets a diagnostic
code and line number. Complex control flow, external calls and embedded
SQL need separate semantic-equivalence evidence. The static multi-program
example in the explorer demonstrates the boundary.

The [program contract](../specs/implemented/program-instrumentation/SPEC.md)
and [explorer contract](../specs/implemented/interactive-pages/SPEC.md)
are experimental. This project requires no running backend.
