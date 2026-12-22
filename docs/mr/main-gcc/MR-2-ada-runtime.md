Title: main/gcc: GNAT runtime fixes for 32-bit time, Execution_Time and Unbounded strings

Draft: stacked on !NNNN (LRA backport).  Its commit is the first one here;
merge that first.  The three commits after it are this MR.

**main/gcc: fix GNAT clocks and delays on 32-bit musl**

On 32-bit musl (`x86`, `armv7`, `armhf`), Ada programs that read
`Ada.Real_Time.Clock`, execute `delay`, or use timed entry calls hang or
spin; `gprconfig` hangs at exit.

Existing Alpine patch `0034` widened Ada's `time_t` to 64-bit, but GNAT
still imports `clock_gettime`, `nanosleep`, `pthread_cond_timedwait`,
`select`, `gettimeofday`, and `clock_getres` by their plain symbol names.
On 32-bit musl those plain symbols are the legacy 32-bit `time_t` entry
points; only C headers redirect callers to the `__*_time64` functions.
Patch `0052` (also being submitted upstream to GCC for PR ada/114065) routes
those calls through small C wrappers in `adaint.c` whenever C headers
redirect time64 symbols, and takes the `timespec`/`timeval` field sizes and
offsets from the C compiler.  `0034` stays in place.  Nothing changes on
64-bit targets.

Fixes #15346

**main/gcc: enable Ada.Execution_Time on arm, riscv and s390**

    $ gnatmake p.adb      # p.adb: with Ada.Execution_Time;
    Execution_Time is not supported in this configuration

`gcc/ada/Makefile.rtl` selects `a-exetim__posix.adb` for `x86`, `x86_64`,
`ppc64le`, `aarch64`, and `loongarch64` Linux, but omits `arm`, `riscv`, and
`s390` Linux even though POSIX `pthread_getcpuclockid` and `clock_gettime`
are available.  Patch `0053` enables all three (also being submitted
upstream).  On 32-bit `arm` it relies on the time64 fix above.

**main/gcc: use shared Unbounded strings on s390x and riscv64**

AdaCore's VSS fails to compile on `s390x` and `riscv64`:

    a-szuvau.adb:18:21: error: "Shared_Wide_Wide_String_Access" is undefined

`gcc/ada/Makefile.rtl` selects the reference-counted `Ada.Strings.Unbounded`
implementation (`ATOMICS_TARGET_PAIRS` / `ATOMICS_BUILTINS_TARGET_PAIRS`)
for Linux targets with atomic primitives, but omits `s390x` and `riscv64`.
Patch `0054` enables both (also being submitted upstream).  Because this
changes `Unbounded_String`'s layout on those two architectures, Ada packages
linked against `libgnat` (`testing/gprbuild`) should be rebuilt.

**Tested**

- Full 11-patch stack (`0044`–`0054`) applies cleanly to GCC 15.2.0
  (`abuild prepare`, zero fuzz).
- Full native `main/gcc` aport packages built in CI on `x86` and `armhf`,
  and full native 3-stage bootstrap verified on `x86` (stage 2 and stage 3
  compare equal).
- Runtime suite covering clocks, delays, timed entry calls, `select`, socket
  receive timeouts, and `Ada.Execution_Time` (13 checks): all pass on `x86`,
  `armv7`, `armhf`, `s390x`, and `riscv64`.
- Shared `Ada.Strings.Unbounded`: runtime test passes and AdaCore VSS builds
  cleanly on `s390x` and `riscv64`.
- Upstream GCC trunk patch series with these runtime changes passed full
  3-stage bootstrap on `x86_64-pc-linux-gnu` (stage 2 and stage 3 compare
  equal; `check-gnat`: 3785 passes, 0 regressions against unpatched).
