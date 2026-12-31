# Program instrumentation design

## Components

Keep control-flow checks, edit planning, code generation and source maps in
fixed-format COBOL. An isolated bridge exposes the existing cobfront AST.
Rust stays confined to adapting that library and OS primitives. No collector
or backend is linked.

After approval, change `project.yaml` in the implementation PR.

* Replace `architecture.entry_points` with a single item for program
  `COBINSTRUMENT`, component `app`, binary `build/cobinstrument`.
  Add `front` at `adapters/front`, kind `tool`, dependencies `[]`.
  Set app dependencies to `[lib, copybooks, front]`. Add front to test
  dependencies. Keep the pure lib, leaf copybooks and all quality floors.
* Replace the sample interfaces with `cobinstrument` (cli) and
  `cobinstrument-map` (file), experimental, both pointing to
  `specs/implemented/program-instrumentation/SPEC.md`.
* Add `toolchain.cobfront` at `a00c5be3c95c392696cd5bad070a9ee772aa3580`
  and `toolchain.rust` at `1.100.1`. Pin the approved cobotel copybook
  and link target together by full revision under `toolchain.cobotel`
  once published. This last dependency belongs to the compiled result
  and differential tests. Pin the benchmark revision below for fixtures.
* The architecture checker rejects literal calls without a COBOL PROGRAM-ID.
  A protected change must validate the specific adapter symbol, component
  edge, source and linked export, with negative tests for missing or
  unauthorized callers and symbols. Keep the static call visible. Require
  separate approval of this extension, product evals, workflow and release
  changes, plus the maintainer label. No blanket exceptions.

## Parsing and planning

Use [cobfront](https://github.com/cobolverse/cobfront/tree/a00c5be3c95c392696cd5bad070a9ee772aa3580)
with default features disabled. Its Rust library supports `parse_source`,
`MemLoader`, explicit `ReadOptions.format` and name resolution. Its CLI
normally reads copybooks from disk. A memory-only loader prevents a
source-controlled filename from reading the user's files.

Read the bounded source once. Keep the bytes in COBOL. Pass the same
snapshot to an isolated parser worker with a 256 MiB address-space cap
and a 5 second deadline. Include both raw lexical events before preprocessing
and AST events. Report directive, replacement, copy, unparsed and unknown
nodes explicitly. A statement's `pos` marks its first token and `end`
the start of its last token, excluding the sentence period. Validate
coordinates against the raw bytes. Use full AST nesting information,
including unnamed sections, paragraphs and child statements. Require
matched node boundaries and a complete response. Discard the plan on
invalid output, timeout or crash. The worker never chooses instrumentation.

An internal record for the COBOL planner, `src/copy/CIPLAN.cpy`, carries
one event and its decision. Reserve zero coordinates for stream boundaries.

```cobol
       01  CI-PLAN.
           05 CI-EVENT           PIC X(32).
           05 CI-LINE            PIC 9(4).
           05 CI-COLUMN          PIC 9(3).
           05 CI-DEPTH           PIC 9(4).
           05 CI-ACTION          PIC X(12).
           05 CI-STATUS          PIC X(2).
              88 CI-OK           VALUE "00".
              88 CI-OVER-LIMIT   VALUE "04".
              88 CI-UNSUPPORTED  VALUE "05".
              88 CI-BAD-STREAM   VALUE "06".
```

Initialize outputs for every event. Return a blank action except at a
DECLARATIONS, ENTRY or EXIT anchor. Plan all three before writing. Reparse
the result in memory with only the pinned OTELREC copybook available.
Verify scope and statement order. Stage private files in the output
directory with exclusive creation, then publish with no-replace semantics.
Never form a shell command from source or argv.
## Runtime contract

Add `COPY OTELREC.`, a signed saved return value matching GnuCOBOL's
RETURN-CODE range, and two flags with 88-level conditions for initialized
and started. Require a trusted SDK include directory, isolated build
directory and statically linked COBOTEL. Resolve no SDK artifacts from
the original source directory.

Use `CALL "COBOTEL" USING OTEL-REC` with explicit END-CALL and local
ON EXCEPTION handling. At entry save RETURN-CODE, clear both flags and
INITIALIZE OTEL-REC once. Set OTEL-OP to INIT. Only if the call completed
and OTEL-OK holds, mark initialized, put the uppercase program name in
OTEL-NAME, and request START. Only a successful START marks started.
Restore RETURN-CODE before the original first instruction.

At exit save RETURN-CODE again. If started, request END. If initialized,
request FLUSH then STOP even after an earlier failure. Only OTEL-OP
changes between calls at exit. Restore RETURN-CODE immediately before
the original terminal statement. Never retry in the application.
Require INIT to release partial state on failure and the program to
own a single-threaded SDK session.

## Alternatives and evidence

Text matching confuses quoted verbs with statements. Printing a new AST
loses physical locations. Whole-line insertions preserve original bytes.
A second grammar would duplicate cobfront. The existing cobtrace project
renders light paths, unrelated to telemetry.

Discovery used [cobol-bench](https://github.com/cobolverse/cobol-bench/tree/67924653088d40e861da1bbb5e9fdc94827ad4a1d1f7fe6b0051060021c437ba/programs)
at revision `67924653088d40e861da1bbb5e9fdc94827ad4a1d1f7fe6b0051060021c437ba`.
Unmodified ARITH and PACKED compiled and ran under GnuCOBOL 3.2.0 with
`-fixed -Wall -Werror -O2 -x`. Both passed cobfront checking. Removing
only the three OTEL marker lines yielded exact upstream expected results.
The complete six-line output is the differential oracle. These observations
establish the baseline only.

The runner already translates DISPLAY markers into phase spans. The SDK
program span is independent. Do not infer shared parentage from timing
or mix instrumented runs into published rankings. Future browser samples
must come from verified transformations and include source and SDK
revisions, maps and applicable MIT notices.
