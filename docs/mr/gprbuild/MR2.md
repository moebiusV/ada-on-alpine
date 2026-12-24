Title: testing/gprbuild: upgrade to 26.0.0

Upgrades testing/gprbuild from 25.0.0 to 26.0.0, built from the release
tags of gprbuild, xmlada and gprconfig_kb. Needs !114443: without it the
GNAT runtime cannot read the clock on x86, armv7 and armhf, and gprconfig
fails there.

Changes, all in testing/gprbuild:

- Adds alpine.xml to the gprconfig knowledge base. Upstream only knows
  glibc triples, so on aarch64, armv7, ppc64le, s390x, riscv64, loongarch64
  and x86 musl gprbuild finds no archive builder and silently skips
  linking.
- Backports the fixes upstream has made since 26.0.0: `0002` (needed to
  build with GCC 16), `0003` Disable_Linking attribute, `0004` memory leaks,
  `0005` compiler detection in non-English locales, `0006` no rpaths in
  libgpr (`gpr/gpr.gpr`, which `bootstrap.sh` does not use).
- Drops `0001-remove-use-of-time_t-type.patch`, which is in 26.0.0.
- Installs in package() instead of build(), and adds a check(): a staged
  install, `gprbuild --version`, then a build and run of a hello world.

**Testing**, with GCC 16.2.0 carrying the !114443 patches:

- `x86_64`, `x86` (native): apkbuild-lint is clean and `abuild` passes,
  check() included.
- `aarch64`, `armv7`, `armhf`, `ppc64le`, `s390x`, `riscv64`,
  `loongarch64`: cross-compiled from `x86_64` (C and Ada cross compiler,
  abuild with !594; check() is skipped when cross-building). On each target
  under QEMU, with that system's gcc-gnat and the patched libgnat:
  `gprconfig`, a mixed Ada/C project build, run, rebuild after an edit and
  `gprclean` all work.
- Not tested: real hardware, or a native `abuild` on the seven cross
  arches. `riscv64` edge still has GCC 15, and this commit has not been
  built with GCC 15.
