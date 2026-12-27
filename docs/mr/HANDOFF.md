# Alpine Merge Requests

Active recovery handoff: `/home/matthew/claude/HANDOFF-ada-on-alpine-2026-12-24.md`.

| # | Repository | Branch | Description | Status (2026-12-24) |
|---|---|---|---|---|
| 1 | `alpine/aports` (`!114442`) | `gcc-lra-pr120424` | `docs/mr/main-gcc/MR-1-lra.md` | **Merged** (and included in GCC 16.2.0) |
| 2 | `alpine/aports` (`!114443`) | `gcc-ada-runtime-g16` | `docs/mr/main-gcc/MR-2-ada-runtime.md` | **Merged** 2026-12-26; edge publishes `16.2.0-r2` on all nine arches. The `testing/gcc` carrier is removed. |
| 3 | `alpine/abuild` (`!594`) | `arch-default-conf-v2` | `docs/mr/abuild/MR.md` | **Open, pipeline green**, awaiting review |
| 4 | `alpine/aports` (`!114444`) | `gprbuild-maintainer` | `docs/mr/gprbuild/MR1.md` | **Merged** |

## Follow-up

- `testing/gprbuild` `26.0.0` is open as `!114655`.
- The upstream GCC series has not been sent. Recheck it against the
  `PR ada/114065` commits of 2026-10-26 before mailing.
- Only the toolchain and development environment go to Alpine for now.  The
  personal Ada packages (`bracke-cryptolib`, `bracke-zlib`, `libsodium-ada`,
  `mustache-ada`, `imsg-ada`, `hbnf`, `buildabook`, `soja`) are held back
  (David, 2026-12-26): no chunk, staging or MR for them until he says so.
- Remaining Ada toolchain aports follow in staged chunks after `gprbuild 26.0.0`
  merges (drop `testing/fswatch`, already packaged in Alpine `testing`).
