---
id: statement-spans
title: Trace inline PERFORM and DISPLAY within one program
status: implemented
owner: "@iladin"
approved_by: "@iladin"
interfaces: [cobinstrument, cobinstrument-map]
---

# Statement spans

## Problem

A batch operator can time a job today. To isolate time spent in a loop
or printing its result, they need nested measurements without recording
business values. SORTER runs its inner loop twice and displays one answer.
That gives a small, verifiable parent-child graph.

## Behaviour

Keep [program instrumentation](../../implemented/program-instrumentation/SPEC.md)
unchanged when invoked with `--instrument=program`. Inherit its four
required options, limits, exclusions, diagnostics and publication rules.
Add these three exact option values.

| Instrument option | Additional statements selected |
| --- | --- |
| `--instrument=program,perform` | Inline PERFORM UNTIL |
| `--instrument=program,display` | DISPLAY to standard output |
| `--instrument=program,perform,display` | Both of the above |

Only in these modes allow one optional `--exclude-lines=12,18` style
argument. Its value is a strictly increasing comma-separated list of
1 to 32 decimal original start lines, each 1 through 4096 without leading
zeros. Exclude just that statement. Descendants remain eligible. Invalid
arguments including duplicate options, target reordering, unknown targets,
empty exclusions or out-of-range numbers return 2. The root is mandatory.

Use parsed statements, including statements inside explicit IF branches.
Reject an excluded line that is missing or does not start a requested
statement with 5 at the requested line. Apply exclusions before checking
the following rules. Require at least one remaining site overall, else 5
at line 0. Permit up to 32 selected static sites combined. Return 4 at
the 33rd. Do not broaden the existing source grammar.

* A selected statement must start at the first token of its physical line
  and end at the last token of its final physical line. No following period
  on that line, sentence period immediately following on a separate line,
  or implicit scope. A PERFORM ends at its own END-PERFORM. A DISPLAY may
  span several lines, with or without END-DISPLAY.
* Reject an ambiguous selected boundary with 5 at the offending physical
  line. Never extract a substring or move a period. Exclusion can bypass
  only the additional site checks, never the base grammar.
* Conditional execution remains conditional. Each execution of a selected
  PERFORM yields one child spanning the entire operation, including its
  condition test even on zero iterations. Do not start an extra span per
  iteration. A selected nested PERFORM may execute many times. Each
  executed DISPLAY has one child regardless of the number of operands.
* A child is under the closest active selected ancestor, otherwise under
  the program. Name it `PERFORM.L12` or `DISPLAY.L18` from the original
  start line, decimal without leading zeros. Record no values, source
  text, labels, argument strings, arguments to DISPLAY or paths.
* Limit additional START attempts to the first 31 eligible executions per
  program, in execution order. Attempts include failed starts. After
  exhausting the budget, run the application normally with no more child
  STARTs. Close previously opened spans. This reserves space for the root
  in the default SDK queue of 64. Operators configuring fewer than 32
  slots accept normal SDK overflow policy, including potential root loss.
* Never attempt a child without a successful root START. If START fails,
  suppress that site's descendants until its lexical end, never issue its
  END, and allow later siblings. If an END leaves stack depth uncertain,
  abandon further span operations including root END. Still FLUSH and
  STOP a successfully initialized session. Preserve RETURN-CODE at every
  boundary including errors. Never print from generated code. Sampling,
  transport, drop accounting and exporter choice remain SDK responsibilities.

### Map version 2

Use version 2 only in the new modes. Retain all version 1 top-level
fields and the per-line `out`, `in`, `kind` records. Add a top-level
`sites` array in source order. Each entry contains exactly `target`
(`perform` or `display`), `first` and `last` (inclusive original
physical line numbers), and `name` (the fixed SDK label). Only selected
sites appear. Additional line kinds are `perform-open`, `perform-end`,
`display-open`, `display-end`. Open maps to first. End maps to last + 1.
As in version 1, all inserted lines point to the next original physical
line. Adjacent insertions at the same line use the order entry, child
end, child open, exit, omitting absent blocks. Each original line occurs
once and all original bytes remain in order.

## Compatibility

Both interfaces are experimental. Existing program-only outputs and map
bytes, error handling and Pages samples remain unchanged. New modes are
opt-in. Unsupported syntax and options fail atomically under the existing
exit-code contract. Every output is subject to in-memory reparse.

## Non-goals

Static and dynamic CALL, cross-paragraph and section edges, PERFORM THRU,
SQL, transactions, file operations, structured payload capture, implicit
scope, new source dialects, unlimited tracing and live browser compilation
need separate evidence and approval.
