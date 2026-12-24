Title: main/gcc: GNAT runtime fixes for 32-bit time and Execution_Time on arm

Rebased onto GCC 16.2.0 (`!101711`). The riscv/s390 `Ada.Execution_Time`
patch (`0053`) and the shared `Unbounded` strings patch (`0054`) were merged
with the GCC 16.2.0 upgrade, so they are dropped here. Two commits remain:

**main/gcc: fix GNAT clocks and delays on 32-bit musl**

On 32-bit musl (`x86`, `armv7`, `armhf`), Ada programs that read
`Ada.Real_Time.Clock`, execute `delay`, or use timed entry calls hang or
spin; `gprconfig` hangs at exit.

GNAT imports `clock_gettime`, `nanosleep`, `pthread_cond_timedwait`,
`select`, `gettimeofday`, and `clock_getres` by their plain symbol names.
On 32-bit musl those are the legacy entry points with a 32-bit `time_t`;
only the C headers redirect callers to the `__*_time64` functions. Patch
`0052` ports the fix to GCC 16's `System.C_Time`: the calls go through
small C wrappers in `adaint.c` whenever the headers redirect them, and the
`timespec` size and `tv_nsec` offset come from the C compiler. Nothing
changes on 64-bit targets. The GCC 15 patch `0034` is gone with the
upgrade; this replaces it.

Also submitted upstream to GCC (PR ada/114065).

Fixes #15346

**main/gcc: enable Ada.Execution_Time on arm**

    $ gnatmake p.adb      # p.adb: with Ada.Execution_Time;
    Execution_Time is not supported in this configuration

`gcc/ada/Makefile.rtl` selects `a-exetim__posix.adb` for the other Linux
targets, and now riscv and s390, but not arm. Patch `0055` adds it; on
32-bit arm it needs the clock fix in the first commit.

**Tested**

TESTING-TODO: fill in exact GCC 16.2.0 verification results from `x86`,
`armv7`, and `x86_64` before updating `!114443`.
