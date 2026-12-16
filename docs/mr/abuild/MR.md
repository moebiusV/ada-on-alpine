DROPPED 2026-12-15 (the author): this abuild change is withdrawn entirely, unless abuild turns out to have a real bug of its own.
The GCC bug is fixed in the main/gcc MR instead.  Nothing here is to be posted.  The one candidate for a real abuild bug is
the separate patch 0002 (default-$CARCH.conf: a cross build gets the build machine's architecture flags); it was never part of
this MR and is not opened.  The text below is kept as the record.

UPDATE 2026-12-15: the cause is GCC PR rtl-optimization/120424, fixed in GCC 16.  The eight fixes are backported as 0053 to 0060 in the main/gcc MR (docs/mr/main-gcc/MR.md).  Confirmed on armv7: the PR 118164 program, built with -fstack-clash-protection at -O1, -Os and -O2, raises STORAGE_ERROR with stock gcc-gnat 15.2.0-r9 and runs cleanly with a gcc built from that MR (a cross build of the aport source, run under QEMU).  gprbuild's own binder file (b__gprbuild.adb) compiled for armv7 has accesses below sp in adainit at -Os (2) and -O2 (4) with stock gcc-gnat r9, and none with the patched compiler.  Not confirmed: gprbuild itself rebuilt, linked and run with the flag kept (needs a CI run).  If that works too, this abuild change is not needed and should not be posted.

ON HOLD 2026-12-14: Sertonix (IRC 20:32) does not want the flag dropped in abuild; asks for a GCC issue/patch
first, else per-APKBUILD exclusion.  Do not post.  Kept for reference.
STATUS 2026-12-15: the GCC side is answered.  The bug is GCC PR rtl-optimization/120424 (PR 118164 is the same),
fixed in GCC 16, and the main/gcc MR carries the eight fixes for 15.2.0.  If that MR is taken, this one is
withdrawn.  Until a fixed gcc is in the repository, the per-APKBUILD exclusion that testing/gprbuild already
has is the stop-gap Sertonix asked for.

Target: gitlab.alpinelinux.org/alpine/abuild, from moebius/abuild branch
stack-clash-32bit-arm (one commit on 3.19.0_rc1).  NOT POSTED.
Before posting: fill in the [bracketed] items.  The "make check" line is
true only after the queued run on this exact branch passes (log:
~/claude/ada-scratch/mr2/abuild-check-stack-clash-32bit-arm.log).

Title: functions.sh: do not use -fstack-clash-protection on armhf and armv7

----------------------------------------------------------------------

default.conf puts -fstack-clash-protection in CFLAGS and CXXFLAGS for
every architecture.  On armv7 and armhf, GCC miscompiles code built
with that flag: I reproduced it with GCC 15.2.0 and `-Os`, and GCC PR
target/118164 reports the same symptom with GCC 14.2.0 at `-O1`.  This
removes the flag on those two architectures, until GCC is fixed.  Sertonix asked on IRC for the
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
| `-O1 -fstack-clash-protection`  | yes, in the small program of GCC PR target/118164 (see Limits); it also crashes at `-O2` and `-Os`, and runs correctly without the flag |

Not specific to Alpine or `-Os`: Debian sid armhf (GCC 15.3.0-4, glibc) crashes the same way with its own
flags (`-O2 -fstack-protector-strong -fstack-clash-protection`) and works without
the stack-clash flag.  It is also older than GCC 15.2.0: PR target/118164
(December 2024) has it on Debian armel/armhf with GCC 14.2.0 (13.3.0 was
fine) and on Gentoo armv7a with a GCC 15 snapshot, both at `-O1`.  Reproducer: build `b__gprbuild.adb` (from `gnatbind -x
gprbuild-main.ali`) with `gcc -c -S` and the two variants, then
`grep 'r7, #-'` in the assembly.  The binder source and the full write-up
are in [link to my comment on GCC PR target/118164, once posted].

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
- GCC PR target/118164 ("executable fails with storage_error on arm when
  built with -O1 -fstack-clash-protection", reported December 2024) is
  the same bug: same flag, same architecture, the same Storage_Error from a
  SIGSEGV in Ada programs, reproduced by Debian and Gentoo.  Its root cause
  is GCC PR rtl-optimization/120424 (Alexandre Oliva): the first spill makes
  arm_frame_pointer_required flip while LRA runs, LRA disables the frame
  pointer to stack pointer elimination part-way through, and the slot keeps
  its negative offset.  It is fixed on trunk and gcc-16 (eight commits, r16-1065
  to r16-1724); still NEW for 14 and 15 (milestone 14.5).  I ran PR 118164's
  reproducer (a small Ada program appending 1025 strings to an
  Indefinite_Vectors vector) on Alpine armv7 under QEMU: with the stock GCC
  15.2.0 and the flag it raises STORAGE_ERROR at `-O1`, `-Os` and `-O2`;
  without it, `-O1` and `-Os` run.  With the eight commits applied to 15.2.0
  (the main/gcc MR) it runs at all three.  Debian sid armhf: gcc-15 15.3.0-8
  fails, gcc-16 16.2.0-8 runs.  The analysis is in the draft comment for
  PR 118164 (PR118164-comment.txt, not posted).  I found
  no other report in GCC Bugzilla (searched 2026-12-14, all statuses), or
  in the Debian, Red Hat, Ubuntu, Alpine and GitHub trackers or the gcc
  lists.  PR target/85005 is only background (a cleanup request for the
  ARM stack-clash code, not a miscompile).
- A trivial program's binder does not trigger it, but the small program of
  PR target/118164 does (see above), and serves as the reduced test case.

**Testing**

- `make check`: [N]/[N] passed on this branch, in an Alpine edge
  container.
- Built abuild with this change and used it for the armv7 and armhf
  builds of gprbuild 26.0.0 [result].
- Without this change, with the main/gcc MR's compiler (cross build, run under
  QEMU on armv7, 2026-12-15): the PR 118164 program runs at `-O1`, `-Os` and
  `-O2` with the flag, where stock gcc-gnat 15.2.0-r9 raises STORAGE_ERROR; and
  gprbuild's binder file has no accesses below sp (stock: 2 at `-Os`, 4 at
  `-O2`).  gprbuild itself rebuilt with the flag kept is not tested yet.

A second, separate change (architecture flags following the target
architecture instead of the architecture abuild was built on) is on
another branch; I will open it only if you want it.

----------------------------------------------------------------------
