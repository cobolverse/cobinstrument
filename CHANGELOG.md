# Changelog

## [Unreleased]

### Breaking changes for 1.0.0

- Retire the cardchk CLI and LUHNCHK CALL inherited from the template.
- Introduce the experimental cobinstrument CLI, version 1 line map and
  static source explorer. The first release targets program spans on a
  restricted GnuCOBOL subset.

### Added

- Opt-in inline PERFORM and DISPLAY spans with per-line exclusions, a
  bounded child budget and version 2 source maps.

- An isolated cobfront adapter, COBOL planning and code generation, private
  two-file publication and a pinned cobotel integration.
- Differential tests for ARITH, PACKED, free-format code and SDK failures.
- A cob3d cutaway, COBOL-driven step controls and measured synthetic fixtures.

### Fixed

- Reject shared or prefix-only scope terminators. Verify ordered original
  and generated statement coordinates after reparsing.
- Preserve significant path spaces and reject padded CLI options on Linux.

- Keep full validation from recursively invoking evaluations inside the
  isolated grading checkout.
