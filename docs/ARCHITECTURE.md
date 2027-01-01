# Architecture

The generated [component graph](architecture.mmd) follows
[project.yaml](../project.yaml). The build checks component edges,
literal calls, native exports, forbidden statements and cycles.

1. COBINSTRUMENT reads exact Linux argument bytes from procfs and reads a bounded regular file
   through CIREAD. It indexes physical lines without normalizing endings.
2. CIPARSE forks a capped worker. Rust passes the snapshot to the pinned
   cobfront front end. A memory-only copybook loader prevents source-driven
   filesystem access. The adapter returns raw lexical events and syntax
   nodes, including nested statement boundaries.
3. The fixed-format COBOL planner checks source positions, procedure
   structure, collisions and the final unconditional exit. CICHECK uses
   CIPLAN for stateless classification of each event. It has no I/O.
4. COBINSTRUMENT inserts declarations, entry and exit instructions and
   appends a map record per emitted line. It preserves the return register
   around SDK calls. The second parse permits only the bundled OTELREC
   copybook. The CLI compares ordered original and generated nodes,
   coordinates, nesting and CALL counts against its edit plan. An excluded
   or unselected loop never occupies the runtime SDK stack.
5. CIWRITE stages same-directory private files and uses no-replace hard
   links, map first, in a trusted directory. The CLI exits before any
   application runs. Only the compiled result depends on the SDK.

The Linux adapter handles file descriptors, process isolation and Rust
interoperation. The output SDK and benchmark fixture pins are recorded in
project.yaml. The Pages application consumes measured fixtures and runs a
COBOL stepping model using cobgl. There is no network path to a collector
from the static explorer. For rendering and browser limitations see the
[implementation notes](../specs/implemented/interactive-pages/IMPLEMENTATION.md).
