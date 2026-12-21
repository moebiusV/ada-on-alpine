# Alpine MRs, state of 2026-12-19 (nothing pushed or posted)

gcc: four branches in ~/claude/aports-gprbuild, patch copies in main-gcc/v3/,
texts main-gcc/MR-{1..4}-*.md.  Open in this order, one at a time:
gcc-lra-pr120424, gcc-ada-time64, gcc-ada-exetim (stacked on time64),
gcc-ada-shared-unbounded.  When one merges, rebase the next: pkgrel, patch
numbers, checksums.  MR 2 is the small patch on top of 0034 (2026-12-19); the
C_Time backport is kept on the -ctime branches and is not proposed.
GCC: ../upstream/gcc/{trunk,gcc-16}/ (read its README: current policy would
decline the musl patch).  No gcc-15 series.
Test builds: detached queue ~/claude/ada-scratch/gcc-mr/tools/queue.sh
(aport, series, cross, regtest; memory gated, one at a time, restartable);
progress in logs/driver.log.  Update the Testing paragraphs from the logs.
abuild: branch arch-default-conf-v2 in ~/claude/aports-abuild (on rc2,
make check 113/113); post abuild/ISSUE.md first, then abuild/MR.md.

Everything below is older history.

# Handoff: Alpine MRs for the Ada stack (written 2026-12-14, silentpc)

> **UPDATE 2026-12-14 20:32 (IRC, #alpine-devel): Sertonix (main/abuild) does NOT want the
> abuild change.**  His words: "I don't think we want to just drop that flag.
> Does there exist an issue/patch for the GCC bug? If not we would probably
> exclude the flag only in the APKBUILDs where it's necessary."  So: the abuild
> MR is ON HOLD (do not post; `arch-default-conf` too); the flag is stripped
> per APKBUILD, as `gprbuild-26` already does for armv7/armhf; and the thing
> he asks for is a GCC issue or patch for the `-Os -fstack-clash-protection`
> ARM miscompile (task 1 item 2 below becomes: search, then prepare a
> Bugzilla report for the user to file; reproducer and binder source are in
> docs/bugs/armv7-gcc-stack-clash-miscompile/).  The user told him "I'm
> preparing the gcc MR", but that MR (main/gcc 0044-0046) is the time64 /
> Unbounded fix, a different bug: it does not answer his question.


You are resuming from the laptop.  Everything below is on silentpc
(`ssh silentpc`; work under /home/matthew/claude/).  Nothing has been pushed,
posted or filed anywhere.  Do not push, post an MR, file a bug or send mail
without the user's explicit word.

## Task 1 for the laptop: GCC Bugzilla (browsectl)

Bugzilla blocks bots from silentpc, so nobody has searched it.  Use
`./browsectl fetch URL` (or the browse skill) on the laptop; quit the browser
when done (RAM).  Search https://gcc.gnu.org/bugzilla/ for each, read the
bug, note status, resolution, target milestone, whether musl is mentioned:

1. PR ada/114065 (the glibc time64 series).  Does it, or any follow-up,
   cover musl?  Is it fixed on gcc-15/16/trunk?  Our 0044 patch
   (docs/bugs/gnat-32bit-musl-time64-mismatch/) fixes 32-bit musl: Ada
   imports clock_gettime, nanosleep, pthread_cond_timedwait and select by
   plain name, which on 32-bit musl take a 32-bit time_t.
   Search terms: ada time64, "time_t" musl ada, GNAT.Sockets select time64,
   System.C_Time.
2. The ARM miscompile: `-Os -fstack-clash-protection`, Thumb-2, GCC 15.2.0,
   a local stored below sp (`str r2, [r7, #-8]` with r7 == sp) across a PLT
   call, in the GNAT binder's adainit.  Also PR target/85005 (the ARM
   stack-clash code).  Search: stack-clash arm thumb2 below stack pointer,
   -fstack-clash-protection arm wrong-code, "red zone" arm stack clash.
   Report: docs/bugs/armv7-gcc-stack-clash-miscompile/report.txt (it has the
   reproducer and the binder source).
3. Unbounded strings on s390x and riscv64: Makefile.rtl picks the plain
   Ada.Strings.Unbounded for them; "Shared_Wide_Wide_String_Access is
   undefined" in a-szuvau.adb when code uses the shared one (AdaCore VSS).
   Search: "Shared_Wide_Wide_String_Access", Makefile.rtl s390x riscv64
   unbounded, a-strunb-shared.
4. Anything on gcc-patches/gcc-bugs about the same three, if reachable.

Save every page's text and a one-paragraph finding per item under
`/home/matthew/claude/ada-scratch/bugzilla/` on silentpc (ssh or scp), named
by PR number, with the URL and fetch date: research is kept, not thrown away.
Then update the placeholders listed below, and tell the user what you found
(especially: is there an existing PR for each, or is it new).  Filing a new
report is the user's call.

## State of the work

Goal: get the Ada toolchain aports (44 in ~/claude/ada-on-alpine/testing) into
Alpine, gprbuild first.  Full plan (chunks 0a..9): see
/home/matthew/.claude-opusplan/plans/look-in-the-chronicle-tender-fox-*.md.
Decisions: two gprbuild MRs; v26.0.0 tag not the snapshot; 32-bit builds are
self-contained (no dependency on the unmerged gcc fix).

| MR | where | branch / path | state |
|----|-------|---------------|-------|
| 1 gprbuild maintainer | alpine/aports | ~/claude/aports-gprbuild, `gprbuild-maintainer` (26ebcbd3) | ready; lint clean; abuild -r x86_64 ok; text docs/mr/gprbuild/MR1.md; email date filled (2026-10-05) |
| 2 gprbuild 26.0.0 | alpine/aports | same clone, `gprbuild-26` (35fefc24, on top of 1) | x86 built (rc=0); armv7 running; armhf queued; x86_64 and the 5 other arches not yet run |
| abuild (DROPPED 2026-12-15, the author: withdrawn unless abuild has a real bug; see abuild/MR.md) | alpine/abuild | ~/claude/aports-abuild, `stack-clash-32bit-arm` (1f73f48, one commit on 3.19.0_rc1) | text docs/mr/abuild/MR.md; placeholders below; Sertonix (maintainer of main/abuild) said ok on IRC; second change on `arch-default-conf` only if he wants it |
| gcc | alpine/aports main/gcc | same aports clone, `gcc-gnat-time64` (e89e87a0, two commits: 0044+0045, then 0046) | ready; 48 patches apply to gcc-15.2.0; lint = same 45 findings as master (none ours); text docs/mr/main-gcc/MR.md |

Checked 2026-12-14: aports master 7aad56de, abuild master = 3.19.0_rc1, edge gcc 15.2.0-r9 and
abuild 3.19.0_rc1-r0 on all nine arches.  Re-check before posting.

User's Alpine GitLab account: `moebius` (not moebiusV).  Forks of aports and
abuild do not exist yet; add as remote `fork`, push with
`-o merge_request.create`.  IRC nick moebiusV on #alpine-devel (OFTC).
achill approved the takeover 2026-10-31 (quotes are in MR1.md).

## Jobs running on silentpc right now

- `sh ~/claude/ada-scratch/mr2/run-all.sh` runs the 32-bit builds of gprbuild
  26.0.0 one after another: x86 (done), armv7 (JOBS=1, QEMU), armhf (JOBS=1,
  `--platform linux/arm/v6`).  Persistent containers `<arch>-mr2-dev`, the
  build tree stays inside them; logs `~/claude/ada-scratch/mr2/<arch>.log`,
  driver `driver.log` (ends with ALL-DONE).  At the end it unpauses the
  x86_64 rebuild.
- `after-check.sh` waits for ALL-DONE, then runs abuild's `make check` for
  `stack-clash-32bit-arm` and `arch-default-conf` in `aports-mr-dev`;
  results `~/claude/ada-scratch/mr2/abuild-check-<branch>.log`, then
  CHECKS-DONE in driver.log.
- `ada-edge-rebuild` (container, PAUSED at hbnf, 4 of 42 done) is the full
  x86_64 rebuild of all 42 aports on current edge, in the clone
  ~/claude/ada-edge-rebuild (log build-edge.log).  It resumes by itself when
  run-all.sh finishes; no monitor is armed on it, re-arm one then.  If the
  driver died, `docker unpause ada-edge-rebuild` by hand.
- Do not run another container next to these (standing rule: one docker/QEMU
  container at a time; cpuset 0-4,6-10; JOBS=1 on emulated arches).  For a
  short job, `docker pause` the running one first, as was done for lint.

## Placeholders to fill before anything is posted

- docs/mr/gprbuild/MR1.md: email date filled in (2026-10-05, given by the user).
- docs/mr/abuild/MR.md: `make check` count (from the queued run), the armv7
  and armhf gprbuild results (armv7.log, armhf.log), a link to the published
  bug report, the GCC PR number once one exists or is filed.  Also correct
  the text if the Bugzilla search shows an existing PR.
- docs/mr/main-gcc/MR.md: the "not searched in Bugzilla" caveats, from task 1.

## Next steps after the builds finish

1. Read armv7.log / armhf.log: `abuild rc=0`, and that `gprbuild --version`
   passed (check() runs only `--version` on x86, armv7, armhf, on purpose:
   gprconfig hangs on 32-bit musl until the gcc fix lands).  If armv7 or
   armhf fail, keep the container (never remove it) and debug there
   (persistent-debug-containers rule: gdb via the QEMU gdbstub).
2. Run MR 2 on x86_64 and the five other arches (aarch64, ppc64le, s390x,
   riscv64, loongarch64): same run-arch.sh, order after 32-bit, JOBS=1 on
   emulated ones (loongarch64 uses image alpine-loongarch64:edge).
3. Fill the placeholders, re-fetch both upstream masters, then give the user
   the push commands (fork, `git push -o merge_request.create`).
4. Rebuild of the overlay on edge continues on its own; failures there are
   reported as they come.  The overlay carrier `testing/abuild` was rebased to
   3.19.0_rc1-r1 (commit 5c782d6); the GitHub mirror has no 3.18/3.19 tags,
   so its source URL is gitlab (CI runners got HTTP 418 from it before).

## Rules the user has set (memory index: ~/.claude-opusplan/projects/-home-matthew-claude-ada-on-alpine/memory/MEMORY.md)

No CI-triggering push until all aports pass on all arches locally; one
container at a time; pin to cpus 0-4,6-10 (cpu 5 is the user's); JOBS=1 on
QEMU; nothing durable in /tmp (use ~/claude/ada-scratch or the repo); never
delete a build tree or output before its replacement is verified; commit
trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` (use the
trailer the current session's system reminder gives).  Ask questions with
`winless ask` when the user has an sshw session open.
