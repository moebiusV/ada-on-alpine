Title: main/gcc: backport LRA fixes for arm stack-clash miscompile

On armv7, GNAT programs built with Alpine's default flags crash at startup
before entering main:

    $ gprbuild --version
    raised STORAGE_ERROR : s-intman.adb:136 explicit raise

With `-fstack-clash-protection` (in default CFLAGS) and
`-fnon-call-exceptions` (GNAT's default), an LRA spill can force ARM
frame-pointer creation mid-pass while leaving a spilled local at a negative
offset below `sp` across a PLT call, where it gets overwritten.  This is
GCC PR rtl-optimization/120424 (PR target/118164 is the same symptom).
Because this is a GCC code-generation bug, `abuild` does not need to
disable `-fstack-clash-protection`.

Patches `0044` through `0051` are the eight upstream GCC 16 commits
backported unchanged to GCC 15.2.0, each with its `Patch-Source:` header.

Tested:
- Applies cleanly to GCC 15.2.0 (`abuild prepare`, zero fuzz).
- `x86`: full native 3-stage bootstrap passes with stage 2 and stage 3
  comparing equal.
- `armv7`: the GCC PR 118164 reproducer passes with
  `-fstack-clash-protection` at `-O1`, `-Os`, and `-O2`; `gprbuild --version`
  (which raises `STORAGE_ERROR` when built with the current compiler) builds
  and runs cleanly at `-O1`, `-Os`, and `-O2`, and the patched compiler
  eliminates all below-`sp` stack accesses in `gprbuild`'s binder unit.
