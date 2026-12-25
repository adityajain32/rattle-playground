#!/usr/bin/env python3
"""Runs Rattle on each example, and saves exactly what it said as JSON.

An example is a folder examples/LESSON/VERSION with a BUILD.bazel. This records the exit status and
the whole output, and judges nothing: a failed build may be a failed proof or a broken setup.
"""
import hashlib, json, os, pathlib, re, subprocess, sys, time
from datetime import datetime, timezone

ROOT = pathlib.Path(__file__).resolve().parent.parent
RATTLE = ROOT / "rattle-src/rattle"
RESULTS = ROOT / "results"
DISK = f"--disk_cache={pathlib.Path.home()}/bazel-disk"
os.environ["PATH"] = f"{pathlib.Path.home()}/.local/bin:{os.environ['PATH']}"


def bazel(*arguments):
    command = ["bazel", *arguments]
    started = time.monotonic()
    done = subprocess.run(command, cwd=ROOT / "examples", text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    seconds = round(time.monotonic() - started, 1)
    print(f"$ {' '.join(command)}\n{done.stdout}\nexit {done.returncode}, {seconds} s\n", flush=True)
    return {"command": " ".join(command).replace(str(pathlib.Path.home()), "~"),
            "exit_code": done.returncode, "seconds": seconds, "output": done.stdout}


RESULTS.mkdir(exist_ok=True)
commit = subprocess.check_output(["git", "-C", RATTLE, "rev-parse", "HEAD"], text=True).strip()
compiler = hashlib.sha256((RATTLE / "build/rattle").read_bytes()).hexdigest()

# Apart from the examples, so that their times are their own.
library = bazel("build", DISK, "@rattle//library/std")
(RESULTS / "library.json").write_text(json.dumps({"rattle_commit": commit, "compiler_sha256": compiler, **library}, indent=2))
if library["exit_code"]:
    sys.exit("Rattle's own library didn't build, so nothing can be said of the examples")

for build in sorted((ROOT / "examples").glob("*/*/BUILD.bazel"), key=lambda path: (path.parts[-3], path.parts[-2] != "working")):
    folder = build.parent
    lesson, version = folder.parts[-2:]
    target = re.search(r'name = "(\w+)"', build.read_text())[1]
    label = f"//{lesson}/{version}:{target}"
    record = {
        "lesson": lesson, "version": version, "rattle_commit": commit, "compiler_sha256": compiler,
        "recorded_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "files": {str(path.relative_to(folder)): path.read_text() for path in sorted(folder.rglob("*")) if path.is_file()},
        "build": bazel("build", DISK, label),
        "dev": bazel("run", DISK, f"{label}.dev"),
    }
    (RESULTS / f"{lesson}-{version}.json").write_text(json.dumps(record, indent=2, ensure_ascii=False))

# Without a working version that passes, the failures say nothing.
passed = [json.loads(path.read_text())["build"]["exit_code"] == 0 for path in RESULTS.glob("*-working.json")]
sys.exit(0 if passed and all(passed) else "a working version didn't pass")
