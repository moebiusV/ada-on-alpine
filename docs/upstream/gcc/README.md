# GCC texts (not posted)

GCC declines legally significant LLM-generated contributions, and anything
derived from them; small ones may be taken if marked `Assisted-by:`; test
cases are excepted.  https://gcc.gnu.org/ai-policy.html (2026-07-29).

Two series, one per branch, each with a cover letter; prepared to GCC's
format, each AI-written patch marked `Assisted-by:`.  **Current policy would
decline the musl time64 patch** (far over the threshold); the cover letters say
so, for the author to take up with GCC.  The other two are about 13 and 15
lines.  General discussion: gcc@gcc.gnu.org.

| directory | base | content |
|---|---|---|
| trunk/ | 71d3346c0bb5 (17.0) | musl time64, Execution_Time, shared Unbounded |
| gcc-16/ | releases/gcc-16 (16.2.1) | the same three |

Drafts, to be rewritten in your own words before posting:

| file | where |
|---|---|
| pr114065-comment.txt | comment on PR ada/114065, attach t64.adb |
| pr118164-comment.txt | comment on PR target/118164 |
| report-exetim.txt | new bug, component ada |
| report-unbounded.txt | new bug, component ada |
| trunk/, gcc-16/ | gcc-patches@gcc.gnu.org, one thread each |

All 6 commits pass contrib/gcc-changelog/git_check_commit.py.  GCC needs a
Developer Certificate of Origin sign-off or a copyright assignment; only you
can add it (`git am -s`).  Add PR numbers for Execution_Time and shared
Unbounded once the bugs exist.  GCC expects "bootstrapped and regression
tested": not done.  Queued (logs in ~/claude/ada-scratch/gcc-mr/logs/):
32-bit musl builds with the gnat tests (up-*.log) and x86_64-linux-gnu
bootstrap with check-ada (regtest-*.log); update the cover letters' Testing
paragraph from them before sending.

There is no gcc-15 series: that branch's clocks work until 2038.
