# Rattle playground (in progress)

A visual playground that will teach [Rattle](https://github.com/anthropics/rattle), a Rust-like language with proofs, in plain words.

> **Unofficial.** Not affiliated with or endorsed by Anthropic. Rattle is a research preview that is not maintained and not security audited. Don't use it for production or on code that you don't trust.

There is no site yet. For now, this repository builds Rattle from its source at a pinned commit, runs it on a small example, and saves exactly what it said.

| Path | Contents |
|---|---|
| `examples/` | A lesson's code, contracts and proofs, in a working version and broken ones |
| `scripts/build.sh` | Builds the compiler in stages |
| `scripts/record.py` | Runs Rattle on the examples, and saves the raw output as JSON |

## Credits

Rattle is © 2026 Anthropic PBC, under the Apache License 2.0, and the files in `examples/max` are adapted from it. `scripts/build.sh` and the split into parts are adapted from [Divij-Bhoj/rattle-playground](https://github.com/Divij-Bhoj/rattle-playground), under the same license, a copy of which is in [`scripts/LICENSE`](scripts/LICENSE).
