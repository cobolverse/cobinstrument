# Statement acceptance plan

See IMPLEMENTATION.md for the verification commands and measured results.

| ID | Input | Required observation |
| --- | --- | --- |
| TC-STMT-001 | Existing program option on fixed SORTER and free POSTAGE | Generated source and version 1 map match the checked-in captures exactly. |
| TC-STMT-002 | SORTER with both extra targets, default queue, console | One SORTER root, one PERFORM.L10 under it, two PERFORM.L12 siblings under L10 and one DISPLAY.L18 under the root. Unique span IDs, shared trace ID, exact PACKS 06 output. |
| TC-STMT-003 | SORTER perform only, then display only | Four total spans, then two. No extra telemetry from literals or comments. |
| TC-STMT-004 | Exclude 10, then exclude 12,18 | Two inner executions become direct children of the root in the first run. Only the outer child remains in the second. |
| TC-STMT-005 | Bad target order, repeated values, empty list, leading zero, 0, 4097, 33 exclusions, exclusions in program-only mode | Exit 2 line 0 without artifacts. Also accept legal lists at lengths 1 and 32 and the number 4096 syntactically. |
| TC-STMT-006 | Exclude an absent line or wrong target, exclude every selected site, select absent targets | Exit 5 at the first mismatched requested line or 0 for an empty result. |
| TC-STMT-007 | Last statement shares a line with ELSE, period, END-IF or another statement | Exit 5 at offending boundary. Excluding a valid but ambiguous site permits other independently safe sites. |
| TC-STMT-008 | Explicit IF branches, skipped DISPLAY, zero-iteration loop, multiline DISPLAY and CRLF | Only entered sites start, zero-iteration PERFORM starts once, exact output bytes, no DISPLAY content in telemetry. |
| TC-STMT-009 | 32 selected sites, then 33, maximum input lengths and depth | 32 accepted, extra site gives 4 at its start, 16 levels accepted, 17 gives 4. No truncation. |
| TC-STMT-010 | One repeated child invoked 30, 31 and 32 times, then pinned ARITH and PACKED | At most 31 child attempts, root closes last, no output changes. Queue capacity 32 keeps the root. Capacity 1 follows SDK overflow policy. |
| TC-STMT-011 | SDK disabled, always-off sampling and unavailable exporter | No child diagnostics, unchanged stdout, exit and filesystem, bounded shutdown. |
| TC-STMT-012 | Stub clobbers RETURN-CODE and fails nested START, then END with uncertain depth | No orphan END or child under a failed parent. Later siblings run after failed START. Unknown depth suppresses later span operations. FLUSH and STOP after initialization. |
| TC-STMT-013 | Adjacent close and open anchors, first statement instrumented, final DISPLAY before exit | Map v2 sites ordered by start, correct line kinds and anchors. Removing insertions restores the input and original AST. Repeated invocation is deterministic. |
| TC-STMT-014 | Existing paths, broken worker responses, generated scope mutation, unsupported CALL, SQL, COPY, early exit and reprocessing | Existing exit classes and no replacement or partial output. |

Generate at least 5,000 seeded cases varying format, spacing, nesting,
branches, comments, exclusions and shared boundaries. Compare accepted
maps and call positions to a separate model, and assert no artifacts on
rejection. Inject mutations deleting return restoration, changing a
parent, dropping a guard, moving a boundary or changing the attempt cap.
All must be detected. Preserve the repository mutation and coverage floors.
