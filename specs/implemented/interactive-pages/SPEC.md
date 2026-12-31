---
id: interactive-pages
title: The Living COBOL Program
status: implemented
owner: "@iladin"
approved_by: "@iladin"
interfaces: [pages]
---

# The Living COBOL Program

## Purpose

A cutaway cobalt building links the source listing to its execution. Programs occupy buildings, sections floors, paragraphs rooms and calls bridges. Show a single open floor when a sample has no sections.

## Behaviour

1. Select a shipped fixed-format or free-format example. Switch between original and program instrumentation. Show both listings with true columns and a highlighted changed-line gutter. Picking an inserted line opens its source-map record and anchor. Original lines show their actual source numbers. Selecting a room or source range updates both views.
2. Step through an execution path, inspect nested inline PERFORM boundaries and expand a selected loop. Mark source-derived connections as static. Distinguish separately verified runtime observations. In program mode show exactly one measured span on sampled successful runs. Original mode shows none. Do not imply that each visited room, statement or loop emitted a span.
3. Include a separate read-only structural example with two programs, named sections, paragraphs and a static CALL. Highlight its bridge. Requesting unsupported instrumentation displays the real tool diagnostic and no generated source. Never transform a source in JavaScript.

Support Pause, Step and Reset without requiring a pointing device. Start paused on reduced-motion preference, disable drift, camera easing, pulses and continuous playback there, and update each step instantly. Keep the same data and controls on loss of WebGL 2. Missing or invalid fixture data clears the scene and offers a specific error, Retry and the documentation. Keep all fixture text inert.

## Public site contract

Serve relative static assets under `/cobinstrument/`. Provide linkable #demo, #install, #api, #architecture, #examples and #benchmarks sections. Include actual tested commands from the matching release, documented limits, a reproducible example, the repository and sibling project links. For every measured result show environment, revision, workload and method. Otherwise state that no result exists. Show synthetic data provenance adjacent to the demo.

## Compatibility and scope

This adds an experimental static interface after program-instrumentation. No stable product API changes. No live backend, credentials, production telemetry, user uploads, third-party analytics or external runtime dependencies.
