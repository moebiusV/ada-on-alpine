# Draft for AdaCore/AdaSAT (not posted)

Checked 2026-12-14 against the tip of the default branch (5d8866b, 2026-09-03):
the patch applies, so the bug is not fixed upstream.  The tracker has 3 issues
and PRs in all (Apple Silicon, a Makefile fix, a versioning question); none
about this.  Same file as the copy inside langkit's bootstrap
(`lkt/bootstrap/src/liblktlang_adasat-vectors.adb`; see the langkit draft,
issue 2).  Tested on riscv64 only (a 16-byte aligned element, and the langkit
testsuite).  Not tested: the patch on the current tip (it was tested on the same
5d8866b the aport pins, which is the tip).

---

**Title:** `Vectors` asserts `Array_Bounds'Size = Elements_Array'Descriptor_Size`;
fails at elaboration on riscv64 for 16-byte aligned elements

`AdaSAT.Vectors` keeps its elements behind a descriptor holding the bounds, as
GNAT does for an array reached through a thin pointer, and checks at
elaboration:

    pragma Assert (Array_Bounds'Size = Elements_Array'Descriptor_Size, ...);

GNAT pads the descriptor so that the array stays aligned.  For element types
that need 16-byte alignment (the DPLL `Watcher` record on riscv64) the
descriptor is 16 bytes, not 8, and the assertion fails when the package is
elaborated:

    raised ADA.ASSERTIONS.ASSERTION_ERROR : Unexpected size for array bounds

Any program that elaborates AdaSAT's DPLL on riscv64 dies at start-up (for us:
the langkit-generated Liblktlang).

**Fix we use** (patch attached): derive the room reserved in front of the
elements from `Descriptor_Size`, so that the elements are 16-byte aligned (the
allocator's 16 plus 16), and require only that the descriptor is at least the
bounds.  The bounds are written at the start of the descriptor, as before.  For
every other element type the descriptor is 8 bytes and nothing changes.

Checked on riscv64 with a 16-byte aligned element (bounds 1 .. 5 and five
correctly aligned elements) and with the langkit testsuite.  Not checked: other
targets where an element type needs more than 8-byte alignment; the layout is
target dependent, so a 32-bit target with 8-byte aligned elements could show
the same.
