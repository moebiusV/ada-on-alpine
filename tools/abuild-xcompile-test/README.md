# abuild cross-compile flag test

Local test harness for alpine/abuild!594.  It is not part of that merge request.

    CPUSET=0-4,6-10 ./run.sh ~/claude/aports-abuild

Needs docker and an abuild checkout.  It runs:

- abuild's own `make check`;
- `compiler-flags-test.patch`: a marker flag set at each rung (nothing,
  default.conf, abuild.conf, the user's abuild.conf, .abuild, environment)
  for all 81 CBUILD/CHOST pairs, applied to a copy of the tree only;
- `judge.sh`: every flag variable compared with BASE plus the flags
  main/abuild appends to default.conf today.  Native builds must not change;
  a cross build must get the target's native flags and the build machine's
  native BUILD*/HOST* flags.  No value may gain a leading or trailing space,
  and `RUSTFLAGS` stays unset when nothing set it.  The container has no LDC
  or GDC, so a cross build must leave `DC` unset and `DFLAGS` alone.
- `hare-d.sh`: `HAREFLAGS`, `DC` and `DFLAGS` for all 81 pairs, without and
  with a D runtime for ldc in the sysroot.
