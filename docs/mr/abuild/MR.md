ON HOLD 2026-12-14: Sertonix (IRC 20:32) does not want the flag dropped in abuild; asks for a GCC issue/patch
first, else per-APKBUILD exclusion.  Do not post.  Kept for reference and for the GCC report.

Target: gitlab.alpinelinux.org/alpine/abuild, from moebius/abuild branch
stack-clash-32bit-arm (one commit on 3.19.0_rc1).  NOT POSTED.
Before posting: fill in the [bracketed] items.  The "make check" line is
true only after the queued run on this exact branch passes (log:
~/claude/ada-scratch/mr2/abuild-check-stack-clash-32bit-arm.log).

Title: functions.sh: do not use -fstack-clash-protection on armhf and armv7

----------------------------------------------------------------------

default.conf puts -fstack-clash-protection in CFLAGS and CXXFLAGS for
every architecture.  On armv7 and armhf, GCC 15.2.0 miscompiles code
built with that flag together with -Os.  This removes the flag on those
two architectures, until GCC is fixed.  Sertonix asked on IRC for the
details of the failures and flags, so here they are.

**The failure**

The first program I hit it with is gprbuild, for the Ada packages I am
preparing for testing.  Every Ada program the GNAT binder generates a
large enough `adainit` for crashes at start-up on armv7, before it
prints anything:

    $ gprbuild --version
    raised STORAGE_ERROR : s-intman.adb:136 explicit raise

That line is the runtime's handler for SIGSEGV.  The cause is in the
code GCC emits for the binder's `adainit` (Thumb-2, Alpine's default
`-Os -fstack-clash-protection`):

    sub     sp, sp, #8
    add     r7, sp, #0           @ r7 == sp, the frame is 8 bytes
    str     r2, [r7, #-8]        @ a local, stored BELOW sp
    ...
    bl      memcpy(PLT)          @ lazy binding stub runs here
    ldr     r2, [r7, #-8]        @ reloaded: garbage

ARM EABI has no red zone, and musl's lazy-binding stub uses the memory
below sp, so the reloaded value is wrong.  It is stored into
`__gl_main_cpu`, which the runtime then uses as an array index.  The
generated code is deterministic.  The same pattern could appear in any
code built this way; this is the case I have a reproducer for.

**Which flags**

| flags                           | local stored below sp |
|---------------------------------|-----------------------|
| `-Os -fstack-clash-protection`  | yes (Alpine default)  |
| `-Os`                           | no                    |
| `-O2 -fstack-clash-protection`  | no (but Debian's `-O2 -fstack-protector-strong -fstack-clash-protection` crashes, see below) |

Not specific to Alpine or `-Os`: Debian sid armhf (GCC 15.3.0-4, glibc) crashes the same way with its own
flags (`-O2 -fstack-protector-strong -fstack-clash-protection`) and works without
the stack-clash flag.  Reproducer: build `b__gprbuild.adb` (from `gnatbind -x
gprbuild-main.ali`) with `gcc -c -S` and the two variants, then
`grep 'r7, #-'` in the assembly.  The binder source and the full write-up
are in [link to where the report is published].

**What this changes**

Once CARCH is known, `readconfig()` removes `-fstack-clash-protection`
from CFLAGS and CXXFLAGS when CARCH is armhf or armv7, whatever default.conf,
abuild.conf or the environment set.  Other architectures are unchanged.
A test in `tests/functions_test` checks seven architectures: the flag is
removed on armhf and armv7 and kept on the other five.

**Why in abuild**

The flag reaches the build only through default.conf, so one place
removes it for every package on those two architectures.  The
alternative is stripping it in each APKBUILD, which I do now in
testing/gprbuild, but any other package can hit the same bug without
anyone noticing.  I agree abuild is not the ideal place for a compiler
workaround: it is meant as a stop-gap, and the commit can be reverted
once GCC has a fix.  If you prefer a different mechanism, for example a
per-architecture default that aports can override, I will rework it.

**Limits**

- Reproduced under QEMU user-mode on armv7 only (qemu-arm 11.1.2), not
  on real hardware.  The bad instructions are in the compiler output, so
  it does not depend on the emulator, but that the stub is what
  overwrites the slot is inferred from the corrupted value.
- armhf gets the same change because it uses the same ARM backend; I have
  not separately confirmed the crash there.
- Not reported to GCC yet, and I could not search GCC Bugzilla (bot
  check) [update when filed: PR ...].  I found no existing report in
  Debian, Fedora, Gentoo and Alpine trackers or the gcc lists.  Related:
  PR target/85005 (the ARM stack-clash code is fragile in general).
- A small test program does not trigger it; I have no reduced test case.

**Testing**

- `make check`: [N]/[N] passed on this branch, in an Alpine edge
  container.
- Built abuild with this change and used it for the armv7 and armhf
  builds of gprbuild 26.0.0 [result].

A second, separate change (architecture flags following the target
architecture instead of the architecture abuild was built on) is on
another branch; I will open it only if you want it.

----------------------------------------------------------------------
