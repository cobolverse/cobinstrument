# Design for The Living COBOL Program

## Data contract

Use original synthetic samples owned by the project. Generate program variants with the actual CLI and capture the version 1 lines map, instrumented source, compile results and OTLP output. Compare stdout, exit status and file effects with the unmodified build. Use deterministic loop bounds and an independently verified execution transcript for teaching steps, clearly labeled apart from measured spans. Syntax ranges come from the reviewed parser with original byte offsets.

Use a release-local manifest containing schema version 1, project, producer commit, synthetic flag true and an explicit list of assets with relative paths, byte lengths and SHA-256 digests. Validate size, schema, references and digest before use. Cap decoded fixtures at 4 MiB in total. Reject absolute paths, parent traversal, unknown versions, broken links and missing provenance. Build from a clean allowlist. Reject secrets and real operational data before packaging.

## Rendering and computation

BUILDING consumes up to 256 source ranges and 512 transcript steps and maps nesting to cutaway coordinates. Display only populated levels. Side-by-side source panes collapse to tabs on phones. In text mode offer an expandable hierarchy and the same source map.

Use cob3d createEngine, createCast, cast.passes and engine.build. Use cobgl compile with the JS target for reviewed fixed-format COBOL state calculations and its GLSL target for material passes. Keep JavaScript to loading, tables, accessibility and browser I/O. Never compile fixture text. For each frame poll input, step controls, begin, pin and pick using current camera matrices, then end. Overlay gets pointer priority and draws last. Cross-check the same calculation against GnuCOBOL. Keep the DOM inspector usable during GPU initialization or failure.

## Ownership and approvals

In the implementation PR add project.yaml component pages (path site, kind tool, depends_on []), add pages to tests dependencies and no_go_to scope, register pages (kind api, stability experimental, spec specs/implemented/interactive-pages/SPEC.md), commands site and site_check for make site and make site-check, and generated build/pages via make site. Include site-check in validation without removing gates. No public CALL interface or copybook change. Exchange data with the product via generated fixtures only.

Proposed pins are [cob3d](https://github.com/cobolverse/cob3d/tree/237ed24f730d138306706d296f3b02511d76ecf5) and its bundled [cobgl](https://github.com/cobolverse/cobgl/tree/58c42262ca1d0ed3b140f5be214b16723cccbc90). No redistribution license was located in the inspected engine trees. On 2026-12-31 owner @iladin, acting as rights holder, authorized MIT redistribution of the pinned cob3d and bundled cobgl sources; the vendored copies remain unmodified with their upstream MIT license and notice intact, and the approval is recorded in each site engine NOTICE.txt. Record upstream revisions, licenses, notices and hashes with unmodified copies. Review and pin browser tooling and Actions before use. Require human dependency approval and protected-path authorization for project.yaml and the Pages workflow. Deploy the checked artifact only from approved main. No PR deployment privileges.

## Alternatives and risks

A recording alone cannot support selection, independent timing or accessibility. A second graphics engine would duplicate camera and picking behavior. Compare the GPU with reference output, keep timing data independent of frame rate and expose a nonvisual representation for every selectable object.
