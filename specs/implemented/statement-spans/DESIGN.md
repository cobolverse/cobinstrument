# Statement planning and emission

Retain the existing app, lib, copybooks, front and tests components and
dependency graph. Keep the current cobfront and cobotel revisions.
No dependency, protected path or new public CALL is requested. Existing
interface registry entries still point to the base contract. At
implementation, link this addendum from that contract and document the
three new values, exclusions, map reader and supported SDK capacity.

## Static plan

Use the existing raw token stream and paired statement events. In COBOL
validate start and end tokens against physical line indices and match
each open statement with its own NODE-END. Preserve SITE assignment in
source order even for inner statements closed before their parent. Permit
at most 32 selected sites and existing nesting depth 16. The private
plan for each site contains target, first and last lines, depth, nearest
selected parent and generated span label. CIPLAN and CICHECK retain their
current ABI. No Rust edit decisions.

Extend COBINSTRUMENT to index block starts and ends separately. Emit
complete lines only, preserving indentation limits and LF or CRLF.
Before emission bound new source and map capacity explicitly, including
the worst case of 32 sites, 4096 original lines, 262144 original bytes
and a 30-byte program name. Guard every append. Return 6 on internal
overflow, malformed worker coordinates, missing events or a failed second
parse. Verify the order, depth and positions of generated calls and
original nodes. Keep all output private until both artifacts validate.

## Generated runtime

Allocate a counter for attempts, one saved return register, a session
health flag and one success flag per site. Reinitialize a site's flag
each time its opening executes. Check the root or immediate selected
parent and session health before incrementing the counter and calling
START. Reuse the pinned OTELREC layout. No nested reinitialization.
Set OTEL-NAME to the constant label and OTEL-RESULT to zero. Use explicit
END-CALL and exception handlers. Restore the register before the original
instruction and again after the closing block. Check END against expected
remaining depth. A known popped child can be followed by another START.
If the depth is uncertain, mark the session unsafe and rely on STOP to
discard unfinished spans. Do not silently close another span in its place.

The cap prevents unbounded work in ARITH and PACKED, which invoke a
nested loop millions of times. Timing every iteration would overwhelm
the SDK queue. Text searching would confuse quoted verbs and comments.
Replacing DISPLAY with a logging function would risk disclosing values
and changing output semantics.

## Evidence required before release

Use the pinned host compiler, static `-K COBOTEL` linkage and isolated
directories already used by the differential suite. Run the original,
program-only and selected variants. Require byte-identical application
output, exit status and equivalent file effects, and compare actual SDK
names, parent IDs and queue behavior. Do not claim a performance result
from a sampled run. No new deployment or Pages change is included.
