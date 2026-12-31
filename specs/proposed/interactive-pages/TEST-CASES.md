# Acceptance for The Living COBOL Program

All checks below are proposed. No reference images or runtime results have been produced.

| ID | Action | Expected |
|---|---|---|
| TC-PAGE-001 | Select each program variant | Exact source and map bytes match CLI artifacts. Reconstruct original bytes using original rows only. |
| TC-PAGE-002 | Step nested PERFORM then change sample | Highlight the correct outer and inner ranges. No stale source position, span or camera selection. |
| TC-PAGE-003 | Select original then program | Equivalent application effects, zero then one actual span, without paragraph or loop spans. |
| TC-PAGE-004 | Pick a static CALL and attempt transformation | Correct target highlighted, unsupported status matches the CLI and no invented output is available. |
| TC-PAGE-005 | Load at 1440×900 and 390×844 under the project prefix | All assets load locally, no unexpected network requests, no page overflow. Installation, docs and example links work. |
| TC-PAGE-006 | Keyboard-only navigation, touch, 200% zoom and screen reader | Visible focus, descriptive names, no traps, every scene selection has an equivalent list action and announced status. |
| TC-PAGE-007 | Set reduced motion before load and while playing | No automatic movement or easing, Step and Reset remain functional. |
| TC-PAGE-008 | Disable WebGL then lose context mid-selection | Same selection and data visible in fallback. No crash or duplicate event on restoration. |
| TC-PAGE-009 | Corrupt a fixture, digest, path or schema and retry | No stale scene or script execution. Specific diagnostic. Valid reload recovers. |
| TC-PAGE-010 | Compare fixed camera and clock snapshots against reviewed reference | Selected IDs agree with CPU picking. Projected centers within 1 CSS pixel. Compare stable interior swatches to reference within 4/255 per RGB channel. Record renderer and viewport. |
| TC-PAGE-011 | Inspect clean release artifact and provenance | Revision and hashes match producers. No private data, credentials or unlisted files. Re-run documented commands. |

## Properties

Compare COBOL state transitions across GnuCOBOL and cobgl for at least 5,000 deterministic legal input sequences. Require identical IDs, counts and decisions. Reset restores the initial state. Rendering additional frames without simulation steps never changes measured data. Run real browser checks on desktop and mobile viewport sizes and disclose emulation separately from hardware testing.
