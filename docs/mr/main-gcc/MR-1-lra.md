Title: main/gcc: backport LRA fixes for arm stack-clash miscompile

On armv7, GNAT programs can die before printing anything:

    $ gprbuild --version
    raised STORAGE_ERROR : s-intman.adb:136 explicit raise

With `-fstack-clash-protection` (in our default CFLAGS) and
`-fnon-call-exceptions` (GNAT's default), a spilled value can be left in a
slot below the stack pointer and then overwritten by a call.  This is GCC
PR rtl-optimization/120424 (PR target/118164 is the same symptom).  The bug
is in GCC, so abuild does not need to change for it.

0044 to 0051 are the eight upstream commits, unchanged.  They are on GCC 16
but not on the 15 branch.

Tested:
- x86: this branch builds natively with a full bootstrap; stage 2 and 3
  compare equal.
- armv7 (QEMU), cross compiler from this branch: the PR 118164 program,
  compiled at -Os with the flag, runs.
- armv7 (QEMU), cross compiler with these and the Ada patches of the
  follow-up MR: the program raises STORAGE_ERROR with gcc-gnat 15.2.0-r9 and
  runs with the patches at -O1, -Os and -O2.  In gprbuild's binder file,
  accesses below sp go from 2 to 0 at -Os and from 4 to 0 at -O2.

Not tested: native armv7 or armhf packages.
