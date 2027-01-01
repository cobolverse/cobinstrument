---
id: program-instrumentation
title: Preserve program behaviour while tracing entry and normal exit
status: implemented
owner: "@iladin"
approved_by: "@iladin"
interfaces: [cobinstrument, cobinstrument-map]
---

# One span for one main program

The approved [statement-spans addendum](../statement-spans/SPEC.md)
defines extra opt-in modes. This base contract continues to apply to
`--instrument=program`.

## Problem

A batch operator wants to measure a COBOL executable without changing its
answers, exit status or existing telemetry. The existing ARITH and PACKED
programs provide the first acceptance workloads. Both have nested inline
loops and print phase markers used by the benchmark runner.

## Behaviour

On Linux with GnuCOBOL 3.2, run

```sh
cobinstrument --instrument=program --format=fixed \
  --source programs/arith.cbl --output build/arith.instrumented.cbl
```

All four options are required exactly once, in any order and in the forms
shown. Format is `fixed` or `free`. The source and destination are nonempty
local paths. Use a regular source file and a trusted destination directory.
The tool never executes the program. Success creates a source file and
`<output>.map.json`, both private to the invoking user. Existing paths,
including symlinks and the original source, may never be overwritten.
The source file is the publication marker. Publish the map first and remove
any newly created map on a handled publication failure. A crash can leave
an orphan map. Check and remove the orphan manually before retrying.

### Accepted source

Accept only warning-free, valid GnuCOBOL input meeting all the following
conditions. The caller must compile the original and the result with the
same dialect and matching format. Reject all other syntax, ambiguous
positions and parser diagnostics. Never fall back to text substitution.

* A maximum of 262144 bytes and 4096 physical lines. Printable ASCII with
  uniform LF or CRLF endings, final newline required. Fixed lines have at
  most 80 columns with spaces or digits in 1–6, space, star or slash in
  column 7, and only spaces after 72. Treat D, d and hyphen indicators as unsupported syntax (exit 5). Other invalid indicators are format errors (exit 4). Blank lines may be short. Free lines
  have at most 255 columns. Permit blank lines, ordinary fixed comments
  and `*>` comments. No continuations, debugging lines or compiler directives.
* One unqualified main program. Require IDENTIFICATION, DATA and PROCEDURE
  divisions, an unquoted PROGRAM-ID of 1–30 letters, digits or hyphens
  beginning with a letter and ending with a letter or digit, and only
  WORKING-STORAGE in DATA. Permit elementary level 01 PIC X or unsigned
  integer PIC 9 items with optional repetition, literal VALUE and DISPLAY
  or numeric COMP-3 usage. No preprocessing, nested programs, attributes,
  reserved instrumentation names or external declarations.
* A plain `PROCEDURE DIVISION.` header and one named or unnamed paragraph,
  no sections or parameters. Require at least one nonterminal statement
  before exactly one final, unconditional `STOP RUN.` or `GOBACK.`
  without a returning clause. The header and exit must each occupy their
  own code line. The first statement must start on its own line after any
  paragraph label. Comments and whitespace around these anchors are allowed.
* Permit MOVE, ADD, SUBTRACT, COMPUTE, DISPLAY to standard output,
  CONTINUE, explicit IF/END-IF and inline PERFORM UNTIL/END-PERFORM.
  Limit combined nesting to 16. Operands are literals, local scalar names
  and RETURN-CODE. Permit arithmetic expressions and comparisons over
  these operands. Reject every handler, function, subscript, reference
  modification and other statement, including CALL, GO TO, EXEC SQL,
  file I/O and additional exits at any depth.
* Reserve all identifiers beginning `CI-` or `OTEL-`, plus `OTELREC` and
  `COBOTEL`, case-insensitively. Words in comments and quoted literals
  do not count. Reprocessing generated source must fail.

### Insertions

Preserve all original bytes in order. Insert only complete lines with
the input line ending. Put declarations before the procedure header,
entry immediately before the first executable statement, and exit
immediately before the terminating statement. Use uppercase keywords,
columns 8–72, explicit scope terminators and no new sentence breaks in
the procedure. The original final period still closes its sentence.

Use the approved cobotel tracing interface described in DESIGN.md.
Name the span with the uppercase PROGRAM-ID only. Capture no source,
locals, displayed records, command arguments or paths. The default
exporter is disabled. With sampling enabled and an available destination,
emit one program span. Existing DISPLAY markers remain ordinary output.
Preserve RETURN-CODE across each insertion, including failures. Do not
write diagnostics from injected code. Console telemetry, if explicitly
selected by the operator, uses stderr.

### Map version 1

Emit UTF-8 JSON with keys `version` (integer 1), `program` (uppercase
PROGRAM-ID), `format` and `lines`. The array contains one object per
physical output line in order. Each object has exactly `out`, `in` and
`kind`. Both line numbers are one-based integers. An original line has
kind `source` and its original number. Insertions use `declarations`,
`entry` or `exit` and point to the original line immediately following
the inserted block. For ARITH, these anchors are 15, 17 and 37.
The map omits paths and source text. Its domain is the source before
copybook expansion. Identical input and options produce identical bytes.

### Results

Success returns 0 and writes nothing to stdout or stderr. A handled failure
leaves stdout empty and emits one stderr line `CI-NN line=L`, where NN is
the two-digit exit code and L is the first offending physical line or 0
for a whole-file error. Check in this order.

| Exit | Cause |
|---|---|
| 2 | Invalid invocation, including unsupported instrumentation targets |
| 3 | Source open or read failure, nonregular source or symlink |
| 4 | Byte, line, encoding, format or nesting limit violated |
| 5 | Parser diagnostics, unsupported syntax, ambiguous anchor, collision or second pass |
| 6 | Parser adapter failure, resource exhaustion or invalid generated structure |
| 7 | Destination conflict, staging, write, close or publication failure |

## Compatibility

These are experimental interfaces. Replacing the inherited stable
`cardchk` CLI and `LUHNCHK` CALL requires explicit owner approval under
the breaking-interface rule. Propose the replacement at 1.0.0. No
upstream application or benchmark is edited or required at runtime.

## Non-goals

Subprograms, implicit exits, multiple paths, source includes, instrumentation
of calls, paragraphs, sections, loops, SQL, file operations, DISPLAY and
transactions need separate proposals with differential evidence. Per-target
exclusions, static dependency discovery and the browser explorer are also
deferred. Sampling belongs to the SDK. External termination, runtime traps
and infinite loops carry no promise of a completed span.
