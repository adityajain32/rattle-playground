#!/usr/bin/env bash
# Builds Rattle's compiler from source, a stage at a time, so that a later job can go on from here.
#
# Rattle's bootstrap.sh starts over each time, and a GitHub job may only run for 6 hours. This runs
# the same steps, from Rattle's bootstrap/steps.sh, and marks each stage that is done. Stage 1, the
# longest, also resumes inside itself. With under 30 GiB of memory it runs fewer steps at once.
#
# Adapted from scripts/build.sh of github.com/Divij-Bhoj/rattle-playground (Apache-2.0), shortened
# and changed. SPDX-License-Identifier: Apache-2.0
set -euo pipefail
source "$(dirname "$0")/config.sh"
mkdir -p "$STATE"

[ "$(git -C "$RATTLE_SRC" rev-parse HEAD)" = "$RATTLE_COMMIT" ] || { echo "error: wrong Rattle commit" >&2; exit 1; }
echo "$RATTLE_BOOTSTRAP_SHA256  $RATTLE_SRC/rattle/bootstrap.sh" | sha256sum --check --quiet

memory_gib=$(awk '/^MemTotal/ { print int($2 / 1048576) }' /proc/meminfo)
slots=$(command nproc)
if [ "$memory_gib" -lt 30 ]; then
  fit=$((memory_gib / 5))
  [ "$fit" -ge 1 ] || fit=1
  [ "$fit" -ge "$slots" ] || slots=$fit
fi
export slots JOBS=$slots CARGO_BUILD_JOBS=$slots
nproc() { echo "$slots"; }   # Rattle's steps ask this how much to run at once.
export -f nproc
echo "$memory_gib GiB of memory, so up to $slots steps at once"

# A healthy build can be silent for an hour, so show that it is alive.
( while sleep 300; do
    awk -v stage="$(cat "$STATE/current" 2> /dev/null)" -v now="$(date +%H:%M)" '/^MemTotal/ { t = $2 } /^MemAvailable/ { a = $2 }
      END { printf "[%s] stage %s, %.1f GiB in use\n", now, stage, (t - a) / 1048576 }' /proc/meminfo
  done ) &
heartbeat=$!
trap 'pkill -P $heartbeat 2> /dev/null || true; kill $heartbeat 2> /dev/null || true' EXIT

cd "$RATTLE_SRC/rattle"
source bootstrap/steps.sh
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache

# Rattle's own `compile` starts every crate's object step at once. This has the same steps, but a limit.
compile() {
  local crate job running=()
  for crate in $(crates "$3"); do
    echo "  $(name "$crate")"
    while [ ${#running[@]} -ge "$slots" ]; do
      wait "${running[0]}"
      running=("${running[@]:1}")
    done
    source_step "$1" "$2" "$crate" "${4:-object}" &
    running+=($!)
    source_step "$1" "$2" "$crate" interface
    source_step "$1" "$2" "$crate" codegen-interface
  done
  for job in "${running[@]}"; do wait "$job"; done
}

fresh() { rm -rf "build/stage$1"; mkdir -p "build/stage$1"; }

stage_0() { build_antt; generate_sources; bootstrap/mounts/generate.sh; }
stage_1() { mkdir -p build/stage1; compile_with_antt build/stage1/bootstrap; }
stage_2() {
  fresh 2
  compile_with_prover build/stage1/bootstrap build/stage2
  build_image
  link build/stage1/bootstrap build/stage2 rattle --image "$image"
}
stage_3() {
  fresh 3
  optimize build/stage2/rattle build/stage3
  link build/stage2/rattle build/stage3 rattle --image "$image"
}
stage_o3() {
  fresh "$1"
  optimize "build/stage$(($1 - 1))/rattle" "build/stage$1" -O3 --profile compiler/cli/rattle/profile.txt
  link "build/stage$(($1 - 1))/rattle" "build/stage$1" rattle --image "$image"
}
stage_4() { stage_o3 4; }
stage_5() { stage_o3 5; }
stage_check() {
  diff --recursive --brief build/stage4 build/stage5
  install build/stage5/rattle build/rattle
  echo "Stages 4 and 5 are equal."
  sha256sum build/rattle
  if echo "$OTHERS_RATTLE_SHA256  build/rattle" | sha256sum --check --status; then
    echo "The same bytes as two other people's published builds."
  else
    echo "::warning::The compiler differs from other people's published builds."
  fi
}

for stage in 0 1 2 3 4 5 check; do
  if [ -f "$STATE/done-$stage" ]; then echo "Stage $stage: done before"; continue; fi
  echo "== Stage $stage, $(date -u +%H:%M) UTC"
  echo "$stage" > "$STATE/current"
  started=$SECONDS
  "stage_$stage"
  printf '%s\t%s\n' "$stage" $((SECONDS - started)) >> "$STATE/seconds.tsv"
  touch "$STATE/done-$stage"
  echo "== Stage $stage took $(((SECONDS - started) / 60)) min in this job"
done
