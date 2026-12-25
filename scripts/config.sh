# shellcheck shell=bash
# shellcheck disable=SC2034
# Pinned versions. Other scripts source this file.
RATTLE_REPO=https://github.com/anthropics/rattle.git
RATTLE_COMMIT=3237c1496bb7566637d2bacf51c67d8c984d4e56
# build.sh follows this exact bootstrap.sh, and stops if it differs.
RATTLE_BOOTSTRAP_SHA256=82bbbe8df00de2a233756fd8ff82f5ec02373d0a414b0c2dbfbabb9efe449046
# What two other people published for this commit. Only compared, never downloaded or run.
OTHERS_RATTLE_SHA256=f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
BAZELISK_VERSION=v1.31.0
BAZELISK_SHA256=37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RATTLE_SRC=$ROOT/rattle-src
STATE=$ROOT/.build-state
export PATH=$HOME/.local/bin:$HOME/.cargo/bin:$PATH
