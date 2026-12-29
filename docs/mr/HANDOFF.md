# Alpine Merge Requests

| # | Repository | Branch | Description | Status (2026-12-29) |
|---|---|---|---|---|
| 1 | `alpine/aports` (`!114442`) | `gcc-lra-pr120424` | `docs/mr/main-gcc/MR-1-lra.md` | **Merged** (and included in GCC 16.2.0) |
| 2 | `alpine/aports` (`!114443`) | `gcc-ada-runtime-g16` | `docs/mr/main-gcc/MR-2-ada-runtime.md` | **Merged** 2026-12-26; edge publishes `16.2.0-r2` on all nine arches. The `testing/gcc` carrier is removed. |
| 3 | `alpine/abuild` (`!594`) | `arch-default-conf-v2` | `docs/mr/abuild/MR.md` (initial Dec 19 draft) | **Open, CI green** at old `e706f6e6`; split locally into 5 per-language commits (C/C++, Go, D, Hare, Rust; `81d3d09`) pending harness and all-pairs verification |
| 4 | `alpine/aports` (`!114444`) | `gprbuild-maintainer` | `docs/mr/gprbuild/MR1.md` | **Merged** |
| 5 | `alpine/aports` (`!114655`) | `gprbuild-26` | `docs/mr/gprbuild/MR2.md` | **Merged** 2026-12-28; edge publishes `26.0.0-r0` on 6/9 arches (`ppc64le`, `riscv64`, `loongarch64` pending) |

## Follow-up

- **Wave 0** (`py3-e3-core`, `py3-e3-testsuite`, `py3-langkit`): staged, waiting on edge Python 3.15 rebuilds of dependencies.
- **Wave 1** (`xmlada`, `aunit`, `libadagpr`, `gnatcoll`, `gnatcoll-gmp`, `gnatcoll-iconv`, `gnatcoll-projects`): unblocked by `!114655` (does not depend on Wave 0); staged and verified on `x86_64` and `x86`, waiting on `gprbuild` `26.0.0` on the remaining 3 edge arches.
- The upstream GCC series has not been sent. Recheck it against the
  `PR ada/114065` commits of 2026-10-26 before mailing.
- Only the toolchain and development environment go to Alpine for now.  The
  personal Ada packages (`bracke-cryptolib`, `bracke-zlib`, `libsodium-ada`,
  `mustache-ada`, `imsg-ada`, `hbnf`, `buildabook`, `soja`) are held back:
  no chunk, staging or MR for them until requested.
- Drop `testing/gprbuild` once all nine edge arches publish `26.0.0`, and drop
  `testing/abuild` once `!594` lands in edge (`testing/fswatch` is already
  packaged in Alpine `testing`).
