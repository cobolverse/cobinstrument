# cobinstrument

Add an OpenTelemetry program span to a small GnuCOBOL batch job. Inspect
each inserted line in a JSON map, compile the generated source against
[cobotel](https://github.com/cobolverse/cobotel), and keep the job's
normal output and exit status.

**Experimental 1.0 candidate.** Trace program entry and a single normal
exit, optionally including inline PERFORM UNTIL and DISPLAY statements. The CLI never runs input code.
The [source explorer](https://cobolverse.github.io/cobinstrument/) replays
three synthetic examples from this checkout after Pages deployment.

[![CI](https://github.com/cobolverse/cobinstrument/actions/workflows/ci.yml/badge.svg)](https://github.com/cobolverse/cobinstrument/actions/workflows/ci.yml)
[![Security](https://github.com/cobolverse/cobinstrument/actions/workflows/security.yml/badge.svg)](https://github.com/cobolverse/cobinstrument/actions/workflows/security.yml)

## Try it on Linux

Use GnuCOBOL 3.2, GCC, Make, Git, Rust and Cargo, Python 3.10+ with
PyYAML and jsonschema, Node 24, libcurl development headers and ShellCheck.
See [development](docs/DEVELOPMENT.md) for setup. Cargo fetches a pinned
cobfront library. The SDK version in `third_party/cobotel/VERSION` is
needed for the generated job and differential tests.

From a clean checkout with a trusted, private build directory, run

```sh
make setup
make build sdk
build/cobinstrument --instrument=program \
  --format=fixed --source examples/sorter.cbl \
  --output build/sorter.cbl
export COB_CFLAGS="-pipe -std=gnu17"
cobc -x -fixed -Wall -Werror -O2 -K COBOTEL \
  -I build/sdk/src/copy -o build/sorter \
  build/sorter.cbl build/sdk/build/libcobotel.a -lcurl
OTEL_TRACES_EXPORTER=console build/sorter
```

Expect `PACKS 06` on stdout, exit 0 and one SORTER span on stderr.
Run without `OTEL_TRACES_EXPORTER` to leave export disabled. Always
use `-K COBOTEL` to bind the SDK call even with ON EXCEPTION. Use only a
trusted SDK copybook, include path and link archive. For OTLP/HTTP JSON,
configure the [SDK](https://github.com/cobolverse/cobotel) for your
receiver, such as [cobcollect](https://github.com/cobolverse/cobcollect).

## Select statement spans

From the same checkout, run the following with a fresh output path.

```sh
build/cobinstrument --instrument=program,perform,display \
  --format=fixed --source examples/sorter.cbl \
  --output build/sorter-traced.cbl
export COB_CFLAGS="-pipe -std=gnu17"
cobc -x -fixed -Wall -Werror -O2 -K COBOTEL \
  -I build/sdk/src/copy -o build/sorter-traced \
  build/sorter-traced.cbl build/sdk/build/libcobotel.a -lcurl
OTEL_TRACES_EXPORTER=console build/sorter-traced
```

With default sampling the output stays `PACKS 06`. SORTER contains
PERFORM.L10 and DISPLAY.L18. The outer operation runs PERFORM.L12 twice,
producing two distinct inner spans. Each PERFORM measures a whole
invocation, including a zero-iteration check. DISPLAY labels never contain
the output value. Disabled export remains the default.

Choose `program,perform` or `program,display` to trace only one type in
addition to the program. Optionally add `--exclude-lines=12,18` to the
combined example to retain only the program and outer loop. Supply 1–32
strictly increasing selected start lines without spaces or leading zeros.
Excluding an outer loop leaves its children eligible under the next
active ancestor. A selected statement must occupy complete physical code
lines and cannot end a sentence. At least one site must remain.

These modes emit a version 2 map. The `sites` array identifies original
inclusive ranges, verb and name. The opening lines map to the first line
and the closing lines to the next original line. Existing program-only
maps stay at version 1. There can be 32 static sites and 31 attempted child
starts per run. A failed start consumes an attempt. Keep the SDK queue
at 32 or more to reserve space for the root. A smaller queue can drop it.
See the [statement contract](specs/implemented/statement-spans/SPEC.md).

## What the CLI accepts

Supply all four options once. Use `--format=free` for
[POSTAGE](examples/postage.cbl). Compile the original warning-free first.
A supported source has one program, one paragraph, elementary working
storage, at most 16 nested IF or PERFORM UNTIL scopes, and a final
unconditional STOP RUN or GOBACK. Maximum input is 262,144 printable ASCII
bytes including line endings, up to 4,096 lines. Use consistent LF or
CRLF and include the final newline. The Linux CLI
reads NUL-separated arguments from `/proc/self/cmdline`, preserving
trailing spaces in paths and rejecting padding on options.

Existing destinations and symlinks are rejected. On success the private
output and adjacent `.map.json` contain original bytes plus whole-line
insertions and a one-based mapping. For example,
`{"out":8,"in":8,"kind":"declarations"}` points to the procedure header.
The map is published first. Inspect any orphan map after an interrupted
write before retrying with a new path.

| Exit | Meaning |
| --- | --- |
| 0 | Success, no diagnostics |
| 2 | Arguments |
| 3 | Source read |
| 4 | Format or limits |
| 5 | Unsupported syntax, ambiguous control flow or existing instrumentation |
| 6 | Worker failure or invalid generated structure |
| 7 | Destination conflict or publication failure |

The [contract](specs/implemented/program-instrumentation/SPEC.md) lists
accepted verbs and exclusions. Calls, SQL, file I/O, multi-paragraph jobs
and tracing individual iterations are outside this version. A diagnostic
such as `CI-05 line=6` contains no source text.

## Verify it

`make validate` checks code, specs, tests and the explorer.
`make coverage` runs cobcov over the pure planner. `FULL=1 make validate`
adds mutation and agent evaluations. For the full toolchain and browser
checks see [testing](docs/TESTING.md). Serve the reviewed static snapshot
locally with `make site && python3 -m http.server -d build/pages 8000`.

[Architecture](docs/ARCHITECTURE.md) · [Acceptance cases](specs/implemented/program-instrumentation/TEST-CASES.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [MIT](LICENSE)
