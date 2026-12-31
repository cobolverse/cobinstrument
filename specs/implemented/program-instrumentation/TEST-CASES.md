# Program instrumentation acceptance cases

The integration suite exercises these contracts. Use the pinned inputs in DESIGN.md. Compile both
variants with GnuCOBOL 3.2 and identical optimization, warnings as errors
and explicit format. Link only the transformed variant with the SDK.
Use fresh private directories and controlled environments. Compare stdout
and stderr byte-for-byte, exit status and all created or modified files
except the designated telemetry sink. No user files or database effects
are permitted by this subset. Detect timeouts separately from normal exits.

| ID | Stimulus | Required result |
|---|---|---|
| TC-INST-001 | Fixed ARITH, file export, always sampled | Exit 0, exact six lines including phase markers, one SDK span named ARITH |
| TC-INST-002 | Fixed PACKED, OTLP/HTTP test receiver | Same six lines as its own baseline, one PACKED span, no payload or source attributes |
| TC-INST-003 | Free, unnamed paragraph, CRLF, GOBACK, RETURN-CODE set to 37 | Exit 37 with original bytes and endings intact |
| TC-INST-004 | Fixed comments, literals containing STOP RUN and COPY, mixed case | Exactly three blocks at real anchors, uppercase name, generated text in columns 8–72 |
| TC-INST-005 | ARITH map and repeat in a different directory | Byte-identical result and map, declaration/entry/exit anchors 15/17/37, complete exact reconstruction |
| TC-INST-006 | Disabled default, unsampled run, unavailable exporter | Preserve observable results, no extra stdout or leaked errors, bounded SDK shutdown |
| TC-INST-007 | Inject SDK failure and changed return register on each call in turn | No END without START, no STOP without INIT, STOP after failed FLUSH, original register restored at both sites |
| TC-INST-008 | Omit, repeat or add an option, invalid format, empty path, request call or SQL instrumentation | Exit 2, no artifacts |
| TC-INST-009 | Source missing, unreadable, directory, pipe or symlink | Exit 3 without blocking or reading through links |
| TC-INST-010 | Valid inputs at 262144 bytes and 4096 lines independently, then one above each | Accept at limit, reject excess with 4 |
| TC-INST-011 | Fixed 80 with blank tail and free 255, then 81 or 256, code past 72, tabs, NUL, missing final newline, mixed endings | Accept valid boundaries, reject violations with 4 |
| TC-INST-012 | IF and inline PERFORM nested 16 and 17 deep | Accept 16, reject 17 with 4 |
| TC-INST-013 | GO TO, handler, nested or multiple exits, no exit, EXIT PROGRAM, THRU or paragraph fallthrough | Exit 5 for each, no partial transformation |
| TC-INST-014 | COPY REPLACING, REPLACE, directives, debugging or continuation lines, nested or recursive program | Exit 5, no filesystem copybook reads |
| TC-INST-015 | CALL literal or dynamic, CANCEL, SQL, indexed file or unsupported operation | Exit 5, no effects |
| TC-INST-016 | Reserved identifier, duplicate pass, alias, malformed source, missing name, ambiguous shared-line anchor | Exit 5 for each |
| TC-INST-017 | Truncated parser response, impossible offset, timeout, worker crash, malformed generated scope | Exit 6 and discard staged state |
| TC-INST-018 | Existing output, map, dangling link, source alias, unavailable directory, injected close or publish failure | Exit 7, unchanged prior contents, no newly published pair or stray map on handled failure |
| TC-INST-019 | Diagnostics with source literals resembling secrets and shell syntax | Exact code and line only on stderr, no execution or source disclosure |
| TC-INST-020 | Console explicitly enabled | Telemetry only on stderr, unchanged stdout, files and exit status |
| TC-INST-021 | Names of lengths 1 and 30, followed by 31 or illegal trailing hyphen | First two accepted, others fail with 5 |

## Properties

Generate at least 5,000 deterministic bounded cases per full run and
retain failing seeds. Vary spacing, case, literals, comment placement,
nesting and line endings. Every accepted output must reconstruct its
input exactly, map each original line once in order, and preserve the
original AST after removing the three edits. Every rejected input must
leave files unchanged. Include malformed lexical and AST events. Check
that a failure cannot influence the next planner invocation.

Run a separate differential corpus of terminating, reviewed examples.
Consider cobsmith and crustsmith seeds, reporting accepted and rejected
counts separately. Minimize divergent cases with cobreduce using the
same differential predicate. Keep the template's 95% mutation and 90%
line coverage floors. A surviving mutation that removes RETURN-CODE
restoration, shifts the terminal anchor or treats a nested exit as safe
blocks acceptance.
