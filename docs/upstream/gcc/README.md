# Upstream GCC Series and Bugzilla Drafts

Two 3-patch series, one per branch, each with a cover letter and formatted
for `gcc-patches@gcc.gnu.org`.

| directory | base | content |
|---|---|---|
| `trunk/` | `71d3346c0bb5` (17.0) | `0001` musl/glibc time64 via `adaint.c` wrappers, `0002` `Ada.Execution_Time` on Arm/RISC-V/S/390 Linux, `0003` shared `Ada.Strings.Unbounded` on s390x/riscv64 Linux |
| `gcc-16/` | `597705429867` (`releases/gcc-16`, 16.2.1) | the same three |

Bugzilla drafts:

| file | where |
|---|---|
| `pr114065-comment.txt` | comment on PR ada/114065, attach `t64.adb` |
| `pr118164-comment.txt` | comment on PR target/118164 |
| `report-exetim.txt` | new bug, component `ada` |
| `report-unbounded.txt` | new bug, component `ada` |
| `trunk/`, `gcc-16/` | `gcc-patches@gcc.gnu.org`, one thread each |

Verification status:

- All 6 commits pass `contrib/gcc-changelog/git_check_commit.py`.
- `i586-alpine-linux-musl` builds pass `time64_1` and `exetim1` on both
  `trunk/` and `gcc-16/` (`check-gnat`: 3777 passes / 4 failures on `trunk`,
  3757 passes / 3 failures on `gcc-16`).
- Primary-target `x86_64-pc-linux-gnu` bootstrap and `check-ada` run via
  `regtest.sh`; update each cover letter's `Testing:` paragraph from
  `/build/result.txt` before sending.
- Add DCO `Signed-off-by:` (`git format-patch -s` / `git am -s`) before
  mailing `gcc-patches@gcc.gnu.org`. Add PR numbers for `Execution_Time` and
  shared `Unbounded` once those bugs are filed.

There is no `gcc-15` series: GCC 15's clocks work until 2038.
