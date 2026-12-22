# Alpine Merge Requests

All four Day-1 merge request branches are prepared and verified. Push each
branch from its repository fork, paste the corresponding description below,
and replace `!NNNN` placeholders once MR numbers exist.

| # | Repository | Branch | Description | Status |
|---|---|---|---|---|
| 1 | `alpine/aports` | `gcc-lra-pr120424` | `docs/mr/main-gcc/MR-1-lra.md` | Ready (8 upstream PR 120424 commits, `0044–0051`) |
| 2 | `alpine/aports` | `gcc-ada-runtime` (draft, stacked on 1) | `docs/mr/main-gcc/MR-2-ada-runtime.md` | Ready (`0052` time64 keeping `0034`, `0053` `Execution_Time`, `0054` shared `Unbounded`) |
| 3 | `alpine/abuild` | `arch-default-conf-v2` | `docs/mr/abuild/MR.md` | Ready (27-line `default-$CARCH.conf` fix on `3.19.0_rc2`, `make check` 113/113) |
| 4 | `alpine/aports` | `gprbuild-maintainer` | `docs/mr/gprbuild/MR1.md` | Ready (`pkgrel` 0->1, approved by `@achill` in `#alpine-devel` 2026-10-31) |

## Follow-up

- `testing/gprbuild` `26.0.0` (`gprbuild-26`, `docs/mr/gprbuild/MR2.md`):
  rebase onto `master` after MR 4 merges, fill in `!NNNN`, run `apkbuild-lint`,
  and push. Ships immediately on the 7 enabled arches without waiting for
  `main/gcc`; re-enable `armv7`/`armhf` and full `x86` `check()` once MRs 1 and
  2 land in edge.
- Remaining Ada toolchain aports follow in staged chunks after `gprbuild 26.0.0`
  merges (drop `testing/fswatch`, already packaged in Alpine `testing`).
