# The living COBOL program

The SORTER and POSTAGE captures include actual instrumented source and
line-map bytes. DISPATCH has two programs with an unsupported section
header and a static CALL. Its refusal message comes from the CLI. See
scripts/fixtures.py for compilation and capture. The separate visit build
adds DISPLAY markers to parser-selected statements. It supplies the
teaching path, distinct from the measured SDK span.

BUILDING.cob steps through a path and computes positions from nesting.
tests/browser/verify.mjs compares 5,000 five-input sequences against
GnuCOBOL. The browser compiles the same program with cobgl. The engine
compiles the material and geometry passes. The bridge uses cob3d's cast
and real pin and pick calls. The source panes use the actual CLI map.

The site lock covers 75 release files including engine source and notices.
Changes require inspection before regenerating tools/site.lock. The
manifest records the producer commit at capture, plus fixture hashes.
The publisher packages only locked files after merge to main.

Chrome with SwiftShader passed desktop and phone-width checks (1440 and
390 CSS pixels), plus the no-WebGL mode at 390. The scenario checks Step,
Reset, reduced motion, loop expansion, changing samples, line selection,
context loss, a corrupt fixture and Retry. These are emulated viewports.
The regression test compares captured SwiftShader samples at three points,
including the center, and the first projected pin at 1440x900 and 390x844
on Windows. It clicks the projected point and verifies the CPU pick and
repeatability after rotation and reset. A physical touch device, a screen
reader, human approval of the reference pixels and cross-browser rendering
remain unverified.
