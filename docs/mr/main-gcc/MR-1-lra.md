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
- armv7: the PR 118164 program, compiled with -Os
  -fstack-clash-protection, runs.
- armv7, with these and the Ada patches of the follow-up MR:
  `gprbuild --version` raises STORAGE_ERROR when built with the current
  compiler, but runs properly when built with the patches, at -O1, -Os and
  -O2.  The patched compiler no longer emits any access below sp in
  gprbuild's binder file.

Not tested: native armv7 or armhf packages.
