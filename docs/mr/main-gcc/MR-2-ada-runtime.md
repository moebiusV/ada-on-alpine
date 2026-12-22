Title: main/gcc: GNAT runtime fixes for 32-bit time, Execution_Time and Unbounded strings

Draft: stacked on !NNNN (LRA backport).  Its commit is the first one here;
merge that one first.  The three commits after it are this MR.

**main/gcc: fix GNAT clocks and delays on 32-bit musl**

On 32-bit musl (seen on x86 and armv7), an Ada program that reads
Ada.Real_Time.Clock, delays 0.05 s and asks Ada.Calendar for the year hangs
instead of finishing.  Timed entry calls spin and gprconfig hangs at exit.

0034 made the Ada time_t 64-bit, but GNAT still imports clock_gettime,
nanosleep, pthread_cond_timedwait and select by their plain names.  On
32-bit musl those are the old entry points with a 32-bit time_t; only the C
headers redirect to the time64 ones.  0052 (not upstream) imports small C
wrappers where the headers redirect, and takes the widths of the time types
from the C compiler.  0034 stays.  Nothing changes on 64-bit targets.

Fixes #15346

**main/gcc: enable Ada.Execution_Time on arm, riscv and s390**

    $ gnatmake p.adb      # p.adb: with Ada.Execution_Time;
    Execution_Time is not supported in this configuration

Makefile.rtl picks a-exetim__posix.adb for x86, x86-64, PowerPC, AArch64 and
LoongArch Linux, but for no arm, riscv or s390 Linux.  0053 adds the three.
On 32-bit arm it needs the commit above.

**main/gcc: use shared Unbounded strings on s390x and riscv64**

AdaCore's VSS does not compile on these two:

    a-szuvau.adb:18:21: error: "Shared_Wide_Wide_String_Access" is undefined

Makefile.rtl selects the reference counted Ada.Strings.Unbounded family for
targets with atomic primitives, and leaves these two out on Linux although
they have them.  The layout of Unbounded_String changes there, so Ada code
linked to libgnat must be rebuilt: that is gcc-gnat and testing/gprbuild.

**Tested**

- The whole stack applies to 15.2.0 with no fuzz (abuild prepare).
- 0052 on x86: native aport build with a full bootstrap (stage 2 and 3
  compare equal); the installed packages pass 13 checks of clocks, delays,
  timed entry calls, select, socket receive timeouts and Execution_Time.
- An earlier form of 0052, with 0053, on armv7, armhf, s390x and riscv64:
  the packages pass the same checks.
- 0054 on s390x and riscv64: a program using unbounded strings gives the
  expected output, and VSS builds.
- An earlier form of 0052, with 0053 and 0054: native aport builds on x86
  and armhf (emulated) in GitHub CI.

Not tested: a native build of the three commits as they are now, or native
packages for armv7, s390x and riscv64.
