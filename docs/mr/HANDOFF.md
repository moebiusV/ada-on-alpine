# Alpine Merge Requests

Active recovery handoff: `/home/matthew/claude/HANDOFF-ada-on-alpine-2026-12-24.md`.

| # | Repository | Branch | Description | Status (2026-12-24) |
|---|---|---|---|---|
| 1 | `alpine/aports` (`!114442`) | `gcc-lra-pr120424` | `docs/mr/main-gcc/MR-1-lra.md` | **Merged** (and included in GCC 16.2.0) |
| 2 | `alpine/aports` (`!114443`) | `gcc-ada-runtime-g16` | `docs/mr/main-gcc/MR-2-ada-runtime.md` | **Verified on GCC 16.2.0, staged, not pushed** (`548056f0`; also built on all other arches as a cross compiler; 32-bit glibc `_TIME_BITS=64` tested on Debian, which needed `#include <sys/time.h>` in 0052): David runs `~/claude/ada-scratch/submit-gcc-ada-runtime-g16/push-mr.sh`. All further `main/gcc` patches for the Ada work go in this MR. |
| 3 | `alpine/abuild` (`!594`) | `arch-default-conf-v2` | `docs/mr/abuild/MR.md` | **Open, pipeline green**, awaiting review |
| 4 | `alpine/aports` (`!114444`) | `gprbuild-maintainer` | `docs/mr/gprbuild/MR1.md` | **Merged** |

## Follow-up

- `testing/gprbuild` `26.0.0` (`gprbuild-26`, `docs/mr/gprbuild/MR2.md`):
  rebased 2026-12-24 (`c7b51273`), all arches enabled, shown on all nine;
  staged in `~/claude/ada-scratch/submit-gprbuild-26/`. Push after `!114443`
  merges.
- The upstream GCC series has not been sent. Recheck it against the
  `PR ada/114065` commits of 2026-10-26 before mailing.
- Remaining Ada toolchain aports follow in staged chunks after `gprbuild 26.0.0`
  merges (drop `testing/fswatch`, already packaged in Alpine `testing`).
