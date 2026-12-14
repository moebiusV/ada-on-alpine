Title: testing/gprbuild: upgrade to 26.0.0

Description (paste into the merge request):

----------------------------------------------------------------------

Upgrades testing/gprbuild from 25.0.0 to 26.0.0, built from the release
tags of gprbuild, xmlada and gprconfig_kb (the _commit variables go).

This branch sits on top of the maintainer MR (!NNNN, "take over
maintainership"); the first commit here is that one. Merge that first.

Changes, all in testing/gprbuild:

- Adds alpine.xml to the gprconfig knowledge base. Upstream only knows
  glibc triples, so on aarch64, armv7, ppc64le, s390x, riscv64, loongarch64
  and x86 musl gprbuild finds no archive builder and silently skips
  linking: every static library and every link step is a no-op.
- Installs in package() instead of build(), and adds a real check():
  a staged install, `gprbuild --version`, then a build and run of a hello
  world project. Upstream's testsuite needs AdaCore's e3 infrastructure,
  so it is not used.
- depends="gcc-gnat" on every architecture, makedepends="which gawk".

Two things are architecture-specific, and both are workarounds for GCC
bugs, not for gprbuild:

1. armv7, armhf are disabled (arch="all !armv7 !armhf"). With
   -fstack-clash-protection, which abuild puts in the default flags, GCC 15
   stores a local below the stack pointer across a call in the binder's
   adainit, and every Ada program dies at start-up with STORAGE_ERROR.
   This is GCC PR rtl-optimization/120424 (same bug as PR target/118164),
   fixed on trunk (GCC 16) and not on releases/gcc-15. I will re-enable
   both as soon as main/gcc has the fix. (gprbuild-25.0.0 is also
   unusable there: it is built by the same compiler.)
2. x86: check() only runs `gprbuild --version` and returns. On 32-bit
   musl the GNAT runtime calls the 32-bit time entry points with a 64-bit
   time_t, so gprconfig, which gprbuild runs, never exits. The fix is a
   main/gcc patch (GNAT time64 on musl; MR !NNNN). Until it is in, the
   full smoke test cannot run on x86.

Tested: apkbuild-lint is clean. `abuild -r` passes on x86_64, x86,
aarch64, ppc64le, s390x, riscv64 and loongarch64, natively (x86_64 and x86
on an x86_64 host, the others under QEMU user mode), in clean alpine:edge
containers against the stock gcc-gnat 15.2.0-r9 and abuild 3.19.0_rc1-r0
from edge, i.e. what the builders have:

    x86_64, x86            2 min   (x86: --version only)
    aarch64               46 min   check(): hello built and run
    ppc64le               43 min   check(): hello built and run
    s390x                 47 min   check(): hello built and run
    riscv64               52 min   check(): hello built and run
    loongarch64           40 min   check(): hello built and run

armv7 and armhf built and packaged too (41 and 44 min) with the flag
removed, which is how I know the cause; that build is not part of this MR.

Note: `gprbuild --version` prints "GPRBUILD Pro 18.0w (19940713)". That is
a stale version string in the upstream source, also present in 25.0.0, not
something this change introduced.

----------------------------------------------------------------------

Edited 2026-12-14: armv7/armhf disabled instead of stripping the flag.

Placeholders to fill before pasting: the two !NNNN (the MR 1 number, and
the main/gcc MR number once it is open). If the main/gcc MR is not open
yet, drop the "MR !NNNN" and say "a main/gcc patch I am preparing".
