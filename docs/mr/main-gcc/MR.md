Record of the evidence; superseded for posting by MR-1 to MR-4 (2026-12-19).

# main/gcc: GNAT time on 32-bit musl, Ada runtime fixes, arm LRA backport

Target: alpine/aports, `main/gcc` (15.2.0-r9 -> r10).  NOT POSTED.  The branch
is `gcc-gnat-time64-v2`: four commits on master 7aad56de (2026-12-14).  The
patches 0044 to 0060 and the final `APKBUILD` are also in `aports-main-gcc/`.
It replaces the earlier branch `gcc-gnat-time64` (our own 0044 for the time
problem), which is kept but no longer proposed: the more of this that is
official upstream code, the better.

| commit | patches | what | pkgrel |
|---|---|---|---|
| 1 | 0044 to 0049 | upstream's System.C_Time series (PR ada/114065), backported; Alpine's 0034 dropped | 9 -> 10 |
| 1 | 0050 | our musl layer on top of it | |
| 2 | 0051 | Ada.Execution_Time on arm, riscv and s390 Linux | |
| 3 | 0052 | shared Unbounded strings on s390x and riscv64 | |
| 4 | 0053 to 0060 | LRA fixes of PR rtl-optimization/120424 | |

Base: master 7aad56de; main/gcc is unchanged on master 9a1bf719 (2026-12-15), so
the branch rebases without changes.  The branch touches nothing but main/gcc
(17 patches added, Alpine's 0034 removed, APKBUILD: pkgrel, source=, checksums).
Each group is independent of the others and can be its own MR.  Checked
2026-12-14: the 61 patches of the `source=` list, applied in order, apply to
a fresh gcc-15.2.0 tarball with no output, rejects or fuzz, and every patch
checksum matches.  No line of the Ada files we touch is over 79 columns (the
runtime is built with style checks on).

Closes alpine/aports#15346 ("gcc-gnat x86 Clock broken in 3.13+", open since
2023-10-09).

## Why

**Time (0044 to 0050).**  GNAT's runtime imports `clock_gettime`,
`nanosleep`, `pthread_cond_timedwait` and `select` by their plain names.  On
32-bit musl, which has a 64-bit time_t, the headers redirect C calls to the
`*_time64` functions with an asm label that an Ada `pragma Import` cannot
see, so Ada calls the legacy entry points, which read the 64-bit
timespec/timeval as two 32-bit fields.  `Ada.Real_Time.Clock` and
`Ada.Calendar.Clock` return garbage, delays measure years, and a timed wait
(any timed entry call, gprconfig at exit) spins forever on EINVAL.

GCC 16.3 fixes the glibc half (PR ada/114065, RESOLVED FIXED, comment 90,
2026-12-12): new units `System.C_Time` and `GNAT.C_Time` take the widths of
`time_t`, `timeval` and `timespec` from the C compiler.  That series is not
on the 15 branch and no backport is planned; Debian carries part of it.  It
does not cover musl: the plain names are still imported, and its comments say
the musl names are untested.

**Execution_Time (0051), shared Unbounded (0052).**  Both are gaps in
`Makefile.rtl` that exist on trunk, gcc-16 and gcc-15 alike; GCC Bugzilla,
Debian, Red Hat, Ubuntu, Alpine, GitHub and the gcc-patches archive hold no
report of either (searched 2026-12-14).

**LRA (0053 to 0060).**  On armv7 and armhf, -fstack-clash-protection (in
Alpine's default CFLAGS) with -fnon-call-exceptions (GNAT's default) can leave
a spilled value in a stack slot below sp across a call; an Ada program whose
binder triggers it, gprbuild first, dies at start-up with STORAGE_ERROR.  GCC
PR rtl-optimization/120424 (PR target/118164 is the same bug), fixed on GCC
16, still NEW for 14 and 15.  Until a fixed compiler is in the repository,
testing/gprbuild strips the flag on those two architectures (an abuild change
to do it for every package was proposed and has been dropped).

## Suggested commit messages

Commit 1:

    main/gcc: backport System.C_Time (PR ada/114065), fix GNAT time on 32-bit musl

    GNAT imports clock_gettime, nanosleep, pthread_cond_timedwait and
    select by their plain names.  On 32-bit musl these are the legacy
    entry points taking a 32-bit time_t, so Ada.Real_Time.Clock and
    Ada.Calendar.Clock return garbage, delays measure years and a timed
    wait spins forever.

    0044 to 0049 are the upstream series that adds System.C_Time and
    GNAT.C_Time (derived from s-oscons-tmplt.c, GCC 16.3 and later), as
    committed: the merge of 2025-09-15 (rebased on 15.2.0 by hand where
    gcc/ada changed since), the x32 and Darwin build fixes, the removal of
    the cal.c recipe and a Milliseconds_To_Timeval call, and the 32-bit
    big-endian timespec fix.  Alpine's 0034 (time_t is 64-bit on musl)
    is dropped: the series removes the time_t_bits it changed.

    0050 is ours: it makes the series work on musl.  s-oscons-tmplt.c says
    whether the C library redirects the plain time functions
    (TIME64_REDIRECTED) and gives the size of struct timespec and the
    offset of its tv_nsec; the Ada timespec takes both, so the padding musl
    leaves next to a 32-bit tv_nsec is never read.  Six thin __gnat_
    wrappers in adaint.c, compiled against the same headers, are what the
    Ada units import when the flag is set.  Nothing changes where it is 0.

    Closes: https://gitlab.alpinelinux.org/alpine/aports/-/issues/15346

Commit 2:

    main/gcc: enable Ada.Execution_Time on arm, riscv and s390 Linux

    Makefile.rtl selects the POSIX implementation only for some Linux
    targets.

Commit 3:

    main/gcc: use shared Unbounded strings on s390x and riscv64

    Makefile.rtl selects the reference counted implementation (and
    Indefinite_Holders, Text_IO.Unbounded_IO) for the targets with atomic
    primitives; on Linux it lists aarch64 but not s390x nor riscv64, which
    have them.  Code written against the shared one, such as AdaCore's VSS,
    fails to compile there: "Shared_Wide_Wide_String_Access" is undefined.
    Unbounded strings change layout on those two targets, so the runtime and
    what is built with it must agree.

Commit 4:

    main/gcc: backport LRA fixes for the arm -fstack-clash-protection miscompile

    On armv7 and armhf, code built with -fstack-clash-protection and
    -fnon-call-exceptions can keep a spilled value in a stack slot below the
    stack pointer across a call: the first spill makes
    arm_frame_pointer_required flip while LRA runs, LRA disables the frame
    pointer to stack pointer elimination part-way through, and the slot keeps
    its negative offset.  The binder's adainit of gprbuild stores Main_CPU
    there, so every program built with that binder file dies at start-up.
    GCC PR rtl-optimization/120424 (PR target/118164 is the same bug).

    Fixed on GCC 16 (r16-1065 to r16-1724, Alexandre Oliva), not on the 15
    branch.  The eight code commits, unchanged, in order: force reg update
    after spilling to memory; inactivate disabled fp2sp elimination; mark
    scratch outputs as eliminable; recompute ranges upon disabling fp2sp
    elimination; rework deactivation of fp2sp elimination; reorder
    operations in lra_update_fp2sp_elimination; apply elimination offsets to
    MEM in autoinc address; catch all to-sp eliminations with nonzero offsets.

## Evidence (Alpine edge, musl 1.2.6, gcc 15.2.0)

**x86 (native 32-bit), real aport build, 2026-12-14.**  The aport builds
(languages c, c++, ada, no bootstrap) and the 13 packages install over
stock r9.  The tests are compiled with the stock `gnatmake`:

| test | stock r9 | this branch |
|---|---|---|
| t_all (13 checks: Real_Time and Calendar clocks, delays, timed entry calls, Check_Selector, SO_RCVTIMEO, Execution_Time, Unbounded copies) | Real_Time.Clock -846655582 s and Calendar year 1928 fail, the rest hangs | 13 PASS |
| t64 (clock, 0.05 s delay, year) | hangs | clock 5720483 s, elapsed 0.0501 s, year 2026 |
| t64b | hangs | ALL OK |
| t64c | year 2375 | ALL OK |

A first build of 0050 failed every program at start-up with
`CONSTRAINT_ERROR s-c_time.adb:129`: it widened the Ada tv_nsec over the
padding as upstream does for glibc, but musl's fallback path writes only the
4-byte field and the padding held stack garbage.  The Ada timespec now has
the size of the C structure with tv_nsec at its offset; that is the
difference between the first and the final 0050.

**armv7 (QEMU), 2026-12-15.**  A cross gcc (languages c and ada, plain
configure/make, the aport's armv7 options, musl 1.2.6 sysroot) built from the
same source as the aport (fresh gcc-15.2.0 tarball plus all 61 patches), and
its runtime.  The tests are compiled by it and run on armv7 Alpine edge under
QEMU, with the runtime libraries it built:

| test | stock r9 | this branch |
|---|---|---|
| t_all (13 checks) | whole program hangs | 13 PASS |
| t64 | hangs | clock 5840565 s, elapsed 0.0537 s, year 2026 |
| t64b, t64c | not reached | ALL OK |
| PR 118164 program, -O1, -Os, -O2 with -fstack-clash-protection | STORAGE_ERROR (stack overflow / SIGBUS), exit 1 | runs, exit 0, no output |
| same, -O1 without the flag | runs | runs |

gprbuild's own binder file (`b__gprbuild.adb`, the file whose `adainit`
crashes gprbuild at start-up; the spec was rebuilt by hand), compiled to
assembly for armv7: accesses below sp through r7, all in `adainit`:

| flags | stock r9 | this branch |
|---|---|---|
| -Os -fstack-clash-protection | 2 | 0 |
| -O2 -fstack-clash-protection | 4 | 0 |
| -O1 -fstack-clash-protection | 0 | 0 |
| -O1 | 0 | 0 |

So on armv7 the time fixes (0044 to 0050), Execution_Time (0051), shared
Unbounded strings (0052; t_all's last check) and the LRA fixes (0053 to 0060)
all work together, and the flag can stay with them.  Not shown: real
armv7 `.apk` packages from the aport (the native build under QEMU was paused
at stage 2 of its bootstrap) and gprbuild itself rebuilt, linked and run
with the flag kept; for those a CI run is needed.  The
cross build is a plain build without bootstrap, not the aport's own recipe.

**Earlier tests of our first, own version of the time fix** (private
runtimes on all nine architectures; aport cross-built as packages for armv7,
armhf, s390x and riscv64 and run under QEMU: 13/13 on all four; the 64-bit
architectures unchanged because the flag is 0): these were of the earlier
patch, not of 0044 to 0050; the armv7 run above repeats them on this branch.

**0052 (s390x and riscv64):** cross compilers built from the patched source
have the shared Ada.Strings.Unbounded family; a program that copies,
appends to and measures both kinds of unbounded string gives the expected
result under qemu-user, and AdaCore's VSS builds on both.  The x86 run above
covers the Unbounded check on a target that already had it.

**0053 to 0060 (PR 120424):**  stock gcc 15.2.0 on armv7: the program of
PR 118164 raises STORAGE_ERROR at -O1, -Os and -O2 with
-fstack-clash-protection and runs without it.  Debian sid armhf: gcc-15
15.3.0-8 fails, gcc-16 16.2.0-8 runs.  A cross cc1plus built from the
15.2.0 tarball: the upstream test (g++.target/arm/pr120424.C) has two
accesses at #-8 before the patches and none after.  A cross gnat1 compiling
the PR 118164 program: accesses below sp through r7 go from 42, 40 and 85
(-O1, -Os, -O2) to 0, 0 and 0.

## Not done / caveats

* 0034 is Alpine's own patch and is dropped by this MR, not by upstream: the
  C_Time series removes `time_t_bits`, which it changed.
* 0044 to 0049 were rebased on 15.2.0 by hand where gcc/ada changed since
  the upstream commits (g-calend.adb and g-socket.adb bodies; the Android
  hunk of Makefile.rtl and the generated gnat_rm.texi were left out).  The
  patch headers say so.
* 0050 is not upstream.  It is the step after GCC 16.3 for 32-bit musl, to
  go upstream on top of C_Time (a comment on PR ada/114065 and a patch to
  gcc-patches, not a new PR).  Not sent.
* 0051 and 0052 have not been reported to GCC.  GCC 16 and trunk have the
  same Makefile.rtl gaps; whether they apply there was checked on
  2026-12-14 only by reading Makefile.rtl.
* 0052 changes the layout of Unbounded_String, Wide_Unbounded_String and
  Wide_Wide_Unbounded_String on s390x and riscv64.  Ada code compiled against
  the old libgnat there must be rebuilt.  The only packages in edge that
  depend on libgnat on those architectures are gcc-gnat and testing/gprbuild
  (APKINDEX of main, community and testing, 2026-12-14); the pkgrel bump
  rebuilds the former, gprbuild needs a rebuild.
* 0053 to 0060: PR 120424 is open for 14 and 15 (target milestone 14.5,
  nobody has backported them upstream), so the aport carries Alexandre
  Oliva's commits ahead of the 15 branch, unchanged.  Checked at the
  compiler level and by the armv7 run above (the PR 118164 program); the
  armhf (ARM mode) crash has not been shown to be the same defect.  Until
  gprbuild itself is rebuilt with the flag kept on a gcc-gnat built from
  this aport, testing/gprbuild keeps stripping it.  Packages built before this compiler
  is in the repository are built by the unpatched one.
* Only x86 has been built natively as a gcc package from this branch; the
  other architectures need a CI run on each.
* The aport used `--disable-bootstrap` for the test build; the APKBUILD does
  not change that.
