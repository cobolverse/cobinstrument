# Development

## Get a working environment

**Devcontainer (recommended).** Open the repository in VS Code with the Dev
Containers extension, or in a GitHub Codespace. The container
(`.devcontainer/`) has GnuCOBOL 3, Python with the checks' modules, shellcheck,
pre-commit and gitleaks, and runs `make setup` when it's created.

**Your own machine (Ubuntu/Debian/WSL).**

```sh
make setup        # checks everything, apt-installs what's missing
make validate     # should pass on a fresh clone
```

Ubuntu 26.04 is the reference (its `gnucobol3` is GnuCOBOL 3.2; ADR-008).
Older releases ship 3.1, which `make setup` refuses.

Use Linux or WSL for the worker isolation and publication primitives.
Install Rust and Cargo, libcurl development headers and Node 24.
The default SDK checkout is build/sdk. Set COBOTEL_ROOT to an absolute
path at the exact pinned revision to reuse a local checkout in evaluations.
Set COBCOV to the absolute path of cobcov.py for coverage in those sandboxes.

## The loop

```sh
make build                    # build/cobinstrument
make unit                     # fast: the cutlass suites
make test                     # all suites
make validate                 # before every push
make mutation                 # after changing src/lib or tests
pre-commit install            # optional: format and lint on every commit
```

`make help` lists every target.

## Running the program

```sh
build/cobinstrument --instrument=program --format=free \
  --source examples/postage.cbl --output build/postage.cbl
```

## Debugging

See `.agents/skills/debugging/SKILL.md`. The short version: the tests build
with `cobc -debug` (runtime bounds checks), `cobc -ftrace -ftraceall` with
`COB_SET_TRACE=Y` prints each statement as it runs, and
`python3 third_party/cutlass/cutlass.py tests/unit --emit` shows the program
a test suite really runs.

## Coverage

```sh
git clone https://github.com/cobolverse/cobcov ../cobcov
git clone https://github.com/cobolverse/cobol2rust ../cobol2rust
git clone https://github.com/cobolverse/cobfront ../cobfront && (cd ../cobfront && cargo build --release)
make coverage
```

Needs Rust. CI's coverage job does this for you on every PR.

## Branches, commits, PRs

- Work on a branch; `main` only changes through PRs (the ruleset enforces it).
- Conventional Commits for commit messages and PR titles (CI checks titles).
- Fill in the PR template. Agents attach their run report (`make report`).

## Releasing

`.agents/skills/release-management/SKILL.md`. A person pushes the tag.
