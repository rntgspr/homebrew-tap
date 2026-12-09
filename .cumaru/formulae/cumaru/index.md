---
human_revised: false
targets: [cumaru]
summary: cumaru formula; five pinned binaries (macOS and Linux musl, ARM64 and Intel, plus a Linux ARM64 FP16 build picked by CPU flags).
---

# cumaru

Context-oriented knowledge framework for AI-assisted work.

## Contract

- **Upstream:** [rntgspr/cumaru](https://github.com/rntgspr/cumaru) GitHub releases. Tags have **no** `v` prefix.
- **Artifacts:** five raw binaries, installed with `using: :nounzip`:
  - `cumaru-aarch64-apple-darwin`
  - `cumaru-x86_64-apple-darwin`
  - `cumaru-aarch64-unknown-linux-musl` (baseline, no FP16 required)
  - `cumaru-aarch64-unknown-linux-musl-fp16` (needs `fphp` and `asimdhp`)
  - `cumaru-x86_64-unknown-linux-musl`
- **Install:** the binary goes to `libexec/cumaru`. `bin/cumaru` is a Bash wrapper that blocks `cumaru upgrade` (except `--check` and `--help`) and execs the binary.
- **Linux:** depends on `curl` and `git`. On ARM64, `Cumaru.linux_arm64_fp16?` reads `/proc/cpuinfo` when the formula loads, before the download. It picks the `-fp16` build only when every `Features` line has `fphp` and `asimdhp`; any doubt picks the baseline. Nothing is refused. Tags up to 0.15.6 ship only the FP16 build, so never pin them with this logic. Physical ARM64 hardware without FP16 is not validated; only QEMU and a fake `/proc/cpuinfo` were tested.
- **Upgrade:** users run `brew upgrade rntgspr/tap/cumaru`.
- **Test:** `--version` matches the formula version, `help` lists `context`, bare `upgrade` fails with `managed by Homebrew`, and an offline `context` query ranks a fixture without creating `~/.cumaru`.
- **Bump risk:** one version change touches five URLs and five checksums.
