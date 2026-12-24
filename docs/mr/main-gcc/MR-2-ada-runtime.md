Title: main/gcc: GNAT runtime fixes for 32-bit time and Execution_Time on arm

Rebased onto gcc 16.2.0 as ncopa asked. The riscv/s390 Execution_Time patch
and the shared Unbounded strings patch were merged with the upgrade, so
they are gone from here. Two commits remain:

**main/gcc: fix GNAT clocks and delays on 32-bit musl**

On 32-bit musl (`x86`, `armv7`, `armhf`), `Ada.Calendar.Clock` and
`Ada.Real_Time.Clock` return garbage or raise `CONSTRAINT_ERROR`.
Delays and timed entry calls use the same legacy functions. With gcc 16.2.0-r1 on `x86`,
a program using a clock or delay raises
`CONSTRAINT_ERROR : s-c_time.adb:129 overflow check failed`.

GNAT imports `clock_gettime`, `nanosleep`, `pthread_cond_timedwait`,
`select`, `gettimeofday` and `clock_getres` by their plain symbol names.
On 32-bit musl those are the legacy entry points with a 32-bit `time_t`;
only the C headers redirect callers to the `__*_time64` functions. Patch
`0052` ports the fix to gcc 16's `System.C_Time`: the calls go through
small C wrappers in `adaint.c` whenever the headers redirect them, and the
`timespec` size and `tv_nsec` offset come from the C compiler. Nothing
changes on 64-bit targets. The gcc 15 patch `0034` is gone with the
upgrade; this replaces it.

The time64 work committed in GCC (PR ada/114065) adjusts glibc and does
not change the symbol names used on musl.

Fixes #15346

**main/gcc: enable Ada.Execution_Time on arm**

`gcc/ada/Makefile.rtl` selects `a-exetim__posix.adb` for the other Linux
targets, and now riscv and s390, but not arm, where every use of the
package fails with "Execution_Time is not supported in this
configuration". Patch `0055` adds it; on 32-bit arm it needs the clock fix
in the first commit.

**Testing**

- `x86`, native bootstrap: builds. `libgnat`/`libgnarl` import only the
  `_time64` functions. Small programs using `Ada.Calendar`, `Ada.Real_Time`,
  `delay`, `delay until`, a timed entry call, a `GNAT.Sockets` select
  timeout, `Ada.Execution_Time` and `Unbounded` strings shared by tasks all
  pass; built with 16.2.0-r1 they raise `CONSTRAINT_ERROR`.
- `armv7`, cross-built from `x86_64`: the same programs pass under
  `qemu-arm` with static and with shared `libgnat` (not on ARM hardware).
- `x86_64`, native bootstrap: builds, imports the plain names as before,
  and the same programs pass.
- `aarch64`, `armv7`, `armhf`, `ppc64le`, `s390x`, `riscv64`,
  `loongarch64`: a C and Ada cross compiler with both patches builds, and
  `gprbuild` 26.0.0 built with it works under QEMU with the patched libgnat
  (project build and run). With the stock libgnat `gprconfig` fails on
  `armv7` and `armhf`.
- `armhf` was not bootstrapped natively. The GCC testsuite was not run.

## 2026-12-24: glibc test

32-bit x86 Debian, GCC 16.2.0, `_TIME_BITS=64`: unpatched, all six test
programs raise `CONSTRAINT_ERROR`; with 0052 all pass. 0052 first failed to
compile there (`gettimeofday` undeclared); added `#include <sys/time.h>`.
Branch was pushed as `0b7a9fc1` to !114443 on 2026-12-24 (later rebased to `2b9ff7d0` on `002400ad`; pipeline #498243/#498244 running). The include is now in the series in `docs/upstream/gcc/` (trunk and gcc-16) too.
