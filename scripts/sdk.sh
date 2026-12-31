#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build the approved static SDK. A supplied source tree is never modified
# except by its own build. CI and clean checkouts fetch only the pin.
set -euo pipefail
cd "$(dirname "$0")/.."
rev=$(cat third_party/cobotel/VERSION)
target=${COBOTEL_ROOT:-build/sdk}
if [ ! -d "$target/.git" ] && [ -z "${COBOTEL_ROOT:-}" ]; then
  git init -q "$target"
  git -C "$target" fetch --depth=1 https://github.com/cobolverse/cobotel.git "$rev"
  git -C "$target" checkout -q --detach "$rev"
fi
if [ "$(git -C "$target" rev-parse HEAD)" != "$rev" ]; then
  echo "Expected cobotel $rev in $target" >&2
  exit 1
fi
cmp third_party/cobotel/OTELREC.cpy "$target/src/copy/OTELREC.cpy"
make -C "$target" build
