#!/usr/bin/env bash
# Gets Rattle at the pinned commit, and the tools that it needs. For a GitHub runner.
set -euo pipefail
source "$(dirname "$0")/config.sh"

mkdir -p "$HOME/.local/bin"
curl -sSfL --retry 3 -o /tmp/bazelisk \
  "https://github.com/bazelbuild/bazelisk/releases/download/$BAZELISK_VERSION/bazelisk-linux-amd64"
echo "$BAZELISK_SHA256  /tmp/bazelisk" | sha256sum --check --quiet
install -m 755 /tmp/bazelisk "$HOME/.local/bin/bazel"

git init -q "$RATTLE_SRC"
git -C "$RATTLE_SRC" fetch -q --depth 1 "$RATTLE_REPO" "$RATTLE_COMMIT"
git -C "$RATTLE_SRC" -c advice.detachedHead=false checkout -q --force FETCH_HEAD

if [ "${1:-}" = --with-rust ]; then
  cd "$RATTLE_SRC/antt"
  rustup toolchain install
  rustup target add x86_64-unknown-linux-musl
fi
